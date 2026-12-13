import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Returns `true` when [task] counts as completed at wall-clock time [now].
///
/// PlanB rules:
/// - Tasks are never manually marked done.
/// - A timed task is completed once its end time passes (`now >= endDateTime`).
/// - An untimed task is completed once its day ends
///   (`now >= date + 1 day 00:00`).
bool isTaskCompleted(DayTask task, DateTime now) {
  final nowKey = wallClockInstantKey(now);
  final endKey = task.isTimed
      ? wallClockMinuteKey(task.date, task.endMinute!)
      : DateTime.utc(task.date.year, task.date.month, task.date.day + 1);
  return !nowKey.isBefore(endKey);
}

/// Evaluates [isTaskCompleted] using an injected [Clock] and optional
/// [DayPolicy] timezone.
bool isTaskCompletedAt(
  DayTask task, {
  required Clock clock,
  DayPolicy? policy,
}) {
  final now = policy == null ? clock.now() : policy.toZoned(clock.now());
  return isTaskCompleted(task, now);
}

/// Aggregated planned-vs-completed totals across a set of tasks or date range.
@immutable
class CompletionSummary {
  const CompletionSummary({
    required this.plannedMin,
    required this.completedMin,
    required this.plannedCount,
    required this.completedCount,
    required this.fixedPlannedMin,
    required this.fixedCompletedMin,
    required this.flexiblePlannedMin,
    required this.flexibleCompletedMin,
  });

  final int plannedMin;
  final int completedMin;
  final int plannedCount;
  final int completedCount;
  final int fixedPlannedMin;
  final int fixedCompletedMin;
  final int flexiblePlannedMin;
  final int flexibleCompletedMin;

  int get remainingMin => plannedMin - completedMin;

  int get remainingCount => plannedCount - completedCount;

  /// Completed minutes divided by planned minutes (`0.0` when [plannedMin]
  /// is `0`).
  double get completionRatio =>
      plannedMin == 0 ? 0.0 : completedMin / plannedMin;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompletionSummary &&
          plannedMin == other.plannedMin &&
          completedMin == other.completedMin &&
          plannedCount == other.plannedCount &&
          completedCount == other.completedCount &&
          fixedPlannedMin == other.fixedPlannedMin &&
          fixedCompletedMin == other.fixedCompletedMin &&
          flexiblePlannedMin == other.flexiblePlannedMin &&
          flexibleCompletedMin == other.flexibleCompletedMin;

  @override
  int get hashCode => Object.hash(
    plannedMin,
    completedMin,
    plannedCount,
    completedCount,
    fixedPlannedMin,
    fixedCompletedMin,
    flexiblePlannedMin,
    flexibleCompletedMin,
  );

  @override
  String toString() =>
      'CompletionSummary(plannedMin: $plannedMin, completedMin: $completedMin, '
      'plannedCount: $plannedCount, completedCount: $completedCount)';
}

/// Computes planned-vs-completed totals for [tasks] evaluated at [now].
///
/// When [from] and/or [to] are provided, only tasks whose `date` falls within
/// the inclusive `[from, to]` date range are included.
CompletionSummary computeCompletionSummary({
  required Iterable<DayTask> tasks,
  required DateTime now,
  DateTime? from,
  DateTime? to,
}) {
  final startDate = from == null ? null : dateOnly(from);
  final endDate = to == null ? null : dateOnly(to);

  var plannedMin = 0;
  var completedMin = 0;
  var plannedCount = 0;
  var completedCount = 0;
  var fixedPlannedMin = 0;
  var fixedCompletedMin = 0;
  var flexiblePlannedMin = 0;
  var flexibleCompletedMin = 0;

  for (final task in tasks) {
    if (startDate != null && task.date.isBefore(startDate)) continue;
    if (endDate != null && task.date.isAfter(endDate)) continue;

    final completed = isTaskCompleted(task, now);
    plannedMin += task.durationMin;
    plannedCount += 1;

    switch (task.kind) {
      case TaskKind.fixed:
        fixedPlannedMin += task.durationMin;
        if (completed) fixedCompletedMin += task.durationMin;
      case TaskKind.flexible:
        flexiblePlannedMin += task.durationMin;
        if (completed) flexibleCompletedMin += task.durationMin;
    }

    if (completed) {
      completedMin += task.durationMin;
      completedCount += 1;
    }
  }

  return CompletionSummary(
    plannedMin: plannedMin,
    completedMin: completedMin,
    plannedCount: plannedCount,
    completedCount: completedCount,
    fixedPlannedMin: fixedPlannedMin,
    fixedCompletedMin: fixedCompletedMin,
    flexiblePlannedMin: flexiblePlannedMin,
    flexibleCompletedMin: flexibleCompletedMin,
  );
}
