import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_repository.g.dart';

/// Local-first PowerSync repository for `public.tasks`.
class TaskRepository {
  TaskRepository({
    required PowerSyncDatabase? database,
    this.clock = const SystemClock(),
    this.idGenerator = const UuidV4Generator(),
  }) : _db = database;

  final PowerSyncDatabase? _db;
  final Clock clock;
  final IdGenerator idGenerator;

  PowerSyncDatabase get _requireDb {
    final db = _db;
    if (db == null || db.closed) {
      throw StateError('Local database is not open. Sign in first.');
    }
    return db;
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

  Future<void> softDeleteTask(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE tasks SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }
}

@riverpod
TaskRepository taskRepository(Ref ref) {
  return TaskRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}
