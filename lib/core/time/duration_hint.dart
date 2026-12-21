import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';

/// A single historical task occurrence paired with its check-in, used as input
/// to [DurationHintCalculator].
@immutable
class DurationHintSample {
  DurationHintSample({
    required this.title,
    required DateTime occurrenceDate,
    required this.plannedDurationMin,
    required this.checkin,
    this.seriesId,
    this.startMinute,
  }) : assert(plannedDurationMin > 0, 'plannedDurationMin must be positive'),
       occurrenceDate = dateOnly(occurrenceDate);

  final String title;
  final String? seriesId;
  final DateTime occurrenceDate;
  final int? startMinute;
  final int plannedDurationMin;
  final TaskCheckinModel checkin;

  /// Effective actual duration in minutes for this sample, or `null` when the
  /// occurrence cannot inform duration (deleted or `skipped` check-in).
  int? get effectiveActualDurationMin {
    if (checkin.isDeleted) return null;
    switch (checkin.outcome) {
      case CheckinOutcome.asPlanned:
        final actual = checkin.actualDurationMin ?? plannedDurationMin;
        return actual > 0 ? actual : null;
      case CheckinOutcome.ranOver:
        final actual = checkin.actualDurationMin;
        return (actual != null && actual > 0) ? actual : null;
      case CheckinOutcome.skipped:
        // Skipped occurrences never took place and have no actual duration.
        return null;
    }
  }
}

/// Calculated "usually takes" duration hint for a task title or repeating
/// series.
///
/// Always computed on demand from past check-ins; never stored.
@immutable
class DurationHint {
  const DurationHint({
    required this.typicalMin,
    required this.sampleCount,
    required this.plannedDurationMin,
    this.ranOverCount = 0,
  });

  /// Median actual duration across the last up to 10 non-skipped check-ins,
  /// rounded to the nearest 5 minutes.
  final int typicalMin;

  /// Number of historical check-ins used (`3..10`).
  final int sampleCount;

  /// Planned duration that this hint was evaluated against.
  final int plannedDurationMin;

  /// Count of `ran_over` check-ins among the sampled occurrences.
  final int ranOverCount;

  int get deltaMin => typicalMin - plannedDurationMin;

  bool get runsLonger => typicalMin > plannedDurationMin;

  bool get runsShorter => typicalMin < plannedDurationMin;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DurationHint &&
          typicalMin == other.typicalMin &&
          sampleCount == other.sampleCount &&
          plannedDurationMin == other.plannedDurationMin &&
          ranOverCount == other.ranOverCount;

  @override
  int get hashCode =>
      Object.hash(typicalMin, sampleCount, plannedDurationMin, ranOverCount);

  @override
  String toString() =>
      'DurationHint(typicalMin: $typicalMin, sampleCount: $sampleCount, '
      'plannedDurationMin: $plannedDurationMin, ranOverCount: $ranOverCount)';
}

/// Pure-Dart calculator for the `"usually takes"` duration hint (R2 Create
/// Task / R6 Charts).
///
/// Rules:
/// - Matches historical occurrences by `seriesId` (when provided) or
///   case-insensitive trimmed `title`.
/// - Considers up to the last [maxSamples] (`10`) occurrences with active
///   non-skipped check-ins, ordered most-recent first.
/// - Only returns a hint when there are at least [minSamples] (`3`) samples
///   AND the rounded typical duration differs from `plannedDurationMin` by at
///   least [minDifferenceMin] (`10`) minutes.
/// - Typical duration is the median actual duration rounded to the nearest
///   [roundingStepMin] (`5`) minutes (clamped to `>= 5`).
abstract final class DurationHintCalculator {
  static const int minSamples = 3;
  static const int maxSamples = 10;
  static const int minDifferenceMin = 10;
  static const int roundingStepMin = 5;

  /// Pairs resolved [tasks] with their matching active [checkins] into
  /// [DurationHintSample]s.
  static List<DurationHintSample> buildSamples({
    required Iterable<DayTask> tasks,
    required Iterable<TaskCheckinModel> checkins,
  }) {
    final index = CheckinIndex.fromCheckins(checkins);
    if (index.isEmpty) return const <DurationHintSample>[];

    final samples = <DurationHintSample>[];
    for (final task in tasks) {
      final checkin = index.forTask(task);
      if (checkin == null || checkin.isDeleted) continue;
      samples.add(
        DurationHintSample(
          title: task.title,
          seriesId: task.seriesId,
          occurrenceDate: task.occurrenceDate ?? task.date,
          startMinute: task.startMinute,
          plannedDurationMin: task.durationMin,
          checkin: checkin,
        ),
      );
    }
    return List<DurationHintSample>.unmodifiable(samples);
  }

  /// Computes a [DurationHint] directly from resolved [tasks] and [checkins].
  static DurationHint? computeFromTasks({
    required String title,
    required int plannedDurationMin,
    required Iterable<DayTask> tasks,
    required Iterable<TaskCheckinModel> checkins,
    String? seriesId,
  }) {
    return compute(
      title: title,
      seriesId: seriesId,
      plannedDurationMin: plannedDurationMin,
      samples: buildSamples(tasks: tasks, checkins: checkins),
    );
  }

  /// Computes a [DurationHint] from pre-built [samples].
  static DurationHint? compute({
    required String title,
    required int plannedDurationMin,
    required Iterable<DurationHintSample> samples,
    String? seriesId,
  }) {
    if (plannedDurationMin <= 0) return null;
    final normalizedTitle = title.trim().toLowerCase();
    final hasSeries = seriesId != null && seriesId.isNotEmpty;
    if (normalizedTitle.isEmpty && !hasSeries) return null;

    final matching = <DurationHintSample>[];
    for (final sample in samples) {
      if (sample.effectiveActualDurationMin == null) continue;
      final matchesSeries = hasSeries && sample.seriesId == seriesId;
      final matchesTitle =
          normalizedTitle.isNotEmpty &&
          sample.title.trim().toLowerCase() == normalizedTitle;
      if (matchesSeries || matchesTitle) {
        matching.add(sample);
      }
    }

    if (matching.length < minSamples) return null;

    // Order most-recent first so we take the last up to 10 occurrences.
    matching.sort((a, b) {
      final dateCmp = b.occurrenceDate.compareTo(a.occurrenceDate);
      if (dateCmp != 0) return dateCmp;
      final aStart = a.startMinute ?? -100000;
      final bStart = b.startMinute ?? -100000;
      final startCmp = bStart.compareTo(aStart);
      if (startCmp != 0) return startCmp;
      return b.checkin.updatedAt.compareTo(a.checkin.updatedAt);
    });

    final recent = matching.length > maxSamples
        ? matching.sublist(0, maxSamples)
        : matching;

    final durations =
        recent.map((s) => s.effectiveActualDurationMin!).toList(growable: false)
          ..sort();
    final median = _median(durations);
    final typicalMin = math.max(
      roundingStepMin,
      (median / roundingStepMin).round() * roundingStepMin,
    );

    if ((typicalMin - plannedDurationMin).abs() < minDifferenceMin) {
      return null;
    }

    final ranOverCount = recent
        .where((s) => s.checkin.outcome == CheckinOutcome.ranOver)
        .length;

    return DurationHint(
      typicalMin: typicalMin,
      sampleCount: recent.length,
      plannedDurationMin: plannedDurationMin,
      ranOverCount: ranOverCount,
    );
  }

  /// Computes the typical duration (median rounded to 5 minutes) for [title]
  /// when at least [minSamples] check-ins exist, without requiring a planned
  /// duration comparison. Useful for estimating dump task durations.
  static int? estimateTypicalMinutes({
    required String title,
    required Iterable<DurationHintSample> samples,
    String? seriesId,
  }) {
    final normalizedTitle = title.trim().toLowerCase();
    final hasSeries = seriesId != null && seriesId.isNotEmpty;
    if (normalizedTitle.isEmpty && !hasSeries) return null;

    final matching = <DurationHintSample>[];
    for (final sample in samples) {
      if (sample.effectiveActualDurationMin == null) continue;
      final matchesSeries = hasSeries && sample.seriesId == seriesId;
      final matchesTitle =
          normalizedTitle.isNotEmpty &&
          sample.title.trim().toLowerCase() == normalizedTitle;
      if (matchesSeries || matchesTitle) {
        matching.add(sample);
      }
    }

    if (matching.length < minSamples) return null;

    matching.sort((a, b) {
      final dateCmp = b.occurrenceDate.compareTo(a.occurrenceDate);
      if (dateCmp != 0) return dateCmp;
      return b.checkin.updatedAt.compareTo(a.checkin.updatedAt);
    });

    final recent = matching.length > maxSamples
        ? matching.sublist(0, maxSamples)
        : matching;
    final durations =
        recent.map((s) => s.effectiveActualDurationMin!).toList(growable: false)
          ..sort();
    final median = _median(durations);
    return math.max(
      roundingStepMin,
      (median / roundingStepMin).round() * roundingStepMin,
    );
  }

  static double _median(List<int> sortedValues) {
    final n = sortedValues.length;
    final mid = n ~/ 2;
    if (n.isOdd) {
      return sortedValues[mid].toDouble();
    }
    return (sortedValues[mid - 1] + sortedValues[mid]) / 2.0;
  }
}
