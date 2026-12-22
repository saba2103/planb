import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_hint.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';

/// A waiting dump task paired with its known/estimated duration in minutes.
@immutable
class DumpFitMatch {
  const DumpFitMatch({
    required this.dumpTask,
    required this.estimatedDurationMin,
  }) : assert(
         estimatedDurationMin > 0,
         'estimatedDurationMin must be positive',
       );

  final DumpTaskModel dumpTask;
  final int estimatedDurationMin;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DumpFitMatch &&
          dumpTask == other.dumpTask &&
          estimatedDurationMin == other.estimatedDurationMin;

  @override
  int get hashCode => Object.hash(dumpTask, estimatedDurationMin);
}

/// Calculated fit result matching waiting dump tasks against one or more free
/// blocks.
///
/// Rules:
/// - Only waiting dump tasks (`!isCleared && !isDeleted`) are evaluated.
/// - A waiting dump task with a known duration (`> 0`) fits when its duration
///   is `<=` the length of at least one evaluated free block; these are counted
///   in [fittingCount] and returned in [fittingTasks].
/// - Waiting dump tasks without a known duration (untimed) are listed in
///   [untimedTasks] (and [listedTasks]) so the user can still place them, but
///   are NOT counted in [fittingCount].
@immutable
class DumpFitResult {
  DumpFitResult({
    required List<FreeSlot> freeBlocks,
    required List<DumpFitMatch> fittingTasks,
    required List<DumpTaskModel> untimedTasks,
    required List<DumpFitMatch> tooLongTasks,
  }) : freeBlocks = List<FreeSlot>.unmodifiable(freeBlocks),
       fittingTasks = List<DumpFitMatch>.unmodifiable(fittingTasks),
       untimedTasks = List<DumpTaskModel>.unmodifiable(untimedTasks),
       tooLongTasks = List<DumpFitMatch>.unmodifiable(tooLongTasks);

  final List<FreeSlot> freeBlocks;
  final List<DumpFitMatch> fittingTasks;
  final List<DumpTaskModel> untimedTasks;
  final List<DumpFitMatch> tooLongTasks;

  /// Number of waiting dump tasks with known durations that fit.
  /// Untimed dump tasks are explicitly excluded from this count.
  int get fittingCount => fittingTasks.length;

  /// Total waiting dump tasks evaluated (`fitting + untimed + tooLong`).
  int get waitingCount =>
      fittingTasks.length + untimedTasks.length + tooLongTasks.length;

  /// All waiting dump tasks to list as candidates: fitting timed tasks first,
  /// followed by untimed tasks (which are listed but not counted).
  List<DumpTaskModel> get listedTasks => List<DumpTaskModel>.unmodifiable(
    <DumpTaskModel>[...fittingTasks.map((m) => m.dumpTask), ...untimedTasks],
  );

  /// Longest free block in [freeBlocks], or `null` if no free blocks exist.
  FreeSlot? get largestFreeBlock {
    if (freeBlocks.isEmpty) return null;
    var best = freeBlocks.first;
    for (var i = 1; i < freeBlocks.length; i++) {
      if (freeBlocks[i].durationMin > best.durationMin) {
        best = freeBlocks[i];
      }
    }
    return best;
  }
}

/// Pure-Dart service determining which waiting dump tasks fit into a given
/// free block (or day/range of free blocks from [FreeSlots.compute]).
abstract final class DumpFit {
  /// Evaluates waiting [dumpTasks] against a single [freeBlock].
  ///
  /// Duration order (Q38, Q28): the dump task's stored `duration_min` first,
  /// then the optional [durationResolver] (e.g. the history-based guess from
  /// [durationResolverFromHistory]). Dump tasks with neither are unknown
  /// (listed in `untimedTasks`, not counted in `fittingCount`).
  static DumpFitResult forFreeBlock({
    required FreeSlot freeBlock,
    required Iterable<DumpTaskModel> dumpTasks,
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    return forFreeBlocks(
      freeBlocks: <FreeSlot>[freeBlock],
      dumpTasks: dumpTasks,
      durationResolver: durationResolver,
    );
  }

  /// Evaluates waiting [dumpTasks] against a list of [freeBlocks].
  static DumpFitResult forFreeBlocks({
    required Iterable<FreeSlot> freeBlocks,
    required Iterable<DumpTaskModel> dumpTasks,
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final blocks = freeBlocks.toList(growable: false);
    var maxSlotMin = 0;
    for (final slot in blocks) {
      if (slot.durationMin > maxSlotMin) {
        maxSlotMin = slot.durationMin;
      }
    }

    final fitting = <DumpFitMatch>[];
    final untimed = <DumpTaskModel>[];
    final tooLong = <DumpFitMatch>[];

    for (final dumpTask in dumpTasks) {
      if (dumpTask.isDeleted || dumpTask.isCleared) continue;

      final resolvedMin = resolveDumpDuration(
        dumpTask,
        durationResolver: durationResolver,
      );
      if (resolvedMin == null || resolvedMin <= 0) {
        untimed.add(dumpTask);
        continue;
      }

      final match = DumpFitMatch(
        dumpTask: dumpTask,
        estimatedDurationMin: resolvedMin,
      );
      if (resolvedMin <= maxSlotMin) {
        fitting.add(match);
      } else {
        tooLong.add(match);
      }
    }

    return DumpFitResult(
      freeBlocks: blocks,
      fittingTasks: fitting,
      untimedTasks: untimed,
      tooLongTasks: tooLong,
    );
  }

  /// Computes free slots for [date] using [FreeSlots.compute] (optionally
  /// clipped to `[minStartMinute, 1440]` for remaining slots today) and checks
  /// which waiting [dumpTasks] fit.
  static DumpFitResult forDay({
    required DateTime date,
    required Iterable<DayTask> tasks,
    required Iterable<DumpTaskModel> dumpTasks,
    Iterable<DayTask> countsTomorrow = const <DayTask>[],
    int? minStartMinute,
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final rawSlots = FreeSlots.compute(
      date: date,
      tasks: tasks,
      countsTomorrow: countsTomorrow,
    );
    final slots = minStartMinute == null
        ? rawSlots
        : _clipSlotsAfter(rawSlots, minStartMinute);
    return forFreeBlocks(
      freeBlocks: slots,
      dumpTasks: dumpTasks,
      durationResolver: durationResolver,
    );
  }

  /// Computes free slots for each day in the inclusive `[from, to]` date range
  /// using [FreeSlots.compute] and checks which waiting [dumpTasks] fit into at
  /// least one free block across the range.
  static DumpFitResult forDateRange({
    required DateTime from,
    required DateTime to,
    required Iterable<DayTask> tasks,
    required Iterable<DumpTaskModel> dumpTasks,
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final start = dateOnly(from);
    final end = dateOnly(to);
    if (end.isBefore(start)) {
      return forFreeBlocks(
        freeBlocks: const <FreeSlot>[],
        dumpTasks: dumpTasks,
        durationResolver: durationResolver,
      );
    }

    final taskList = tasks.toList(growable: false);
    final allSlots = <FreeSlot>[];
    final dayCount = daysBetween(start, end) + 1;
    for (var i = 0; i < dayCount; i++) {
      final day = addDays(start, i);
      allSlots.addAll(FreeSlots.compute(date: day, tasks: taskList));
    }

    return forFreeBlocks(
      freeBlocks: allSlots,
      dumpTasks: dumpTasks,
      durationResolver: durationResolver,
    );
  }

  /// Builds a case-insensitive title-based duration resolver from historical
  /// [tasks] and [checkins].
  ///
  /// Uses [DurationHintCalculator.estimateTypicalMinutes] when at least 3
  /// check-ins exist for a title; otherwise falls back to the most recent
  /// matching task's planned duration, or `null` if no history exists.
  static int? Function(DumpTaskModel dumpTask) durationResolverFromHistory({
    required Iterable<DayTask> tasks,
    Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
  }) {
    final taskList = tasks.toList(growable: false);
    final samples = DurationHintCalculator.buildSamples(
      tasks: taskList,
      checkins: checkins,
    );

    // Track most recent task duration per case-insensitive title.
    final latestByTitle = <String, DayTask>{};
    for (final task in taskList) {
      final key = task.title.trim().toLowerCase();
      if (key.isEmpty) continue;
      final existing = latestByTitle[key];
      if (existing == null || DayTask.compare(task, existing) > 0) {
        latestByTitle[key] = task;
      }
    }

    final cache = <String, int?>{};
    return (DumpTaskModel dumpTask) {
      final key = dumpTask.title.trim().toLowerCase();
      if (key.isEmpty) return null;
      return cache.putIfAbsent(key, () {
        final typical = DurationHintCalculator.estimateTypicalMinutes(
          title: dumpTask.title,
          samples: samples,
        );
        if (typical != null) return typical;
        return latestByTitle[key]?.durationMin;
      });
    };
  }

  /// The duration to plan [dumpTask] with: its stored duration, else the
  /// [durationResolver] guess, else `null` (unknown).
  static int? resolveDumpDuration(
    DumpTaskModel dumpTask, {
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final stored = dumpTask.durationMin;
    if (stored != null && stored > 0) return stored;
    return durationResolver?.call(dumpTask);
  }

  static List<FreeSlot> _clipSlotsAfter(List<FreeSlot> slots, int minStart) {
    final clampedStart = minStart.clamp(0, minutesPerDay);
    if (clampedStart >= minutesPerDay) return const <FreeSlot>[];
    final clipped = <FreeSlot>[];
    for (final slot in slots) {
      if (slot.endMinute <= clampedStart) continue;
      final start = math.max(slot.startMinute, clampedStart);
      if (slot.endMinute > start) {
        clipped.add(FreeSlot(startMinute: start, endMinute: slot.endMinute));
      }
    }
    return clipped;
  }
}
