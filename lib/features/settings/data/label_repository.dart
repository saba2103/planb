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
