import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Fast pure-Dart lookup index mapping active [TaskCheckinModel] rows to
/// resolved [DayTask] occurrences (one-off tasks, virtual repeating
/// occurrences, and single-occurrence exception rows).
@immutable
class CheckinIndex {
  const CheckinIndex._(this._byTargetKey, this._byTaskId);

  /// Indexes all non-deleted [checkins]. If duplicate active rows ever appear
  /// for the same target key, the one with the latest `updatedAt` wins.
  factory CheckinIndex.fromCheckins(Iterable<TaskCheckinModel> checkins) {
    final byTarget = <String, TaskCheckinModel>{};
    final byTask = <String, TaskCheckinModel>{};

    void putLatest(
      Map<String, TaskCheckinModel> map,
      String key,
      TaskCheckinModel candidate,
    ) {
      final existing = map[key];
      if (existing == null ||
          !candidate.updatedAt.isBefore(existing.updatedAt)) {
        map[key] = candidate;
      }
    }

    for (final checkin in checkins) {
      if (checkin.isDeleted) continue;
      putLatest(byTarget, checkin.targetKey, checkin);
      if (checkin.taskId != null && checkin.taskId!.isNotEmpty) {
        putLatest(byTask, checkin.taskId!, checkin);
      }
    }

    if (byTarget.isEmpty && byTask.isEmpty) {
      return empty;
    }
    return CheckinIndex._(
      Map<String, TaskCheckinModel>.unmodifiable(byTarget),
      Map<String, TaskCheckinModel>.unmodifiable(byTask),
    );
  }

  static const CheckinIndex empty = CheckinIndex._(
    <String, TaskCheckinModel>{},
    <String, TaskCheckinModel>{},
  );

  final Map<String, TaskCheckinModel> _byTargetKey;
  final Map<String, TaskCheckinModel> _byTaskId;

  bool get isEmpty => _byTargetKey.isEmpty && _byTaskId.isEmpty;

  /// Returns the active [TaskCheckinModel] for [task], or `null` when none
  /// exists.
  TaskCheckinModel? forTask(DayTask task) {
    if (isEmpty) return null;
    final key = TaskCheckinModel.targetKeyForDayTask(task);
    final direct = _byTargetKey[key];
    if (direct != null) return direct;
    // Fallback for any check-in stored directly against an exception row's id.
    return _byTaskId[task.id];
  }
}

/// Returns `true` when [task]'s scheduled end time (or end of day for untimed
/// tasks) has passed at wall-clock time [now], ignoring check-ins.
bool hasTaskEnded(DayTask task, DateTime now) {
  final nowKey = wallClockInstantKey(now);
  final endKey = task.isTimed
      ? wallClockMinuteKey(task.date, task.endMinute!)
      : DateTime.utc(task.date.year, task.date.month, task.date.day + 1);
  return !nowKey.isBefore(endKey);
}

/// Returns `true` when [task] counts as completed at wall-clock time [now].
///
/// PlanB rules (`docs/decisions.md`):
/// - Tasks are never manually marked done.
/// - A timed task is completed once its end time passes (`now >= endDateTime`).
/// - An untimed task is completed once its day ends
///   (`now >= date + 1 day 00:00`).
/// - Exception (D02): a past task with an active `skipped` check-in does NOT
///   count as completed. No check-in, `as_planned`, and `ran_over` all still
///   count as completed.
bool isTaskCompleted(DayTask task, DateTime now, {TaskCheckinModel? checkin}) {
  if (checkin != null &&
      !checkin.isDeleted &&
      checkin.outcome == CheckinOutcome.skipped) {
    return false;
  }
  return hasTaskEnded(task, now);
}

/// Evaluates [isTaskCompleted] using an injected [Clock] and optional
/// [DayPolicy] timezone.
bool isTaskCompletedAt(
  DayTask task, {
  required Clock clock,
  DayPolicy? policy,
  TaskCheckinModel? checkin,
}) {
  final now = policy == null ? clock.now() : policy.toZoned(clock.now());
  return isTaskCompleted(task, now, checkin: checkin);
}

/// Aggregated planned-vs-completed totals across a set of tasks or date range.
///
/// Always calculated on demand; never stored in the database.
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
/// the inclusive `[from, to]` date range are included. When [checkins] (or
/// [checkinIndex]) are provided, tasks with an active `skipped` check-in do not
/// count as completed.
CompletionSummary computeCompletionSummary({
  required Iterable<DayTask> tasks,
  required DateTime now,
  DateTime? from,
  DateTime? to,
  Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
  CheckinIndex? checkinIndex,
}) {
  final startDate = from == null ? null : dateOnly(from);
  final endDate = to == null ? null : dateOnly(to);
  final index = checkinIndex ?? CheckinIndex.fromCheckins(checkins);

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

    final checkin = index.forTask(task);
    final completed = isTaskCompleted(task, now, checkin: checkin);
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

/// Calculated check-in completion breakdown across a date range.
///
/// Splits ended tasks into:
/// - [asPlannedCount] (`as_planned` check-in)
/// - [ranOverCount] (`ran_over` check-in)
/// - [skippedCount] (`skipped` check-in — excluded from [completedCount])
/// - [noCheckinCount] (ended with no check-in — still counts as completed)
///
/// Tasks whose end time has not passed yet are tracked in [upcomingCount].
/// Never stored in the database.
@immutable
class CheckinCompletionStats {
  const CheckinCompletionStats({
    required this.asPlannedCount,
    required this.ranOverCount,
    required this.skippedCount,
    required this.noCheckinCount,
    this.upcomingCount = 0,
    this.asPlannedMin = 0,
    this.ranOverPlannedMin = 0,
    this.ranOverActualMin = 0,
    this.skippedMin = 0,
    this.noCheckinMin = 0,
  });

  static const CheckinCompletionStats empty = CheckinCompletionStats(
    asPlannedCount: 0,
    ranOverCount: 0,
    skippedCount: 0,
    noCheckinCount: 0,
  );

  final int asPlannedCount;
  final int ranOverCount;
  final int skippedCount;
  final int noCheckinCount;
  final int upcomingCount;

  final int asPlannedMin;
  final int ranOverPlannedMin;
  final int ranOverActualMin;
  final int skippedMin;
  final int noCheckinMin;

  /// Tasks that count as completed (`as_planned + ran_over + no check-in`).
  /// Skipped tasks are never included.
  int get completedCount => asPlannedCount + ranOverCount + noCheckinCount;

  /// Planned minutes of tasks that count as completed.
  int get completedMin => asPlannedMin + ranOverPlannedMin + noCheckinMin;

  /// Total tasks in the range whose end time has passed.
  int get endedCount => completedCount + skippedCount;

  /// Total tasks in the range (ended + upcoming).
  int get totalCount => endedCount + upcomingCount;

  /// Ended tasks with an explicit check-in recorded.
  int get checkedInCount => asPlannedCount + ranOverCount + skippedCount;

  /// Net overrun minutes across all `ran_over` check-ins in the range.
  int get totalOverrunMin => ranOverActualMin - ranOverPlannedMin;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckinCompletionStats &&
          asPlannedCount == other.asPlannedCount &&
          ranOverCount == other.ranOverCount &&
          skippedCount == other.skippedCount &&
          noCheckinCount == other.noCheckinCount &&
          upcomingCount == other.upcomingCount &&
          asPlannedMin == other.asPlannedMin &&
          ranOverPlannedMin == other.ranOverPlannedMin &&
          ranOverActualMin == other.ranOverActualMin &&
          skippedMin == other.skippedMin &&
          noCheckinMin == other.noCheckinMin;

  @override
  int get hashCode => Object.hash(
    asPlannedCount,
    ranOverCount,
    skippedCount,
    noCheckinCount,
    upcomingCount,
    asPlannedMin,
    ranOverPlannedMin,
    ranOverActualMin,
    skippedMin,
    noCheckinMin,
  );

  @override
  String toString() =>
      'CheckinCompletionStats(asPlanned: $asPlannedCount, '
      'ranOver: $ranOverCount, skipped: $skippedCount, '
      'noCheckin: $noCheckinCount, upcoming: $upcomingCount)';
}

/// Computes [CheckinCompletionStats] for [tasks] and [checkins] over the
/// optional inclusive `[from, to]` date range evaluated at wall-clock [now].
CheckinCompletionStats computeCheckinCompletionStats({
  required Iterable<DayTask> tasks,
  required DateTime now,
  Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
  CheckinIndex? checkinIndex,
  DateTime? from,
  DateTime? to,
}) {
  final startDate = from == null ? null : dateOnly(from);
  final endDate = to == null ? null : dateOnly(to);
  final index = checkinIndex ?? CheckinIndex.fromCheckins(checkins);

  var asPlannedCount = 0;
  var ranOverCount = 0;
  var skippedCount = 0;
  var noCheckinCount = 0;
  var upcomingCount = 0;

  var asPlannedMin = 0;
  var ranOverPlannedMin = 0;
  var ranOverActualMin = 0;
  var skippedMin = 0;
  var noCheckinMin = 0;

  for (final task in tasks) {
    if (startDate != null && task.date.isBefore(startDate)) continue;
    if (endDate != null && task.date.isAfter(endDate)) continue;

    if (!hasTaskEnded(task, now)) {
      upcomingCount += 1;
      continue;
    }

    final checkin = index.forTask(task);
    if (checkin == null) {
      noCheckinCount += 1;
      noCheckinMin += task.durationMin;
      continue;
    }

    switch (checkin.outcome) {
      case CheckinOutcome.asPlanned:
        asPlannedCount += 1;
        asPlannedMin += task.durationMin;
      case CheckinOutcome.ranOver:
        ranOverCount += 1;
        ranOverPlannedMin += task.durationMin;
        ranOverActualMin += checkin.actualDurationMin ?? task.durationMin;
      case CheckinOutcome.skipped:
        skippedCount += 1;
        skippedMin += task.durationMin;
    }
  }

  return CheckinCompletionStats(
    asPlannedCount: asPlannedCount,
    ranOverCount: ranOverCount,
    skippedCount: skippedCount,
    noCheckinCount: noCheckinCount,
    upcomingCount: upcomingCount,
    asPlannedMin: asPlannedMin,
    ranOverPlannedMin: ranOverPlannedMin,
    ranOverActualMin: ranOverActualMin,
    skippedMin: skippedMin,
    noCheckinMin: noCheckinMin,
  );
}

/// Clock-aware variant of [computeCheckinCompletionStats].
CheckinCompletionStats computeCheckinCompletionStatsAt({
  required Iterable<DayTask> tasks,
  required Clock clock,
  DayPolicy? policy,
  Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
  CheckinIndex? checkinIndex,
  DateTime? from,
  DateTime? to,
}) {
  final now = policy == null ? clock.now() : policy.toZoned(clock.now());
  return computeCheckinCompletionStats(
    tasks: tasks,
    now: now,
    checkins: checkins,
    checkinIndex: checkinIndex,
    from: from,
    to: to,
  );
}
