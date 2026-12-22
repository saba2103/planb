import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_repository.g.dart';

/// Local-first PowerSync repository for `public.tasks` and resolved
/// [DayTask] schedules.
class TaskRepository {
  TaskRepository({
    required PowerSyncDatabase? database,
    this.clock = const SystemClock(),
    this.idGenerator = const UuidV4Generator(),
    this.recurrenceEngine = const RruleRecurrenceEngine(),
  }) : _db = database;

  final PowerSyncDatabase? _db;
  final Clock clock;
  final IdGenerator idGenerator;
  final RecurrenceEngine recurrenceEngine;

  PowerSyncDatabase get _requireDb {
    final db = _db;
    if (db == null || db.closed) {
      throw StateError('Local database is not open. Sign in first.');
    }
    return db;
  }

  static const String _sleepFlagInUseSql =
      'SELECT (EXISTS (SELECT 1 FROM task_series WHERE is_sleep = 1) '
      'OR EXISTS (SELECT 1 FROM tasks WHERE is_sleep = 1)) AS in_use';

  static bool _readInUse(Map<String, Object?>? row) {
    final raw = row?['in_use'];
    return raw == 1 || raw == true;
  }

  /// Whether any of the user's rows has ever carried the sleep flag (Q37),
  /// soft-deleted rows included. When `true`, only flagged tasks are the
  /// sleep task; deleting it leaves no sleep task (see `sleepTasks`).
  Future<bool> sleepFlagInUse() async {
    final db = _db;
    if (db == null || db.closed) return false;
    return _readInUse(await db.getOptional(_sleepFlagInUseSql));
  }

  /// Reactive [sleepFlagInUse].
  Stream<bool> watchSleepFlagInUse() {
    final db = _db;
    if (db == null || db.closed) return Stream<bool>.value(false);
    return db
        .watch(_sleepFlagInUseSql)
        .map((rows) => _readInUse(rows.isEmpty ? null : rows.first));
  }

  Stream<List<TaskModel>> watchTasksForDate(DateTime date) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TaskModel>>.value(const <TaskModel>[]);
    }
    final dateStr = DateOnlyConverter.formatDateOnly(date);
    return db
        .watch(
          'SELECT * FROM tasks '
          'WHERE date = ? AND deleted_at IS NULL '
          'ORDER BY start_minute IS NULL ASC, start_minute ASC, created_at ASC',
          parameters: <Object?>[dateStr],
        )
        .map(
          (rows) => rows
              .map((r) => TaskModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Stream<List<TaskModel>> watchTasksInRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TaskModel>>.value(const <TaskModel>[]);
    }
    final startStr = DateOnlyConverter.formatDateOnly(startDate);
    final endStr = DateOnlyConverter.formatDateOnly(endDate);
    return db
        .watch(
          'SELECT * FROM tasks '
          'WHERE date >= ? AND date <= ? AND deleted_at IS NULL '
          'ORDER BY date ASC, start_minute IS NULL ASC, start_minute ASC',
          parameters: <Object?>[startStr, endStr],
        )
        .map(
          (rows) => rows
              .map((r) => TaskModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Stream<List<TaskModel>> watchAllTasks({bool includeDeleted = false}) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TaskModel>>.value(const <TaskModel>[]);
    }
    final whereClause = includeDeleted ? '' : 'WHERE deleted_at IS NULL ';
    return db
        .watch(
          'SELECT * FROM tasks '
          '$whereClause'
          'ORDER BY date ASC, start_minute IS NULL ASC, start_minute ASC',
        )
        .map(
          (rows) => rows
              .map((r) => TaskModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Future<TaskModel?> getTask(String id) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM tasks WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[id],
    );
    if (row == null) return null;
    return TaskModel.fromJson(Map<String, Object?>.from(row));
  }

  Future<TaskModel> createTask({
    required String userId,
    required String title,
    required TaskKind kind,
    required DateTime date,
    required int durationMin,
    String? labelId,
    int? startMinute,
    int? remindOffsetMin,
    String? seriesId,
    DateTime? occurrenceDate,
    bool isCancelled = false,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final dateStr = DateOnlyConverter.formatDateOnly(date);
    final occStr = occurrenceDate == null
        ? null
        : DateOnlyConverter.formatDateOnly(occurrenceDate);

    await db.execute(
      '''
      INSERT INTO tasks (
        id, user_id, title, label_id, kind, date, start_minute, duration_min,
        remind_offset_min, series_id, occurrence_date, is_cancelled,
        created_at, updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
      ''',
      <Object?>[
        id,
        userId,
        title.trim(),
        labelId,
        kind.name,
        dateStr,
        startMinute,
        durationMin,
        remindOffsetMin,
        seriesId,
        occStr,
        if (isCancelled) 1 else 0,
        nowIso,
        nowIso,
      ],
    );

    return TaskModel(
      id: id,
      userId: userId,
      title: title.trim(),
      labelId: labelId,
      kind: kind,
      date: DateOnlyConverter.parseDateOnly(dateStr),
      startMinute: startMinute,
      durationMin: durationMin,
      remindOffsetMin: remindOffsetMin,
      seriesId: seriesId,
      occurrenceDate: occStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(occStr),
      isCancelled: isCancelled,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE tasks
      SET title = ?, label_id = ?, kind = ?, date = ?, start_minute = ?,
          duration_min = ?, remind_offset_min = ?, series_id = ?,
          occurrence_date = ?, is_cancelled = ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        task.title.trim(),
        task.labelId,
        task.kind.name,
        DateOnlyConverter.formatDateOnly(task.date),
        task.startMinute,
        task.durationMin,
        task.remindOffsetMin,
        task.seriesId,
        if (task.occurrenceDate == null)
          null
        else
          DateOnlyConverter.formatDateOnly(task.occurrenceDate!),
        if (task.isCancelled) 1 else 0,
        nowIso,
        task.id,
      ],
    );

    return task.copyWith(title: task.title.trim(), updatedAt: now);
  }

  /// Watches all resolved [DayTask] occurrences for [date], expanding repeating
  /// series via [recurrenceEngine], applying single-occurrence edits and
  /// cancellations, and joining active labels.
  Stream<List<DayTask>> watchDay(DateTime date) => watchRange(date, date);

  /// Watches all resolved [DayTask] occurrences across the inclusive
  /// `[from, to]` date range, reactively re-evaluating whenever `tasks`,
  /// `task_series`, or `labels` changes.
  Stream<List<DayTask>> watchRange(DateTime from, DateTime to) {
    final db = _db;
    final startDate = dateOnly(from);
    final endDate = dateOnly(to);
    if (db == null || db.closed || endDate.isBefore(startDate)) {
      return Stream<List<DayTask>>.value(const <DayTask>[]);
    }
    return db
        .watch(
          'SELECT 1',
          triggerOnTables: const <String>['tasks', 'task_series', 'labels'],
        )
        .asyncMap((_) => getRange(startDate, endDate));
  }

  /// Resolves all [DayTask] occurrences for [date] in a single read
  /// transaction.
  Future<List<DayTask>> getDay(DateTime date) => getRange(date, date);

  /// Resolves all [DayTask] occurrences across the inclusive `[from, to]` date
  /// range in a single atomic read transaction.
  Future<List<DayTask>> getRange(DateTime from, DateTime to) async {
    final db = _db;
    final startDate = dateOnly(from);
    final endDate = dateOnly(to);
    if (db == null || db.closed || endDate.isBefore(startDate)) {
      return const <DayTask>[];
    }

    final startStr = DateOnlyConverter.formatDateOnly(startDate);
    final endStr = DateOnlyConverter.formatDateOnly(endDate);

    return await db.readTransaction((tx) async {
      final seriesRows = await tx.getAll(
        'SELECT * FROM task_series '
        'WHERE deleted_at IS NULL '
        'AND starts_on <= ? '
        'AND (ends_on IS NULL OR ends_on >= ?)',
        <Object?>[endStr, startStr],
      );
      final taskRows = await tx.getAll(
        'SELECT * FROM tasks '
        'WHERE deleted_at IS NULL '
        'AND ((date >= ? AND date <= ?) '
        'OR (occurrence_date >= ? AND occurrence_date <= ?))',
        <Object?>[startStr, endStr, startStr, endStr],
      );
      final labelRows = await tx.getAll(
        'SELECT * FROM labels WHERE deleted_at IS NULL',
      );

      final seriesList = seriesRows
          .map((r) => TaskSeriesModel.fromJson(Map<String, Object?>.from(r)))
          .toList(growable: false);
      final tasks = taskRows
          .map((r) => TaskModel.fromJson(Map<String, Object?>.from(r)))
          .toList(growable: false);
      final labelsById = <String, LabelModel>{
        for (final row in labelRows)
          row['id']! as String: LabelModel.fromJson(
            Map<String, Object?>.from(row),
          ),
      };

      return recurrenceEngine.resolveRange(
        from: startDate,
        to: endDate,
        seriesList: seriesList,
        tasks: tasks,
        labelsById: labelsById,
      );
    });
  }

  /// Atomically applies a pure-domain [SeriesMutationPlan] produced by
  /// [SeriesEditor] inside a single local SQLite write transaction.
  Future<void> applySeriesMutationPlan(SeriesMutationPlan plan) async {
    if (plan.isEmpty) return;
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();

    await db.writeTransaction((tx) async {
      await _applySeriesMutationPlanInTx(tx.execute, plan, nowIso);
    });
  }

  /// Fetches all active exception rows belonging to [seriesId].
  Future<List<TaskModel>> getExceptionsForSeries(String seriesId) async {
    final db = _db;
    if (db == null || db.closed) return const <TaskModel>[];
    final rows = await db.getAll(
      'SELECT * FROM tasks '
      'WHERE series_id = ? AND deleted_at IS NULL '
      'ORDER BY occurrence_date ASC',
      <Object?>[seriesId],
    );
    return rows
        .map((r) => TaskModel.fromJson(Map<String, Object?>.from(r)))
        .toList(growable: false);
  }

  /// Resolves an edit route target from a one-off `tasks.id`, a
  /// `task_series.id`, or a virtual occurrence ID `<seriesId>_YYYY-MM-DD`.
  Future<TaskEditTarget?> resolveEditTarget({
    required String id,
    DateTime? occurrenceDate,
  }) async {
    final db = _db;
    if (db == null || db.closed || id.isEmpty) return null;

    return await db.readTransaction((tx) async {
      final taskRow = await tx.getOptional(
        'SELECT * FROM tasks WHERE id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[id],
      );
      if (taskRow != null) {
        final task = TaskModel.fromJson(Map<String, Object?>.from(taskRow));
        if (task.isSeriesException) {
          final seriesRow = await tx.getOptional(
            'SELECT * FROM task_series '
            'WHERE id = ? AND deleted_at IS NULL LIMIT 1',
            <Object?>[task.seriesId],
          );
          if (seriesRow != null) {
            final series = TaskSeriesModel.fromJson(
              Map<String, Object?>.from(seriesRow),
            );
            return TaskEditTarget.repeating(
              series: series,
              occurrenceDate: task.occurrenceDate!,
              existingException: task,
            );
          }
        }
        return TaskEditTarget.oneOff(task);
      }

      var candidateSeriesId = id;
      DateTime? parsedVirtualDate;
      final splitIndex = id.lastIndexOf('_');
      if (splitIndex > 0 && splitIndex < id.length - 1) {
        final suffix = id.substring(splitIndex + 1);
        final parsed = _tryParseIsoDate(suffix);
        if (parsed != null) {
          candidateSeriesId = id.substring(0, splitIndex);
          parsedVirtualDate = parsed;
        }
      }

      final seriesRow = await tx.getOptional(
        'SELECT * FROM task_series WHERE id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[candidateSeriesId],
      );
      if (seriesRow == null) return null;
      final series = TaskSeriesModel.fromJson(
        Map<String, Object?>.from(seriesRow),
      );

      final resolvedOccDate = dateOnly(
        occurrenceDate ?? parsedVirtualDate ?? series.startsOn,
      );
      final excRow = await tx.getOptional(
        'SELECT * FROM tasks '
        'WHERE series_id = ? AND occurrence_date = ? AND deleted_at IS NULL '
        'LIMIT 1',
        <Object?>[series.id, DateOnlyConverter.formatDateOnly(resolvedOccDate)],
      );
      final existingException = excRow == null
          ? null
          : TaskModel.fromJson(Map<String, Object?>.from(excRow));

      return TaskEditTarget.repeating(
        series: series,
        occurrenceDate: resolvedOccDate,
        existingException: existingException,
      );
    });
  }

  /// Creates a one-off task and, when [fromDumpId] is provided, clears and
  /// links that dump task in the same local SQLite transaction.
  Future<TaskModel> createTaskAndClearDump({
    required String userId,
    required String title,
    required TaskKind kind,
    required DateTime date,
    required int durationMin,
    String? labelId,
    int? startMinute,
    int? remindOffsetMin,
    String? fromDumpId,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final dateStr = DateOnlyConverter.formatDateOnly(date);
    final trimmedTitle = title.trim();

    await db.writeTransaction((tx) async {
      await tx.execute(
        '''
        INSERT INTO tasks (
          id, user_id, title, label_id, kind, date, start_minute, duration_min,
          remind_offset_min, series_id, occurrence_date, is_cancelled,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, 0, ?, ?, NULL)
        ''',
        <Object?>[
          id,
          userId,
          trimmedTitle,
          labelId,
          kind.name,
          dateStr,
          startMinute,
          durationMin,
          remindOffsetMin,
          nowIso,
          nowIso,
        ],
      );

      if (fromDumpId != null && fromDumpId.isNotEmpty) {
        await tx.execute(
          '''
          UPDATE dump_tasks
          SET cleared_at = ?,
              cleared_task_id = ?,
              cleared_series_id = NULL,
              updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          <Object?>[nowIso, id, nowIso, fromDumpId],
        );
      }
    });

    return TaskModel(
      id: id,
      userId: userId,
      title: trimmedTitle,
      labelId: labelId,
      kind: kind,
      date: DateOnlyConverter.parseDateOnly(dateStr),
      startMinute: startMinute,
      durationMin: durationMin,
      remindOffsetMin: remindOffsetMin,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Creates a repeating `task_series` and, when [fromDumpId] is provided,
  /// clears and links that dump task in the same local SQLite transaction.
  Future<TaskSeriesModel> createSeriesAndClearDump({
    required String userId,
    required String title,
    required TaskKind kind,
    required int durationMin,
    required String rrule,
    required DateTime startsOn,
    String? labelId,
    int? startMinute,
    DateTime? endsOn,
    int? remindOffsetMin,
    String? fromDumpId,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final startsOnStr = DateOnlyConverter.formatDateOnly(startsOn);
    final endsOnStr = endsOn == null
        ? null
        : DateOnlyConverter.formatDateOnly(endsOn);
    final trimmedTitle = title.trim();
    final trimmedRrule = rrule.trim();

    await db.writeTransaction((tx) async {
      await tx.execute(
        '''
        INSERT INTO task_series (
          id, user_id, title, label_id, kind, start_minute, duration_min,
          rrule, starts_on, ends_on, remind_offset_min,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          id,
          userId,
          trimmedTitle,
          labelId,
          kind.name,
          startMinute,
          durationMin,
          trimmedRrule,
          startsOnStr,
          endsOnStr,
          remindOffsetMin,
          nowIso,
          nowIso,
        ],
      );

      if (fromDumpId != null && fromDumpId.isNotEmpty) {
        await tx.execute(
          '''
          UPDATE dump_tasks
          SET cleared_at = ?,
              cleared_task_id = NULL,
              cleared_series_id = ?,
              updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          <Object?>[nowIso, id, nowIso, fromDumpId],
        );
      }
    });

    return TaskSeriesModel(
      id: id,
      userId: userId,
      title: trimmedTitle,
      labelId: labelId,
      kind: kind,
      startMinute: startMinute,
      durationMin: durationMin,
      rrule: trimmedRrule,
      startsOn: DateOnlyConverter.parseDateOnly(startsOnStr),
      endsOn: endsOnStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(endsOnStr),
      remindOffsetMin: remindOffsetMin,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Atomically converts an existing one-off task into a repeating series
  /// (soft-deletes the old `tasks` row and inserts a `task_series` row).
  Future<TaskSeriesModel> convertOneOffTaskToSeries({
    required String existingTaskId,
    required String userId,
    required String title,
    required TaskKind kind,
    required int durationMin,
    required String rrule,
    required DateTime startsOn,
    String? labelId,
    int? startMinute,
    DateTime? endsOn,
    int? remindOffsetMin,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final startsOnStr = DateOnlyConverter.formatDateOnly(startsOn);
    final endsOnStr = endsOn == null
        ? null
        : DateOnlyConverter.formatDateOnly(endsOn);
    final trimmedTitle = title.trim();
    final trimmedRrule = rrule.trim();

    await db.writeTransaction((tx) async {
      await tx.execute(
        'UPDATE tasks SET deleted_at = ?, updated_at = ? WHERE id = ?',
        <Object?>[nowIso, nowIso, existingTaskId],
      );
      await tx.execute(
        '''
        INSERT INTO task_series (
          id, user_id, title, label_id, kind, start_minute, duration_min,
          rrule, starts_on, ends_on, remind_offset_min,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          id,
          userId,
          trimmedTitle,
          labelId,
          kind.name,
          startMinute,
          durationMin,
          trimmedRrule,
          startsOnStr,
          endsOnStr,
          remindOffsetMin,
          nowIso,
          nowIso,
        ],
      );
    });

    return TaskSeriesModel(
      id: id,
      userId: userId,
      title: trimmedTitle,
      labelId: labelId,
      kind: kind,
      startMinute: startMinute,
      durationMin: durationMin,
      rrule: trimmedRrule,
      startsOn: DateOnlyConverter.parseDateOnly(startsOnStr),
      endsOn: endsOnStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(endsOnStr),
      remindOffsetMin: remindOffsetMin,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Atomically turns a repeating series (under [scope]) into a single one-off
  /// task by ending/soft-deleting the series and inserting the replacement row.
  Future<TaskModel> convertSeriesToOneOffTask({
    required TaskSeriesModel series,
    required DateTime occurrenceDate,
    required SeriesEditScope scope,
    required List<TaskModel> existingExceptions,
    required String title,
    required TaskKind kind,
    required DateTime date,
    required int durationMin,
    String? labelId,
    int? startMinute,
    int? remindOffsetMin,
  }) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final deletePlan = SeriesEditor.planDelete(
      series: series,
      occurrenceDate: occurrenceDate,
      scope: scope,
      clock: clock,
      idGenerator: idGenerator,
      existingExceptions: existingExceptions,
    );
    final newTaskId = idGenerator.nextId();
    final dateStr = DateOnlyConverter.formatDateOnly(date);
    final trimmedTitle = title.trim();

    await db.writeTransaction((tx) async {
      await _applySeriesMutationPlanInTx(tx.execute, deletePlan, nowIso);
      // Turning the sleep repeat into a one-off keeps the sleep flag (Q37).
      await tx.execute(
        '''
        INSERT INTO tasks (
          id, user_id, title, label_id, kind, date, start_minute, duration_min,
          remind_offset_min, series_id, occurrence_date, is_cancelled, is_sleep,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, 0, ?, ?, ?, NULL)
        ''',
        <Object?>[
          newTaskId,
          series.userId,
          trimmedTitle,
          labelId,
          kind.name,
          dateStr,
          startMinute,
          durationMin,
          remindOffsetMin,
          if (series.isSleep) 1 else null,
          nowIso,
          nowIso,
        ],
      );
    });

    return TaskModel(
      id: newTaskId,
      userId: series.userId,
      title: trimmedTitle,
      labelId: labelId,
      kind: kind,
      date: DateOnlyConverter.parseDateOnly(dateStr),
      startMinute: startMinute,
      durationMin: durationMin,
      remindOffsetMin: remindOffsetMin,
      isSleep: series.isSleep,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _applySeriesMutationPlanInTx(
    Future<dynamic> Function(String sql, [List<Object?> parameters]) execute,
    SeriesMutationPlan plan,
    String nowIso,
  ) async {
    for (final series in plan.seriesToUpdate) {
      await execute(
        '''
        UPDATE task_series
        SET title = ?, label_id = ?, kind = ?, start_minute = ?,
            duration_min = ?, rrule = ?, starts_on = ?, ends_on = ?,
            remind_offset_min = ?, updated_at = ?
        WHERE id = ? AND deleted_at IS NULL
        ''',
        <Object?>[
          series.title.trim(),
          series.labelId,
          series.kind.name,
          series.startMinute,
          series.durationMin,
          series.rrule.trim(),
          DateOnlyConverter.formatDateOnly(series.startsOn),
          if (series.endsOn == null)
            null
          else
            DateOnlyConverter.formatDateOnly(series.endsOn!),
          series.remindOffsetMin,
          series.updatedAt.toUtc().toIso8601String(),
          series.id,
        ],
      );
    }

    for (final series in plan.seriesToInsert) {
      await execute(
        '''
        INSERT INTO task_series (
          id, user_id, title, label_id, kind, start_minute, duration_min,
          rrule, starts_on, ends_on, remind_offset_min, is_sleep,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          series.id,
          series.userId,
          series.title.trim(),
          series.labelId,
          series.kind.name,
          series.startMinute,
          series.durationMin,
          series.rrule.trim(),
          DateOnlyConverter.formatDateOnly(series.startsOn),
          if (series.endsOn == null)
            null
          else
            DateOnlyConverter.formatDateOnly(series.endsOn!),
          series.remindOffsetMin,
          if (series.isSleep) 1 else null,
          series.createdAt.toUtc().toIso8601String(),
          series.updatedAt.toUtc().toIso8601String(),
        ],
      );
    }

    for (final seriesId in plan.seriesIdsToSoftDelete) {
      await execute(
        'UPDATE task_series SET deleted_at = ?, updated_at = ? WHERE id = ?',
        <Object?>[nowIso, nowIso, seriesId],
      );
    }

    for (final task in plan.tasksToUpdate) {
      await execute(
        '''
        UPDATE tasks
        SET title = ?, label_id = ?, kind = ?, date = ?, start_minute = ?,
            duration_min = ?, remind_offset_min = ?, series_id = ?,
            occurrence_date = ?, is_cancelled = ?, updated_at = ?
        WHERE id = ? AND deleted_at IS NULL
        ''',
        <Object?>[
          task.title.trim(),
          task.labelId,
          task.kind.name,
          DateOnlyConverter.formatDateOnly(task.date),
          task.startMinute,
          task.durationMin,
          task.remindOffsetMin,
          task.seriesId,
          if (task.occurrenceDate == null)
            null
          else
            DateOnlyConverter.formatDateOnly(task.occurrenceDate!),
          if (task.isCancelled) 1 else 0,
          task.updatedAt.toUtc().toIso8601String(),
          task.id,
        ],
      );
    }

    for (final task in plan.tasksToInsert) {
      await execute(
        '''
        INSERT INTO tasks (
          id, user_id, title, label_id, kind, date, start_minute,
          duration_min, remind_offset_min, series_id, occurrence_date,
          is_cancelled, is_sleep, created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          task.id,
          task.userId,
          task.title.trim(),
          task.labelId,
          task.kind.name,
          DateOnlyConverter.formatDateOnly(task.date),
          task.startMinute,
          task.durationMin,
          task.remindOffsetMin,
          task.seriesId,
          if (task.occurrenceDate == null)
            null
          else
            DateOnlyConverter.formatDateOnly(task.occurrenceDate!),
          if (task.isCancelled) 1 else 0,
          if (task.isSleep) 1 else null,
          task.createdAt.toUtc().toIso8601String(),
          task.updatedAt.toUtc().toIso8601String(),
        ],
      );
    }

    for (final taskId in plan.taskIdsToSoftDelete) {
      await execute(
        'UPDATE tasks SET deleted_at = ?, updated_at = ? WHERE id = ?',
        <Object?>[nowIso, nowIso, taskId],
      );
    }
  }

  static DateTime? _tryParseIsoDate(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime.utc(y, m, d);
  }

  Future<void> softDeleteTask(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE tasks SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }

  /// Restores a previously soft-deleted task by clearing `deleted_at`.
  Future<void> restoreTask(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE tasks SET deleted_at = NULL, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, id],
    );
  }
}

@riverpod
TaskRepository taskRepository(Ref ref) {
  return TaskRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    recurrenceEngine: ref.watch(recurrenceEngineProvider),
  );
}
