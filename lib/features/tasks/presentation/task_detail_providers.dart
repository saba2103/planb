import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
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

/// Actions for deleting and restoring tasks from Task Detail.
class TaskDetailActions {
  const TaskDetailActions(this._ref);

  final Ref _ref;

  Future<void> deleteOneOff(DayTask task) async {
    await _ref.read(taskRepositoryProvider).softDeleteTask(task.id);
    _ref
        .read(planBAnalyticsProvider)
        .trackTaskDeleted(
          kind: task.kind,
          durationMin: task.durationMin,
          hasTime: task.isTimed,
          isRepeating: false,
          hasLabel: task.label != null,
        );
  }

  Future<void> undoDeleteOneOff(String taskId) async {
    await _ref.read(taskRepositoryProvider).restoreTask(taskId);
  }

  Future<bool> deleteRepeating({
    required DayTask task,
    required SeriesEditScope scope,
  }) async {
    final seriesId = task.seriesId;
    if (seriesId == null || seriesId.isEmpty) return false;

    final seriesRepo = _ref.read(taskSeriesRepositoryProvider);
    final taskRepo = _ref.read(taskRepositoryProvider);
    final series = await seriesRepo.getTaskSeries(seriesId);
    if (series == null) return false;

    final existingExceptions = await taskRepo.getExceptionsForSeries(seriesId);
    final occurrenceDate = dateOnly(task.occurrenceDate ?? task.date);

    final plan = SeriesEditor.planDelete(
      series: series,
      occurrenceDate: occurrenceDate,
      scope: scope,
      clock: _ref.read(clockProvider),
      idGenerator: _ref.read(idGeneratorProvider),
      existingExceptions: existingExceptions,
    );

    await taskRepo.applySeriesMutationPlan(plan);
    _ref
        .read(planBAnalyticsProvider)
        .trackTaskDeleted(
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
TaskDetailActions taskDetailActions(Ref ref) => TaskDetailActions(ref);
