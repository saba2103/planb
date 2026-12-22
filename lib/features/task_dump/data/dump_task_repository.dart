import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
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

  /// Watches active and cleared dump tasks together with the linked calendar
  /// tasks and repeating series that cleared items became.
  Stream<DumpListSnapshot> watchDumpListSnapshot() {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<DumpListSnapshot>.value(DumpListSnapshot.empty);
    }
    return db
        .watch(
          'SELECT 1',
          triggerOnTables: const <String>['dump_tasks', 'tasks', 'task_series'],
        )
        .asyncMap((_) => getDumpListSnapshot());
  }

  /// Reads active and cleared dump tasks plus linked schedule rows in a single
  /// atomic read transaction.
  Future<DumpListSnapshot> getDumpListSnapshot() async {
    final db = _db;
    if (db == null || db.closed) return DumpListSnapshot.empty;

    return await db.readTransaction((tx) async {
      final dumpRows = await tx.getAll(
        'SELECT * FROM dump_tasks '
        'WHERE deleted_at IS NULL '
        'ORDER BY sort_order ASC, created_at DESC',
      );
      final dumpTasks = dumpRows
          .map((r) => DumpTaskModel.fromJson(Map<String, Object?>.from(r)))
          .toList(growable: false);

      final taskIds = <String>{};
      final seriesIds = <String>{};
      for (final item in dumpTasks) {
        if (!item.isCleared) continue;
        if (item.clearedTaskId != null && item.clearedTaskId!.isNotEmpty) {
          taskIds.add(item.clearedTaskId!);
        }
        if (item.clearedSeriesId != null && item.clearedSeriesId!.isNotEmpty) {
          seriesIds.add(item.clearedSeriesId!);
        }
      }

      final tasksById = <String, TaskModel>{};
      if (taskIds.isNotEmpty) {
        final placeholders = List<String>.filled(taskIds.length, '?').join(',');
        final taskRows = await tx.getAll(
          'SELECT * FROM tasks '
          'WHERE deleted_at IS NULL AND id IN ($placeholders)',
          taskIds.toList(growable: false),
        );
        for (final row in taskRows) {
          final task = TaskModel.fromJson(Map<String, Object?>.from(row));
          tasksById[task.id] = task;
        }
      }

      final seriesById = <String, TaskSeriesModel>{};
      if (seriesIds.isNotEmpty) {
        final placeholders = List<String>.filled(
          seriesIds.length,
          '?',
        ).join(',');
        final seriesRows = await tx.getAll(
          'SELECT * FROM task_series '
          'WHERE deleted_at IS NULL AND id IN ($placeholders)',
          seriesIds.toList(growable: false),
        );
        for (final row in seriesRows) {
          final series = TaskSeriesModel.fromJson(
            Map<String, Object?>.from(row),
          );
          seriesById[series.id] = series;
        }
      }

      return DumpListSnapshot.fromModels(
        dumpTasks: dumpTasks,
        tasksById: tasksById,
        seriesById: seriesById,
      );
    });
  }

  /// Counts non-deleted dump tasks that have been cleared (converted to a
  /// calendar task or repeating series).
  Future<int> countClearedDumpTasks() async {
    final db = _db;
    if (db == null || db.closed) return 0;
    final row = await db.getOptional(
      'SELECT COUNT(*) AS count FROM dump_tasks '
      'WHERE deleted_at IS NULL AND cleared_at IS NOT NULL',
    );
    final raw = row?['count'];
    return raw is int ? raw : int.tryParse('$raw') ?? 0;
  }

  /// Watches the count of cleared dump tasks.
  Stream<int> watchClearedDumpTaskCount() {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<int>.value(0);
    }
    return db
        .watch(
          'SELECT COUNT(*) AS count FROM dump_tasks '
          'WHERE deleted_at IS NULL AND cleared_at IS NOT NULL',
        )
        .map((rows) {
          if (rows.isEmpty) return 0;
          final raw = rows.first['count'];
          return raw is int ? raw : int.tryParse('$raw') ?? 0;
        });
  }

  /// Watches UTC `cleared_at` timestamps of all non-deleted cleared dump tasks.
  ///
  /// Charts uses these timestamps to compute `"dump tasks cleared"` counts per
  /// week or month in the user's local timezone without ever counting dump
  /// tasks as scheduled time.
  Stream<List<DateTime>> watchClearedDumpTimestamps() {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<DateTime>>.value(const <DateTime>[]);
    }
    return db
        .watch(
          'SELECT cleared_at FROM dump_tasks '
          'WHERE deleted_at IS NULL AND cleared_at IS NOT NULL '
          'ORDER BY cleared_at ASC',
        )
        .map((rows) {
          final timestamps = <DateTime>[];
          for (final row in rows) {
            final raw = row['cleared_at'];
            if (raw is String && raw.isNotEmpty) {
              final parsed = DateTime.tryParse(raw)?.toUtc();
              if (parsed != null) {
                timestamps.add(parsed);
              }
            }
          }
          return List<DateTime>.unmodifiable(timestamps);
        });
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
    DumpWhenSlot? whenSlot,
    DateTime? dueDate,
    int? durationMin,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final trimmed = title.trim();
    final dueDateStr = dueDate == null
        ? null
        : DateOnlyConverter.formatDateOnly(dueDate);

    await db.execute(
      '''
      INSERT INTO dump_tasks (
        id, user_id, title, source, sort_order, when_slot, due_date,
        duration_min, cleared_at, cleared_task_id, cleared_series_id,
        created_at, updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, NULL, ?, ?, NULL)
      ''',
      <Object?>[
        id,
        userId,
        trimmed,
        source.name,
        sortOrder,
        whenSlot?.key,
        dueDateStr,
        _validDuration(durationMin),
        nowIso,
        nowIso,
      ],
    );

    return DumpTaskModel(
      id: id,
      userId: userId,
      title: trimmed,
      source: source,
      sortOrder: sortOrder,
      whenSlot: whenSlot,
      dueDate: dueDateStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(dueDateStr),
      durationMin: _validDuration(durationMin),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Creates a new dump task placed at the top of the active list (`sort_order`
  /// strictly smaller than the current minimum active `sort_order`).
  Future<DumpTaskModel> createDumpTaskAtTop({
    required String userId,
    required String title,
    DumpTaskSource source = DumpTaskSource.typed,
    DumpWhenSlot? whenSlot,
    DateTime? dueDate,
    int? durationMin,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final trimmed = title.trim();
    final dueDateStr = dueDate == null
        ? null
        : DateOnlyConverter.formatDateOnly(dueDate);

    late final int sortOrder;
    await db.writeTransaction((tx) async {
      final row = await tx.getOptional(
        'SELECT MIN(sort_order) AS min_order FROM dump_tasks '
        'WHERE deleted_at IS NULL AND cleared_at IS NULL',
      );
      final rawMin = row?['min_order'];
      final currentMin = rawMin is int
          ? rawMin
          : (rawMin == null ? null : int.tryParse('$rawMin'));
      sortOrder = currentMin == null ? 0 : currentMin - 1;

      await tx.execute(
        '''
        INSERT INTO dump_tasks (
          id, user_id, title, source, sort_order, when_slot, due_date,
          duration_min, cleared_at, cleared_task_id, cleared_series_id,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, NULL, ?, ?, NULL)
        ''',
        <Object?>[
          id,
          userId,
          trimmed,
          source.name,
          sortOrder,
          whenSlot?.key,
          dueDateStr,
          _validDuration(durationMin),
          nowIso,
          nowIso,
        ],
      );
    });

    return DumpTaskModel(
      id: id,
      userId: userId,
      title: trimmed,
      source: source,
      sortOrder: sortOrder,
      whenSlot: whenSlot,
      dueDate: dueDateStr == null
          ? null
          : DateOnlyConverter.parseDateOnly(dueDateStr),
      durationMin: _validDuration(durationMin),
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<DumpTaskModel> updateDumpTask(DumpTaskModel dumpTask) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final dueDateStr = dumpTask.dueDate == null
        ? null
        : DateOnlyConverter.formatDateOnly(dumpTask.dueDate!);

    await db.execute(
      '''
      UPDATE dump_tasks
      SET title = ?, source = ?, sort_order = ?, when_slot = ?, due_date = ?,
          duration_min = ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        dumpTask.title.trim(),
        dumpTask.source.name,
        dumpTask.sortOrder,
        dumpTask.whenSlot?.key,
        dueDateStr,
        _validDuration(dumpTask.durationMin),
        nowIso,
        dumpTask.id,
      ],
    );

    return dumpTask.copyWith(title: dumpTask.title.trim(), updatedAt: now);
  }

  /// Updates (or clears) the optional `when_slot` and/or `due_date` on a dump
  /// task.
  Future<void> updateDumpTaskScheduleHints(
    String id, {
    bool updateWhenSlot = false,
    DumpWhenSlot? whenSlot,
    bool updateDueDate = false,
    DateTime? dueDate,
  }) async {
    if (!updateWhenSlot && !updateDueDate) return;
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    final sets = <String>[];
    final params = <Object?>[];
    if (updateWhenSlot) {
      sets.add('when_slot = ?');
      params.add(whenSlot?.key);
    }
    if (updateDueDate) {
      sets.add('due_date = ?');
      params.add(
        dueDate == null ? null : DateOnlyConverter.formatDateOnly(dueDate),
      );
    }
    sets.add('updated_at = ?');
    params
      ..add(nowIso)
      ..add(id);
    await db.execute(
      'UPDATE dump_tasks SET ${sets.join(', ')} '
      'WHERE id = ? AND deleted_at IS NULL',
      params,
    );
  }

  /// Sets, changes or clears (`null`) the optional duration of a dump task
  /// (Q38).
  Future<void> updateDumpTaskDuration(String id, int? durationMin) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE dump_tasks SET duration_min = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[_validDuration(durationMin), nowIso, id],
    );
  }

  /// `null` unless [minutes] is positive (the column's check constraint).
  static int? _validDuration(int? minutes) =>
      minutes != null && minutes > 0 ? minutes : null;

  /// Updates only the title of an active dump task.
  Future<void> updateDumpTaskTitle(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE dump_tasks SET title = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[trimmed, nowIso, id],
    );
  }

  /// Persists the user's drag-reordered active list order into `sort_order`.
  Future<void> reorderActiveDumpTasks(List<String> orderedIds) async {
    if (orderedIds.isEmpty) return;
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.writeTransaction((tx) async {
      for (var i = 0; i < orderedIds.length; i++) {
        await tx.execute(
          'UPDATE dump_tasks SET sort_order = ?, updated_at = ? '
          'WHERE id = ? AND deleted_at IS NULL AND cleared_at IS NULL',
          <Object?>[i, nowIso, orderedIds[i]],
        );
      }
    });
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

  /// Restores a soft-deleted dump task (used for Delete / Voice Save Undo).
  Future<void> restoreDumpTask(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE dump_tasks SET deleted_at = NULL, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, id],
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
