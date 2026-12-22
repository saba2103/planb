import 'package:meta/meta.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Google Calendar–style scope when editing or deleting a repeating task.
enum SeriesEditScope {
  /// Only the selected occurrence.
  thisTask,

  /// The selected occurrence and all future occurrences.
  thisAndFollowing,

  /// Every occurrence in the series.
  allTasks,
}

/// Desired field values when editing a repeating task or series.
@immutable
class SeriesTaskChanges {
  const SeriesTaskChanges({
    required this.title,
    required this.kind,
    required this.durationMin,
    this.labelId,
    this.startMinute,
    this.remindOffsetMin,
    this.date,
    this.rrule,
    this.endsOn,
    this.clearEndsOn = false,
  });

  final String title;
  final TaskKind kind;
  final int durationMin;
  final String? labelId;
  final int? startMinute;
  final int? remindOffsetMin;

  /// Optional target date for [SeriesEditScope.thisTask] (when moving a single
  /// occurrence to another date). Defaults to the original `occurrenceDate`.
  final DateTime? date;

  /// Optional replacement RRULE for [SeriesEditScope.thisAndFollowing] or
  /// [SeriesEditScope.allTasks]. Defaults to the existing series RRULE.
  final String? rrule;

  /// Optional replacement `endsOn` for [SeriesEditScope.thisAndFollowing] or
  /// [SeriesEditScope.allTasks].
  final DateTime? endsOn;

  /// Explicitly clears `endsOn` to `null` (repeat forever) when `true`.
  final bool clearEndsOn;
}

/// Pure-data database mutation plan produced by [SeriesEditor].
@immutable
class SeriesMutationPlan {
  SeriesMutationPlan({
    List<TaskSeriesModel> seriesToInsert = const <TaskSeriesModel>[],
    List<TaskSeriesModel> seriesToUpdate = const <TaskSeriesModel>[],
    List<String> seriesIdsToSoftDelete = const <String>[],
    List<TaskModel> tasksToInsert = const <TaskModel>[],
    List<TaskModel> tasksToUpdate = const <TaskModel>[],
    List<String> taskIdsToSoftDelete = const <String>[],
  }) : seriesToInsert = List<TaskSeriesModel>.unmodifiable(seriesToInsert),
       seriesToUpdate = List<TaskSeriesModel>.unmodifiable(seriesToUpdate),
       seriesIdsToSoftDelete = List<String>.unmodifiable(seriesIdsToSoftDelete),
       tasksToInsert = List<TaskModel>.unmodifiable(tasksToInsert),
       tasksToUpdate = List<TaskModel>.unmodifiable(tasksToUpdate),
       taskIdsToSoftDelete = List<String>.unmodifiable(taskIdsToSoftDelete);

  final List<TaskSeriesModel> seriesToInsert;
  final List<TaskSeriesModel> seriesToUpdate;
  final List<String> seriesIdsToSoftDelete;
  final List<TaskModel> tasksToInsert;
  final List<TaskModel> tasksToUpdate;
  final List<String> taskIdsToSoftDelete;

  bool get isEmpty =>
      seriesToInsert.isEmpty &&
      seriesToUpdate.isEmpty &&
      seriesIdsToSoftDelete.isEmpty &&
      tasksToInsert.isEmpty &&
      tasksToUpdate.isEmpty &&
      taskIdsToSoftDelete.isEmpty;
}

/// Pure functions implementing PlanB's three edit and delete scopes for
/// repeating task series.
abstract final class SeriesEditor {
  /// Plans the rows to insert, update, and soft-delete when editing a repeating
  /// task occurrence at [occurrenceDate] under [scope].
  ///
  /// - [SeriesEditScope.thisTask]: upserts a single-occurrence exception row.
  /// - [SeriesEditScope.thisAndFollowing]: ends the old series the day before
  ///   [occurrenceDate] and creates a new series starting on [occurrenceDate]
  ///   (when [occurrenceDate] is on or before `series.startsOn`, updates the
  ///   series in place so `ends_on >= starts_on` is never violated).
  /// - [SeriesEditScope.allTasks]: updates the series in place; keeps
  ///   cancellations and soft-deletes single-occurrence edits (our default).
  static SeriesMutationPlan planEdit({
    required TaskSeriesModel series,
    required DateTime occurrenceDate,
    required SeriesEditScope scope,
    required SeriesTaskChanges changes,
    required Clock clock,
    required IdGenerator idGenerator,
    Iterable<TaskModel> existingExceptions = const <TaskModel>[],
  }) {
    final occDate = dateOnly(occurrenceDate);
    final nowUtc = clock.nowUtc();
    final activeExceptions = _activeExceptionsForSeries(
      series.id,
      existingExceptions,
    );
    final trimmedTitle = changes.title.trim();

    switch (scope) {
      case SeriesEditScope.thisTask:
        final effectiveDate = dateOnly(changes.date ?? occDate);
        final existing = _findExceptionForDate(activeExceptions, occDate);
        if (existing != null) {
          return SeriesMutationPlan(
            tasksToUpdate: <TaskModel>[
              existing.copyWith(
                title: trimmedTitle,
                labelId: changes.labelId,
                kind: changes.kind,
                date: effectiveDate,
                startMinute: changes.startMinute,
                durationMin: changes.durationMin,
                remindOffsetMin: changes.remindOffsetMin,
                isCancelled: false,
                updatedAt: nowUtc,
              ),
            ],
          );
        }
        return SeriesMutationPlan(
          tasksToInsert: <TaskModel>[
            TaskModel(
              id: idGenerator.nextId(),
              userId: series.userId,
              title: trimmedTitle,
              labelId: changes.labelId,
              kind: changes.kind,
              date: effectiveDate,
              startMinute: changes.startMinute,
              durationMin: changes.durationMin,
              remindOffsetMin: changes.remindOffsetMin,
              seriesId: series.id,
              occurrenceDate: occDate,
              isSleep: series.isSleep,
              createdAt: nowUtc,
              updatedAt: nowUtc,
            ),
          ],
        );

      case SeriesEditScope.thisAndFollowing:
        final startsOn = dateOnly(series.startsOn);
        final nextEndsOn = changes.clearEndsOn
            ? null
            : (changes.endsOn != null
                  ? dateOnly(changes.endsOn!)
                  : series.endsOn);
        // PRODUCT-QUESTION: When splitting a COUNT-bounded series via
        // "This and following" without an explicit replacement RRULE, should
        // the new series automatically decrement COUNT by prior occurrences or
        // keep the rule as-is? Simplest default: reuse `changes.rrule ??
        // series.rrule` and let callers pass an adjusted rule when needed.
        final nextRrule = (changes.rrule ?? series.rrule).trim();

        final supersededExceptionIds = activeExceptions
            .where((e) => !dateOnly(e.occurrenceDate!).isBefore(occDate))
            .map((e) => e.id)
            .toList(growable: false);

        if (!occDate.isAfter(startsOn)) {
          // Splitting at the very start of the series would make
          // `ends_on < starts_on`, violating DB check constraints; update in
          // place instead.
          return SeriesMutationPlan(
            seriesToUpdate: <TaskSeriesModel>[
              series.copyWith(
                title: trimmedTitle,
                labelId: changes.labelId,
                kind: changes.kind,
                startMinute: changes.startMinute,
                durationMin: changes.durationMin,
                rrule: nextRrule,
                endsOn: nextEndsOn,
                remindOffsetMin: changes.remindOffsetMin,
                updatedAt: nowUtc,
              ),
            ],
            taskIdsToSoftDelete: supersededExceptionIds,
          );
        }

        final dayBefore = addDays(occDate, -1);
        final endedOldSeries = series.copyWith(
          endsOn: dayBefore,
          updatedAt: nowUtc,
        );
        final newSeries = TaskSeriesModel(
          id: idGenerator.nextId(),
          userId: series.userId,
          title: trimmedTitle,
          labelId: changes.labelId,
          kind: changes.kind,
          startMinute: changes.startMinute,
          durationMin: changes.durationMin,
          rrule: nextRrule,
          startsOn: occDate,
          endsOn: nextEndsOn,
          remindOffsetMin: changes.remindOffsetMin,
          // Retiming or renaming the sleep routine keeps the flag (Q37).
          isSleep: series.isSleep,
          createdAt: nowUtc,
          updatedAt: nowUtc,
        );
        return SeriesMutationPlan(
          seriesToUpdate: <TaskSeriesModel>[endedOldSeries],
          seriesToInsert: <TaskSeriesModel>[newSeries],
          taskIdsToSoftDelete: supersededExceptionIds,
        );

      case SeriesEditScope.allTasks:
        final nextEndsOn = changes.clearEndsOn
            ? null
            : (changes.endsOn != null
                  ? dateOnly(changes.endsOn!)
                  : series.endsOn);
        final nextRrule = (changes.rrule ?? series.rrule).trim();
        final updatedSeries = series.copyWith(
          title: trimmedTitle,
          labelId: changes.labelId,
          kind: changes.kind,
          startMinute: changes.startMinute,
          durationMin: changes.durationMin,
          rrule: nextRrule,
          endsOn: nextEndsOn,
          remindOffsetMin: changes.remindOffsetMin,
          updatedAt: nowUtc,
        );

        // Keep cancellations, drop single-occurrence edits (PlanB default).
        final editsToDrop = activeExceptions
            .where((e) => !e.isCancelled)
            .map((e) => e.id)
            .toList(growable: false);

        return SeriesMutationPlan(
          seriesToUpdate: <TaskSeriesModel>[updatedSeries],
          taskIdsToSoftDelete: editsToDrop,
        );
    }
  }

  /// Plans the rows to insert, update, and soft-delete when deleting a
  /// repeating task occurrence at [occurrenceDate] under [scope].
  ///
  /// - [SeriesEditScope.thisTask]: upserts an exception row with
  ///   `isCancelled = true`.
  /// - [SeriesEditScope.thisAndFollowing]: ends the series on the day before
  ///   [occurrenceDate] and soft-deletes active exceptions on/after
  ///   [occurrenceDate] (or soft-deletes the whole series when deleting from
  ///   `startsOn` onwards).
  /// - [SeriesEditScope.allTasks]: soft-deletes the series and all its active
  ///   exception rows.
  static SeriesMutationPlan planDelete({
    required TaskSeriesModel series,
    required DateTime occurrenceDate,
    required SeriesEditScope scope,
    required Clock clock,
    required IdGenerator idGenerator,
    Iterable<TaskModel> existingExceptions = const <TaskModel>[],
  }) {
    final occDate = dateOnly(occurrenceDate);
    final nowUtc = clock.nowUtc();
    final activeExceptions = _activeExceptionsForSeries(
      series.id,
      existingExceptions,
    );

    switch (scope) {
      case SeriesEditScope.thisTask:
        final existing = _findExceptionForDate(activeExceptions, occDate);
        if (existing != null) {
          return SeriesMutationPlan(
            tasksToUpdate: <TaskModel>[
              existing.copyWith(isCancelled: true, updatedAt: nowUtc),
            ],
          );
        }
        return SeriesMutationPlan(
          tasksToInsert: <TaskModel>[
            TaskModel(
              id: idGenerator.nextId(),
              userId: series.userId,
              title: series.title,
              labelId: series.labelId,
              kind: series.kind,
              date: occDate,
              startMinute: series.startMinute,
              durationMin: series.durationMin,
              remindOffsetMin: series.remindOffsetMin,
              seriesId: series.id,
              occurrenceDate: occDate,
              isCancelled: true,
              createdAt: nowUtc,
              updatedAt: nowUtc,
            ),
          ],
        );

      case SeriesEditScope.thisAndFollowing:
        final startsOn = dateOnly(series.startsOn);
        if (!occDate.isAfter(startsOn)) {
          return SeriesMutationPlan(
            seriesIdsToSoftDelete: <String>[series.id],
            taskIdsToSoftDelete: activeExceptions
                .map((e) => e.id)
                .toList(growable: false),
          );
        }
        final dayBefore = addDays(occDate, -1);
        final supersededExceptionIds = activeExceptions
            .where((e) => !dateOnly(e.occurrenceDate!).isBefore(occDate))
            .map((e) => e.id)
            .toList(growable: false);
        return SeriesMutationPlan(
          seriesToUpdate: <TaskSeriesModel>[
            series.copyWith(endsOn: dayBefore, updatedAt: nowUtc),
          ],
          taskIdsToSoftDelete: supersededExceptionIds,
        );

      case SeriesEditScope.allTasks:
        return SeriesMutationPlan(
          seriesIdsToSoftDelete: <String>[series.id],
          taskIdsToSoftDelete: activeExceptions
              .map((e) => e.id)
              .toList(growable: false),
        );
    }
  }

  static List<TaskModel> _activeExceptionsForSeries(
    String seriesId,
    Iterable<TaskModel> existingExceptions,
  ) {
    return existingExceptions
        .where(
          (e) =>
              !e.isDeleted &&
              e.seriesId == seriesId &&
              e.occurrenceDate != null,
        )
        .toList(growable: false);
  }

  static TaskModel? _findExceptionForDate(
    List<TaskModel> activeExceptions,
    DateTime occDate,
  ) {
    for (final exception in activeExceptions) {
      if (isSameCalendarDate(exception.occurrenceDate!, occDate)) {
        return exception;
      }
    }
    return null;
  }
}
