import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Current phase of today's committed schedule (R1 Home wind-down).
enum DayPhase {
  /// Today still has upcoming/in-progress Fixed tasks, or has no Fixed tasks
  /// other than Sleep.
  active,

  /// Today's last Fixed task has ended; countdown stays decimal but goes quiet.
  windDown,
}

/// Calculated day-phase snapshot for a single calendar date.
@immutable
class DayPhaseSnapshot {
  DayPhaseSnapshot({
    required this.phase,
    required DateTime date,
    required this.fixedTaskCount,
    required this.hasUntimedFixedTask,
    this.lastFixedTask,
    this.lastFixedEndMinute,
  }) : date = dateOnly(date);

  final DayPhase phase;
  final DateTime date;
  final int fixedTaskCount;
  final bool hasUntimedFixedTask;
  final DayTask? lastFixedTask;
  final int? lastFixedEndMinute;

  bool get isWindDown => phase == DayPhase.windDown;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayPhaseSnapshot &&
          phase == other.phase &&
          date == other.date &&
          fixedTaskCount == other.fixedTaskCount &&
          hasUntimedFixedTask == other.hasUntimedFixedTask &&
          lastFixedTask == other.lastFixedTask &&
          lastFixedEndMinute == other.lastFixedEndMinute;

  @override
  int get hashCode => Object.hash(
    phase,
    date,
    fixedTaskCount,
    hasUntimedFixedTask,
    lastFixedTask,
    lastFixedEndMinute,
  );

  @override
  String toString() =>
      'DayPhaseSnapshot(phase: ${phase.name}, date: ${formatIsoDate(date)}, '
      'fixedTaskCount: $fixedTaskCount, '
      'lastFixedEndMinute: $lastFixedEndMinute)';
}

/// Pure-Dart calculator determining whether today's last Fixed task has ended
/// (wind-down).
///
/// Rules:
/// - Only Fixed tasks belonging to `date`
///   (`isSameCalendarDate(task.date, date)`) are considered. Tomorrow's
///   midnight-crossing tasks (`countsTomorrow`) belong to tomorrow and never
///   block tonight's wind-down.
/// - The user's sleep task ([sleepTasks]) is left out (Q27, Q59), so a night
///   ending at 7 AM never starts wind-down. A day whose only Fixed task is
///   Sleep counts as a day with no Fixed tasks.
/// - If there are zero Fixed tasks today, or any Fixed task today is untimed
///   (ends at midnight), the day is not in wind-down ([DayPhase.active]).
/// - Otherwise, once `now >= lastFixedTask.endDateTime`, the phase
///   transitions to [DayPhase.windDown].
abstract final class DayPhaseCalculator {
  /// Evaluates today's [DayPhaseSnapshot] using the injected [clock] and
  /// [policy]. See [evaluateAt] for [sleepFlagInUse].
  static DayPhaseSnapshot evaluate({
    required Iterable<DayTask> tasks,
    required Clock clock,
    DayPolicy policy = const DayPolicy(),
    bool sleepFlagInUse = false,
  }) {
    final zonedNow = policy.toZoned(clock.now());
    final today = DateTime.utc(zonedNow.year, zonedNow.month, zonedNow.day);
    return evaluateAt(
      date: today,
      tasks: tasks,
      now: zonedNow,
      sleepFlagInUse: sleepFlagInUse,
    );
  }

  /// Evaluates [DayPhaseSnapshot] for calendar [date] at wall-clock [now].
  ///
  /// [sleepFlagInUse] turns off the "Sleep" title fallback for users whose
  /// sleep task carries the flag (see [sleepTasks]).
  static DayPhaseSnapshot evaluateAt({
    required DateTime date,
    required Iterable<DayTask> tasks,
    required DateTime now,
    bool sleepFlagInUse = false,
  }) {
    final targetDate = dateOnly(date);
    final sleep = sleepTasks(tasks, flagInUse: sleepFlagInUse).toSet();
    var fixedCount = 0;
    var hasUntimedFixed = false;
    DayTask? lastTimedFixed;
    int? lastEndMinute;

    for (final task in tasks) {
      if (task.kind != TaskKind.fixed) continue;
      if (!isSameCalendarDate(task.date, targetDate)) continue;
      if (sleep.contains(task)) continue;
      fixedCount += 1;

      if (task.isUntimed) {
        hasUntimedFixed = true;
        continue;
      }

      final endMin = task.endMinute!;
      if (lastEndMinute == null ||
          endMin > lastEndMinute ||
          (endMin == lastEndMinute &&
              lastTimedFixed != null &&
              DayTask.compare(task, lastTimedFixed) > 0)) {
        lastEndMinute = endMin;
        lastTimedFixed = task;
      }
    }

    if (fixedCount == 0 || hasUntimedFixed || lastEndMinute == null) {
      return DayPhaseSnapshot(
        phase: DayPhase.active,
        date: targetDate,
        fixedTaskCount: fixedCount,
        hasUntimedFixedTask: hasUntimedFixed,
        lastFixedTask: lastTimedFixed,
        lastFixedEndMinute: lastEndMinute,
      );
    }

    final nowKey = wallClockInstantKey(now);
    final endKey = wallClockMinuteKey(targetDate, lastEndMinute);
    final isWindDown = !nowKey.isBefore(endKey);

    return DayPhaseSnapshot(
      phase: isWindDown ? DayPhase.windDown : DayPhase.active,
      date: targetDate,
      fixedTaskCount: fixedCount,
      hasUntimedFixedTask: false,
      lastFixedTask: lastTimedFixed,
      lastFixedEndMinute: lastEndMinute,
    );
  }
}
