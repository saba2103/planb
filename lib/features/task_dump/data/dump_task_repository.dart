import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dump_task_repository.g.dart';

/// Local-first PowerSync repository for `public.dump_tasks`.
///
/// Converting a dump task to a calendar task or repeating series marks it
/// cleared (`cleared_at` + linked ID) and never deletes it.
class DumpTaskRepository {
  DumpTaskRepository({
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

  Stream<List<DumpTaskModel>> watchDumpTasks({
    bool includeCleared = false,
    bool includeDeleted = false,
  }) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<DumpTaskModel>>.value(const <DumpTaskModel>[]);
    }
    final predicates = <String>[
      if (!includeDeleted) 'deleted_at IS NULL',
      if (!includeCleared) 'cleared_at IS NULL',
    ];
    final whereClause = predicates.isEmpty
        ? ''
        : 'WHERE ${predicates.join(' AND ')} ';
    return db
        .watch(
          'SELECT * FROM dump_tasks '
          '$whereClause'
          'ORDER BY sort_order ASC, created_at DESC',
        )
        .map(
          (rows) => rows
              .map((r) => DumpTaskModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Future<DumpTaskModel?> getDumpTask(String id) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM dump_tasks WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[id],
    );
    if (row == null) return null;
    return DumpTaskModel.fromJson(Map<String, Object?>.from(row));
  }

  Future<DumpTaskModel> createDumpTask({
    required String userId,
    required String title,
    DumpTaskSource source = DumpTaskSource.typed,
    int sortOrder = 0,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      INSERT INTO dump_tasks (
        id, user_id, title, source, sort_order,
        cleared_at, cleared_task_id, cleared_series_id,
        created_at, updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, NULL, NULL, NULL, ?, ?, NULL)
      ''',
      <Object?>[
        id,
        userId,
        title.trim(),
        source.name,
        sortOrder,
        nowIso,
        nowIso,
      ],
    );

    return DumpTaskModel(
      id: id,
      userId: userId,
      title: title.trim(),
      source: source,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<DumpTaskModel> updateDumpTask(DumpTaskModel dumpTask) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE dump_tasks
      SET title = ?, source = ?, sort_order = ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        dumpTask.title.trim(),
        dumpTask.source.name,
        dumpTask.sortOrder,
        nowIso,
        dumpTask.id,
      ],
    );

    return dumpTask.copyWith(title: dumpTask.title.trim(), updatedAt: now);
  }

  /// Marks a dump task as cleared when scheduled as a task or series (never
  /// deletes on convert).
  Future<void> markCleared({
    required String id,
    String? clearedTaskId,
    String? clearedSeriesId,
  }) async {
    if (clearedTaskId != null && clearedSeriesId != null) {
      throw ArgumentError(
        'A cleared dump task can link to either clearedTaskId or '
        'clearedSeriesId, not both.',
      );
    }
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      '''
      UPDATE dump_tasks
      SET cleared_at = ?,
          cleared_task_id = ?,
          cleared_series_id = ?,
          updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[nowIso, clearedTaskId, clearedSeriesId, nowIso, id],
    );
  }

  Future<void> softDeleteDumpTask(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE dump_tasks SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }
}

@riverpod
DumpTaskRepository dumpTaskRepository(Ref ref) {
  return DumpTaskRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}
