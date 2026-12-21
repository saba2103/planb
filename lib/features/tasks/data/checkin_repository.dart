import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'checkin_repository.g.dart';

/// Local-first PowerSync repository for `public.task_checkins`.
///
/// Records, changes, or clears optional post-task check-ins for both one-off
/// tasks and repeating series occurrences. Writes go directly to local SQLite
/// so they work offline and sync automatically via PowerSync.
///
/// Tasks are still never marked done: clearing a check-in soft-deletes the row
/// (`deleted_at = now`), returning the occurrence to "no check-in" (which still
/// counts as completed once its end time passes).
class CheckinRepository {
  CheckinRepository({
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

  /// Watches all check-ins (active only by default).
  Stream<List<TaskCheckinModel>> watchCheckins({bool includeDeleted = false}) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TaskCheckinModel>>.value(const <TaskCheckinModel>[]);
    }
    final whereClause = includeDeleted ? '' : 'WHERE deleted_at IS NULL ';
    return db
        .watch(
          'SELECT * FROM task_checkins '
          '$whereClause'
          'ORDER BY occurrence_date DESC, updated_at DESC',
        )
        .map(
          (rows) => rows
              .map(
                (r) => TaskCheckinModel.fromJson(Map<String, Object?>.from(r)),
              )
              .toList(growable: false),
        );
  }

  /// Watches active check-ins whose `occurrence_date` falls within the
  /// inclusive `[from, to]` date range.
  Stream<List<TaskCheckinModel>> watchCheckinsInRange(
    DateTime from,
    DateTime to,
  ) {
    final db = _db;
    final startDate = dateOnly(from);
    final endDate = dateOnly(to);
    if (db == null || db.closed || endDate.isBefore(startDate)) {
      return Stream<List<TaskCheckinModel>>.value(const <TaskCheckinModel>[]);
    }
    final startStr = DateOnlyConverter.formatDateOnly(startDate);
    final endStr = DateOnlyConverter.formatDateOnly(endDate);
    return db
        .watch(
          'SELECT * FROM task_checkins '
          'WHERE deleted_at IS NULL '
          'AND occurrence_date >= ? AND occurrence_date <= ? '
          'ORDER BY occurrence_date DESC, updated_at DESC',
          parameters: <Object?>[startStr, endStr],
        )
        .map(
          (rows) => rows
              .map(
                (r) => TaskCheckinModel.fromJson(Map<String, Object?>.from(r)),
              )
              .toList(growable: false),
        );
  }

  /// Watches the active check-in for a resolved [DayTask] occurrence (either a
  /// one-off task or a repeating series occurrence).
  Stream<TaskCheckinModel?> watchCheckinForTask(DayTask task) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<TaskCheckinModel?>.value(null);
    }
    if (task.seriesId != null) {
      final occStr = DateOnlyConverter.formatDateOnly(
        task.occurrenceDate ?? task.date,
      );
      return db
          .watch(
            'SELECT * FROM task_checkins '
            'WHERE series_id = ? AND occurrence_date = ? '
            'AND deleted_at IS NULL '
            'LIMIT 1',
            parameters: <Object?>[task.seriesId, occStr],
          )
          .map(
            (rows) => rows.isEmpty
                ? null
                : TaskCheckinModel.fromJson(
                    Map<String, Object?>.from(rows.first),
                  ),
          );
    }
    return db
        .watch(
          'SELECT * FROM task_checkins '
          'WHERE task_id = ? AND deleted_at IS NULL '
          'LIMIT 1',
          parameters: <Object?>[task.id],
        )
        .map(
          (rows) => rows.isEmpty
              ? null
              : TaskCheckinModel.fromJson(
                  Map<String, Object?>.from(rows.first),
                ),
        );
  }

  /// Reads all active check-ins once from local SQLite.
  Future<List<TaskCheckinModel>> getAllActiveCheckins() async {
    final db = _db;
    if (db == null || db.closed) return const <TaskCheckinModel>[];
    final rows = await db.getAll(
      'SELECT * FROM task_checkins '
      'WHERE deleted_at IS NULL '
      'ORDER BY occurrence_date DESC, updated_at DESC',
    );
    return rows
        .map((r) => TaskCheckinModel.fromJson(Map<String, Object?>.from(r)))
        .toList(growable: false);
  }

  /// Reads active check-ins within the inclusive `[from, to]` date range once.
  Future<List<TaskCheckinModel>> getCheckinsInRange(
    DateTime from,
    DateTime to,
  ) async {
    final db = _db;
    final startDate = dateOnly(from);
    final endDate = dateOnly(to);
    if (db == null || db.closed || endDate.isBefore(startDate)) {
      return const <TaskCheckinModel>[];
    }
    final startStr = DateOnlyConverter.formatDateOnly(startDate);
    final endStr = DateOnlyConverter.formatDateOnly(endDate);
    final rows = await db.getAll(
      'SELECT * FROM task_checkins '
      'WHERE deleted_at IS NULL '
      'AND occurrence_date >= ? AND occurrence_date <= ? '
      'ORDER BY occurrence_date DESC, updated_at DESC',
      <Object?>[startStr, endStr],
    );
    return rows
        .map((r) => TaskCheckinModel.fromJson(Map<String, Object?>.from(r)))
        .toList(growable: false);
  }

  /// Reads the active check-in for a resolved [DayTask] occurrence once.
  Future<TaskCheckinModel?> getCheckinForTask(DayTask task) {
    if (task.seriesId != null) {
      return getCheckinForSeriesOccurrence(
        task.seriesId!,
        task.occurrenceDate ?? task.date,
      );
    }
    return getCheckinForSingleTask(task.id);
  }

  /// Reads the active check-in for a one-off task [taskId] once.
  Future<TaskCheckinModel?> getCheckinForSingleTask(String taskId) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM task_checkins '
      'WHERE task_id = ? AND deleted_at IS NULL '
      'LIMIT 1',
      <Object?>[taskId],
    );
    if (row == null) return null;
    return TaskCheckinModel.fromJson(Map<String, Object?>.from(row));
  }

  /// Reads the active check-in for a repeating series occurrence once.
  Future<TaskCheckinModel?> getCheckinForSeriesOccurrence(
    String seriesId,
    DateTime occurrenceDate,
  ) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final occStr = DateOnlyConverter.formatDateOnly(occurrenceDate);
    final row = await db.getOptional(
      'SELECT * FROM task_checkins '
      'WHERE series_id = ? AND occurrence_date = ? AND deleted_at IS NULL '
      'LIMIT 1',
      <Object?>[seriesId, occStr],
    );
    if (row == null) return null;
    return TaskCheckinModel.fromJson(Map<String, Object?>.from(row));
  }

  /// Records or changes the live check-in for a resolved [DayTask] occurrence.
  ///
  /// Repeating tasks (both virtual occurrences and single-occurrence exception
  /// rows) always key off `(seriesId, occurrenceDate ?? date)` with
  /// `taskId = null`, while one-off tasks key off `(taskId, occurrenceDate)`.
  Future<TaskCheckinModel> recordCheckin({
    required String userId,
    required DayTask task,
    required CheckinOutcome outcome,
    int? actualDurationMin,
  }) {
    if (task.seriesId != null) {
      return recordCheckinForTarget(
        userId: userId,
        seriesId: task.seriesId,
        occurrenceDate: dateOnly(task.occurrenceDate ?? task.date),
        outcome: outcome,
        actualDurationMin: actualDurationMin,
      );
    }
    return recordCheckinForTarget(
      userId: userId,
      taskId: task.id,
      occurrenceDate: dateOnly(task.date),
      outcome: outcome,
      actualDurationMin: actualDurationMin,
    );
  }

  /// Records or changes the live check-in for an explicit target:
  /// either `taskId` (with `seriesId == null`) or `(seriesId, occurrenceDate)`
  /// (with `taskId == null`).
  ///
  /// When [outcome] is [CheckinOutcome.ranOver], [actualDurationMin] must be a
  /// positive integer (`> 0`). For other outcomes, `actualDurationMin` is
  /// cleared to `null` so changing from `ran_over` leaves no stale duration.
  Future<TaskCheckinModel> recordCheckinForTarget({
    required String userId,
    required CheckinOutcome outcome,
    String? taskId,
    String? seriesId,
    DateTime? occurrenceDate,
    int? actualDurationMin,
  }) async {
    final hasTask = taskId != null && taskId.isNotEmpty;
    final hasSeries = seriesId != null && seriesId.isNotEmpty;
    if (hasTask == hasSeries) {
      throw ArgumentError(
        'Provide either taskId or (seriesId and occurrenceDate), '
        'not both or neither.',
      );
    }
    if (hasSeries && occurrenceDate == null) {
      throw ArgumentError(
        'occurrenceDate is required when recording a series check-in.',
      );
    }
    if (outcome == CheckinOutcome.ranOver) {
      if (actualDurationMin == null || actualDurationMin <= 0) {
        throw ArgumentError.value(
          actualDurationMin,
          'actualDurationMin',
          'actualDurationMin must be > 0 when outcome is ran_over.',
        );
      }
    } else if (actualDurationMin != null && actualDurationMin <= 0) {
      throw ArgumentError.value(
        actualDurationMin,
        'actualDurationMin',
        'actualDurationMin must be positive when provided.',
      );
    }

    final normalizedActual = outcome == CheckinOutcome.ranOver
        ? actualDurationMin
        : null;
    final normalizedOcc = occurrenceDate == null
        ? null
        : dateOnly(occurrenceDate);
    final occStr = normalizedOcc == null
        ? null
        : DateOnlyConverter.formatDateOnly(normalizedOcc);

    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    late final TaskCheckinModel saved;
    await db.writeTransaction((tx) async {
      final existingRow = hasSeries
          ? await tx.getOptional(
              'SELECT * FROM task_checkins '
              'WHERE series_id = ? AND occurrence_date = ? '
              'AND deleted_at IS NULL '
              'LIMIT 1',
              <Object?>[seriesId, occStr],
            )
          : await tx.getOptional(
              'SELECT * FROM task_checkins '
              'WHERE task_id = ? AND deleted_at IS NULL '
              'LIMIT 1',
              <Object?>[taskId],
            );

      if (existingRow != null) {
        final existing = TaskCheckinModel.fromJson(
          Map<String, Object?>.from(existingRow),
        );
        final nextOcc = normalizedOcc ?? existing.occurrenceDate;
        final nextOccStr = nextOcc == null
            ? null
            : DateOnlyConverter.formatDateOnly(nextOcc);
        await tx.execute(
          '''
          UPDATE task_checkins
          SET outcome = ?,
              actual_duration_min = ?,
              occurrence_date = ?,
              updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          <Object?>[
            outcome.key,
            normalizedActual,
            nextOccStr,
            nowIso,
            existing.id,
          ],
        );
        saved = existing.copyWith(
          outcome: outcome,
          actualDurationMin: normalizedActual,
          occurrenceDate: nextOcc,
          updatedAt: now,
        );
        return;
      }

      final id = idGenerator.nextId();
      await tx.execute(
        '''
        INSERT INTO task_checkins (
          id, user_id, task_id, series_id, occurrence_date,
          outcome, actual_duration_min,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          id,
          userId,
          if (hasTask) taskId else null,
          if (hasSeries) seriesId else null,
          occStr,
          outcome.key,
          normalizedActual,
          nowIso,
          nowIso,
        ],
      );
      saved = TaskCheckinModel(
        id: id,
        userId: userId,
        taskId: hasTask ? taskId : null,
        seriesId: hasSeries ? seriesId : null,
        occurrenceDate: normalizedOcc,
        outcome: outcome,
        actualDurationMin: normalizedActual,
        createdAt: now,
        updatedAt: now,
      );
    });

    return saved;
  }

  /// Clears (soft-deletes) the live check-in for [task], returning it to
  /// "no check-in".
  Future<void> clearCheckinForTask(DayTask task) {
    if (task.seriesId != null) {
      return clearCheckinForTarget(
        seriesId: task.seriesId,
        occurrenceDate: dateOnly(task.occurrenceDate ?? task.date),
      );
    }
    return clearCheckinForTarget(taskId: task.id);
  }

  /// Clears (soft-deletes) the live check-in for an explicit target.
  Future<void> clearCheckinForTarget({
    String? taskId,
    String? seriesId,
    DateTime? occurrenceDate,
  }) async {
    final hasTask = taskId != null && taskId.isNotEmpty;
    final hasSeries = seriesId != null && seriesId.isNotEmpty;
    if (hasTask == hasSeries) {
      throw ArgumentError(
        'Provide either taskId or (seriesId and occurrenceDate), '
        'not both or neither.',
      );
    }
    if (hasSeries && occurrenceDate == null) {
      throw ArgumentError(
        'occurrenceDate is required when clearing a series check-in.',
      );
    }

    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    if (hasSeries) {
      final occStr = DateOnlyConverter.formatDateOnly(occurrenceDate!);
      await db.execute(
        'UPDATE task_checkins '
        'SET deleted_at = ?, updated_at = ? '
        'WHERE series_id = ? AND occurrence_date = ? AND deleted_at IS NULL',
        <Object?>[nowIso, nowIso, seriesId, occStr],
      );
    } else {
      await db.execute(
        'UPDATE task_checkins '
        'SET deleted_at = ?, updated_at = ? '
        'WHERE task_id = ? AND deleted_at IS NULL',
        <Object?>[nowIso, nowIso, taskId],
      );
    }
  }

  /// Soft-deletes a check-in row directly by [id].
  Future<void> clearCheckinById(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE task_checkins SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }
}

@riverpod
CheckinRepository checkinRepository(Ref ref) {
  return CheckinRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}
