import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_detail_providers.g.dart';

/// Resolves the calendar date for a `/task/:id` route when the `date` query
/// parameter wasn't supplied (e.g. a deep link).
@riverpod
Future<DateTime?> taskDetailResolvedDate(
  Ref ref,
  String taskId,
  String? occurrenceDateParam,
) async {
  final parsed = parseIsoDateOrNull(occurrenceDateParam);
  if (parsed != null) return parsed;
  final target = await ref
      .watch(taskRepositoryProvider)
      .resolveEditTarget(id: taskId);
  if (target == null) return null;
  if (target.isRepeating) {
    return target.existingException?.date ?? target.occurrenceDate;
  }
  return target.task?.date;
}

/// Watches a repeating series by [seriesId] for Task Detail's live repeat
/// summary pill and delete scope sheet.
@riverpod
Stream<TaskSeriesModel?> taskDetailSeries(Ref ref, String seriesId) {
  return ref.watch(taskSeriesRepositoryProvider).watchTaskSeriesById(seriesId);
}

/// Watches the live check-in for a Task Detail occurrence (one-off task or
/// repeating occurrence).
@riverpod
Stream<TaskCheckinModel?> taskDetailCheckin(Ref ref, DayTask task) {
  return ref.watch(checkinRepositoryProvider).watchCheckinForTask(task);
}

/// Actions for deleting and restoring tasks from Task Detail.
///
/// Captures its concrete dependencies up front so async delete/restore calls
/// (including SnackBar Undo callbacks after the sheet closes) never depend on
/// a disposed Riverpod `Ref`.
class TaskDetailActions {
  const TaskDetailActions({
    required this.taskRepository,
    required this.taskSeriesRepository,
    required this.clock,
    required this.idGenerator,
    required this.analytics,
    required this.checkinRepository,
  });

  final TaskRepository taskRepository;
  final TaskSeriesRepository taskSeriesRepository;
  final Clock clock;
  final IdGenerator idGenerator;
  final PlanBAnalytics analytics;
  final CheckinRepository checkinRepository;

  /// Records or changes the check-in for [task]. Repeating occurrences are
  /// keyed by `(series_id, occurrence_date)`, so the series is never edited.
  Future<void> recordCheckin({
    required String userId,
    required DayTask task,
    required CheckinOutcome outcome,
    int? actualDurationMin,
  }) async {
    await checkinRepository.recordCheckin(
      userId: userId,
      task: task,
      outcome: outcome,
      actualDurationMin: actualDurationMin,
    );
  }

  /// Clears the check-in for [task], back to "no check-in" (completed).
  Future<void> clearCheckin(DayTask task) =>
      checkinRepository.clearCheckinForTask(task);

  Future<void> deleteOneOff(DayTask task) async {
    await taskRepository.softDeleteTask(task.id);
    analytics.trackTaskDeleted(
      kind: task.kind,
      durationMin: task.durationMin,
      hasTime: task.isTimed,
      isRepeating: false,
      hasLabel: task.label != null,
    );
  }

  Future<void> undoDeleteOneOff(String taskId) async {
    await taskRepository.restoreTask(taskId);
  }

  Future<bool> deleteRepeating({
    required DayTask task,
    required SeriesEditScope scope,
  }) async {
    final seriesId = task.seriesId;
    if (seriesId == null || seriesId.isEmpty) return false;

    final series = await taskSeriesRepository.getTaskSeries(seriesId);
    if (series == null) return false;

    final existingExceptions = await taskRepository.getExceptionsForSeries(
      seriesId,
    );
    final occurrenceDate = dateOnly(task.occurrenceDate ?? task.date);

    final plan = SeriesEditor.planDelete(
      series: series,
      occurrenceDate: occurrenceDate,
      scope: scope,
      clock: clock,
      idGenerator: idGenerator,
      existingExceptions: existingExceptions,
    );

    await taskRepository.applySeriesMutationPlan(plan);
    analytics.trackTaskDeleted(
      kind: task.kind,
      durationMin: task.durationMin,
      hasTime: task.isTimed,
      isRepeating: true,
      hasLabel: task.label != null,
      deleteScope: scope,
    );
    return true;
  }
}

@riverpod
TaskDetailActions taskDetailActions(Ref ref) => TaskDetailActions(
  taskRepository: ref.watch(taskRepositoryProvider),
  taskSeriesRepository: ref.watch(taskSeriesRepositoryProvider),
  clock: ref.watch(clockProvider),
  idGenerator: ref.watch(idGeneratorProvider),
  analytics: ref.watch(planBAnalyticsProvider),
  checkinRepository: ref.watch(checkinRepositoryProvider),
);
