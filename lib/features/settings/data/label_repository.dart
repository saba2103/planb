import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'label_repository.g.dart';

/// Local-first PowerSync repository for `public.labels`.
class LabelRepository {
  LabelRepository({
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

  /// Streams labels ordered by `sort_order`, then `name`.
  Stream<List<LabelModel>> watchLabels({bool includeDeleted = false}) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<LabelModel>>.value(const <LabelModel>[]);
    }
    final whereClause = includeDeleted ? '' : 'WHERE deleted_at IS NULL ';
    return db
        .watch(
          'SELECT * FROM labels '
          '$whereClause'
          'ORDER BY sort_order ASC, lower(name) ASC, created_at ASC',
        )
        .map(
          (rows) => rows
              .map((r) => LabelModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Future<LabelModel?> getLabel(String id) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM labels WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[id],
    );
    if (row == null) return null;
    return LabelModel.fromJson(Map<String, Object?>.from(row));
  }

  Future<LabelModel> createLabel({
    required String userId,
    required String name,
    required String colourKey,
    int sortOrder = 0,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Label name cannot be empty.');
    }

    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      INSERT INTO labels (
        id, user_id, name, colour_key, sort_order,
        created_at, updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, NULL)
      ''',
      <Object?>[id, userId, trimmedName, colourKey, sortOrder, nowIso, nowIso],
    );

    return LabelModel(
      id: id,
      userId: userId,
      name: trimmedName,
      colourKey: colourKey,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<LabelModel> updateLabel(LabelModel label) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE labels
      SET name = ?, colour_key = ?, sort_order = ?, updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        label.name.trim(),
        label.colourKey,
        label.sortOrder,
        nowIso,
        label.id,
      ],
    );

    return label.copyWith(name: label.name.trim(), updatedAt: now);
  }

  /// Watches active task + repeating series usage counts per `label_id`.
  ///
  /// Counts active one-off `tasks` (`series_id IS NULL`, not cancelled) plus
  /// active `task_series` referencing each label.
  Stream<Map<String, int>> watchLabelUsageCounts() {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<Map<String, int>>.value(const <String, int>{});
    }
    return db
        .watch(
          'SELECT 1',
          triggerOnTables: const <String>['labels', 'tasks', 'task_series'],
        )
        .asyncMap((_) async {
          return await db.readTransaction((tx) async {
            final counts = <String, int>{};
            final taskRows = await tx.getAll(
              'SELECT label_id, COUNT(*) AS cnt FROM tasks '
              'WHERE deleted_at IS NULL AND series_id IS NULL '
              'AND is_cancelled = 0 AND label_id IS NOT NULL '
              'GROUP BY label_id',
            );
            for (final row in taskRows) {
              final id = row['label_id'] as String?;
              final count = (row['cnt'] as num?)?.toInt() ?? 0;
              if (id != null) {
                counts[id] = (counts[id] ?? 0) + count;
              }
            }
            final seriesRows = await tx.getAll(
              'SELECT label_id, COUNT(*) AS cnt FROM task_series '
              'WHERE deleted_at IS NULL AND label_id IS NOT NULL '
              'GROUP BY label_id',
            );
            for (final row in seriesRows) {
              final id = row['label_id'] as String?;
              final count = (row['cnt'] as num?)?.toInt() ?? 0;
              if (id != null) {
                counts[id] = (counts[id] ?? 0) + count;
              }
            }
            return counts;
          });
        });
  }

  /// Soft-deletes a label (`deleted_at = now`) and clears `label_id = NULL` on
  /// all active tasks and repeating series referencing it in a single local
  /// SQLite transaction. Tasks keep existing with no label (subtle grey).
  Future<void> deleteLabelAndClearReferences(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.writeTransaction((tx) async {
      await tx.execute(
        'UPDATE tasks SET label_id = NULL, updated_at = ? '
        'WHERE label_id = ? AND deleted_at IS NULL',
        <Object?>[nowIso, id],
      );
      await tx.execute(
        'UPDATE task_series SET label_id = NULL, updated_at = ? '
        'WHERE label_id = ? AND deleted_at IS NULL',
        <Object?>[nowIso, id],
      );
      await tx.execute(
        'UPDATE labels SET deleted_at = ?, updated_at = ? WHERE id = ?',
        <Object?>[nowIso, nowIso, id],
      );
    });
  }

  /// Soft-deletes a label (`deleted_at = now`). Never hard-deletes.
  Future<void> softDeleteLabel(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE labels SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }
}

@riverpod
LabelRepository labelRepository(Ref ref) {
  return LabelRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@riverpod
Stream<List<LabelModel>> labelsStream(Ref ref) {
  return ref.watch(labelRepositoryProvider).watchLabels();
}
