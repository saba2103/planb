import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'task_series_repository.g.dart';

/// Local-first PowerSync repository for `public.task_series`.
class TaskSeriesRepository {
  TaskSeriesRepository({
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

  Stream<List<TaskSeriesModel>> watchTaskSeries({bool includeDeleted = false}) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TaskSeriesModel>>.value(const <TaskSeriesModel>[]);
    }
    final whereClause = includeDeleted ? '' : 'WHERE deleted_at IS NULL ';
    return db
        .watch(
          'SELECT * FROM task_series '
          '$whereClause'
          'ORDER BY starts_on ASC, created_at ASC',
        )
        .map(
          (rows) => rows
              .map(
                (r) => TaskSeriesModel.fromJson(Map<String, Object?>.from(r)),
              )
              .toList(growable: false),
        );
  }

  Future<TaskSeriesModel?> getTaskSeries(String id) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM task_series WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[id],
    );
    if (row == null) return null;
    return TaskSeriesModel.fromJson(Map<String, Object?>.from(row));
  }

  /// Watches a single active `task_series` row by [id], emitting `null` if
  /// missing or soft-deleted.
  Stream<TaskSeriesModel?> watchTaskSeriesById(String id) {
    final db = _db;
    if (db == null || db.closed || id.isEmpty) {
      return Stream<TaskSeriesModel?>.value(null);
    }
    return db
        .watch(
          'SELECT * FROM task_series '
          'WHERE id = ? AND deleted_at IS NULL LIMIT 1',
          parameters: <Object?>[id],
        )
        .map(
          (rows) => rows.isEmpty
              ? null
              : TaskSeriesModel.fromJson(Map<String, Object?>.from(rows.first)),
        );
  }

  Future<TaskSeriesModel> createTaskSeries({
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

    await db.execute(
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
        title.trim(),
        labelId,
        kind.name,
        startMinute,
        durationMin,
        rrule.trim(),
        startsOnStr,
        endsOnStr,
        remindOffsetMin,
        nowIso,
        nowIso,
      ],
    );

    return TaskSeriesModel(
      id: id,
      userId: userId,
      title: title.trim(),
      labelId: labelId,
      kind: kind,
      startMinute: startMinute,
      durationMin: durationMin,
      rrule: rrule.trim(),
      startsOn: DateOnlyConverter.parseDateOnly(startsOnStr),
      endsOn: endsOnStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(endsOnStr),
      remindOffsetMin: remindOffsetMin,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<TaskSeriesModel> updateTaskSeries(TaskSeriesModel series) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE task_series
      SET title = ?, label_id = ?, kind = ?, start_minute = ?, duration_min = ?,
          rrule = ?, starts_on = ?, ends_on = ?, remind_offset_min = ?,
          updated_at = ?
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
        nowIso,
        series.id,
      ],
    );

    return series.copyWith(
      title: series.title.trim(),
      rrule: series.rrule.trim(),
      updatedAt: now,
    );
  }

  Future<void> softDeleteTaskSeries(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE task_series SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }
}

@riverpod
TaskSeriesRepository taskSeriesRepository(Ref ref) {
  return TaskSeriesRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}
