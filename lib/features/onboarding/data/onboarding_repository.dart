import 'package:meta/meta.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_repository.g.dart';

/// Result returned after [OnboardingRepository.completeOnboarding] atomically
/// commits the user's profile, starter labels, sleep series, and routine
/// series to local SQLite.
@immutable
class OnboardingCommitResult {
  const OnboardingCommitResult({
    required this.labelCount,
    required this.seriesCount,
    required this.sleepDurationMin,
    required this.timeZone,
    required this.startsOn,
  });

  final int labelCount;
  final int seriesCount;
  final int sleepDurationMin;
  final String timeZone;
  final DateTime startsOn;
}

/// Local-first PowerSync repository for resumable onboarding progress and
/// atomic onboarding completion.
class OnboardingRepository {
  OnboardingRepository({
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

  /// Loads the locally persisted resumable [OnboardingDraft] for [userId], or
  /// returns `null` if no progress has been saved yet.
  Future<OnboardingDraft?> loadDraft(String userId) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT step_index, draft_json FROM onboarding_progress '
      'WHERE id = ? LIMIT 1',
      <Object?>[userId],
    );
    if (row == null) return null;
    final rawJson = row['draft_json'] as String?;
    if (rawJson == null || rawJson.isEmpty) return null;
    final decoded = OnboardingDraft.tryDecodeJson(rawJson);
    if (decoded == null) return null;
    final stepIndex = (row['step_index'] as num?)?.toInt();
    if (stepIndex == null) return decoded;
    return decoded.copyWith(step: OnboardingStep.fromIndex(stepIndex));
  }

  /// Persists [draft] into the local-only `onboarding_progress` table so
  /// killing the app mid-flow resumes at the exact same step and edits.
  Future<void> saveDraft({
    required String userId,
    required OnboardingDraft draft,
  }) async {
    final db = _db;
    if (db == null || db.closed) return;
    final nowIso = clock.nowUtc().toIso8601String();
    final encoded = draft.encodeJson();

    await db.writeTransaction((tx) async {
      final existing = await tx.getOptional(
        'SELECT id FROM onboarding_progress WHERE id = ? LIMIT 1',
        <Object?>[userId],
      );
      if (existing == null) {
        await tx.execute(
          '''
          INSERT INTO onboarding_progress (
            id, step_index, draft_json, updated_at
          ) VALUES (?, ?, ?, ?)
          ''',
          <Object?>[userId, draft.step.index, encoded, nowIso],
        );
      } else {
        await tx.execute(
          '''
          UPDATE onboarding_progress
          SET step_index = ?, draft_json = ?, updated_at = ?
          WHERE id = ?
          ''',
          <Object?>[draft.step.index, encoded, nowIso, userId],
        );
      }
    });
  }

  /// Removes local resumable onboarding progress for [userId].
  Future<void> clearDraft(String userId) async {
    final db = _db;
    if (db == null || db.closed) return;
    await db.execute('DELETE FROM onboarding_progress WHERE id = ?', <Object?>[
      userId,
    ]);
  }

  /// Persists `profiles.display_name` and `profiles.time_zone` early (after
  /// Step 1) while preserving `onboarding_done = false`.
  Future<void> saveProfileIdentity({
    required String userId,
    required String? displayName,
    required String timeZone,
  }) async {
    final db = _db;
    if (db == null || db.closed) return;
    final normalizedTz = DayPolicy.normalizeTimeZone(timeZone);
    final trimmedName = displayName?.trim();
    final storedName = (trimmedName == null || trimmedName.isEmpty)
        ? null
        : trimmedName;
    final nowIso = clock.nowUtc().toIso8601String();

    await db.writeTransaction((tx) async {
      final existing = await tx.getOptional(
        'SELECT id FROM profiles WHERE id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[userId],
      );
      if (existing == null) {
        await tx.execute(
          '''
          INSERT INTO profiles (
            id, user_id, display_name, time_zone, onboarding_done, theme,
            notify_task_default_min, notify_morning_enabled,
            notify_morning_time, notify_evening_enabled, notify_evening_time,
            created_at, updated_at, deleted_at
          ) VALUES (?, ?, ?, ?, 0, 'system', 10, 1, '08:00:00', 1, '20:00:00', ?, ?, NULL)
          ''',
          <Object?>[userId, userId, storedName, normalizedTz, nowIso, nowIso],
        );
      } else {
        await tx.execute(
          '''
          UPDATE profiles
          SET display_name = ?, time_zone = ?, updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          <Object?>[storedName, normalizedTz, nowIso, userId],
        );
      }
    });
  }

  /// Atomically saves the user's profile (`display_name`, `time_zone`,
  /// `onboarding_done = true`), starter/edited labels, daily midnight-crossing
  /// Fixed `Sleep` series, and enabled repeating routine series, then
  /// clears the local onboarding draft.
  Future<OnboardingCommitResult> completeOnboarding({
    required String userId,
    required OnboardingDraft draft,
    required String timeZone,
  }) async {
    final db = _requireDb;
    final normalizedTz = DayPolicy.normalizeTimeZone(timeZone);
    final today = DayPolicy(timeZone: normalizedTz).today(clock);
    final startsOnStr = DateOnlyConverter.formatDateOnly(today);
    final nowIso = clock.nowUtc().toIso8601String();
    final storedName = draft.normalizedDisplayName;

    var persistedLabels = 0;
    var createdSeries = 0;

    await db.writeTransaction((tx) async {
      // 1. Profile (display_name, time_zone, onboarding_done = 1).
      final existingProfile = await tx.getOptional(
        'SELECT id FROM profiles WHERE id = ? AND deleted_at IS NULL LIMIT 1',
        <Object?>[userId],
      );
      if (existingProfile == null) {
        await tx.execute(
          '''
          INSERT INTO profiles (
            id, user_id, display_name, time_zone, onboarding_done, theme,
            notify_task_default_min, notify_morning_enabled,
            notify_morning_time, notify_evening_enabled, notify_evening_time,
            created_at, updated_at, deleted_at
          ) VALUES (?, ?, ?, ?, 1, 'system', 10, 1, '08:00:00', 1, '20:00:00', ?, ?, NULL)
          ''',
          <Object?>[userId, userId, storedName, normalizedTz, nowIso, nowIso],
        );
      } else {
        await tx.execute(
          '''
          UPDATE profiles
          SET display_name = ?,
              time_zone = ?,
              onboarding_done = 1,
              updated_at = ?
          WHERE id = ? AND deleted_at IS NULL
          ''',
          <Object?>[storedName, normalizedTz, nowIso, userId],
        );
      }

      // 2. Starter/edited labels (case-insensitive dedupe against any
      // pre-existing active rows to satisfy unique(user_id, lower(name))).
      final existingLabelRows = await tx.getAll(
        'SELECT id, name FROM labels '
        'WHERE user_id = ? AND deleted_at IS NULL',
        <Object?>[userId],
      );
      final existingByLowerName = <String, String>{};
      for (final row in existingLabelRows) {
        final id = row['id'] as String?;
        final name = (row['name'] as String?)?.trim().toLowerCase();
        if (id != null && name != null && name.isNotEmpty) {
          existingByLowerName[name] = id;
        }
      }

      final labelIdByKey = <String, String>{};
      for (var i = 0; i < draft.labels.length; i++) {
        final label = draft.labels[i];
        final trimmed = label.name.trim();
        if (trimmed.isEmpty) continue;
        final lower = trimmed.toLowerCase();
        final existingId = existingByLowerName[lower];
        if (existingId != null) {
          await tx.execute(
            '''
            UPDATE labels
            SET name = ?, colour_key = ?, sort_order = ?, updated_at = ?
            WHERE id = ? AND deleted_at IS NULL
            ''',
            <Object?>[trimmed, label.colourKey, i, nowIso, existingId],
          );
          labelIdByKey[label.key] = existingId;
        } else {
          final id = idGenerator.nextId();
          await tx.execute(
            '''
            INSERT INTO labels (
              id, user_id, name, colour_key, sort_order,
              created_at, updated_at, deleted_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, NULL)
            ''',
            <Object?>[id, userId, trimmed, label.colourKey, i, nowIso, nowIso],
          );
          existingByLowerName[lower] = id;
          labelIdByKey[label.key] = id;
        }
        persistedLabels += 1;
      }

      // 3. Sleep repeating Fixed task (daily, crosses midnight -> negative
      // start_minute so all hours count on the wake day). `is_sleep` marks it
      // as the sleep task so a later rename keeps the evening dump (Q37).
      if (draft.sleep.isValid) {
        final sleepId = idGenerator.nextId();
        final sleepLabelId = labelIdByKey[OnboardingDraft.sleepLabelKey];
        final sleepRrule = recurrenceEngine.buildRrule(RecurrenceSpec.daily());
        await tx.execute(
          '''
          INSERT INTO task_series (
            id, user_id, title, label_id, kind, start_minute, duration_min,
            rrule, starts_on, ends_on, remind_offset_min, is_sleep,
            created_at, updated_at, deleted_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, 1, ?, ?, NULL)
          ''',
          <Object?>[
            sleepId,
            userId,
            'Sleep',
            sleepLabelId,
            TaskKind.fixed.name,
            draft.sleep.storageStartMinute,
            draft.sleep.durationMin,
            sleepRrule,
            startsOnStr,
            nowIso,
            nowIso,
          ],
        );
        createdSeries += 1;
      }

      // 4. Enabled Routine repeating tasks. Reminders default to 10 minutes
      // before for Fixed and off for Flexible.
      for (final item in draft.enabledRoutineItems) {
        final title = item.title.trim();
        if (title.isEmpty) continue;
        final seriesId = idGenerator.nextId();
        final labelId = item.labelKey == null
            ? null
            : labelIdByKey[item.labelKey!];
        final rrule = recurrenceEngine.buildRrule(item.toRecurrenceSpec());
        await tx.execute(
          '''
          INSERT INTO task_series (
            id, user_id, title, label_id, kind, start_minute, duration_min,
            rrule, starts_on, ends_on, remind_offset_min,
            created_at, updated_at, deleted_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?, ?, ?, NULL)
          ''',
          <Object?>[
            seriesId,
            userId,
            title,
            labelId,
            item.kind.name,
            item.storageStartMinute,
            item.durationMin,
            rrule,
            startsOnStr,
            if (item.kind == TaskKind.fixed) 10 else null,
            nowIso,
            nowIso,
          ],
        );
        createdSeries += 1;
      }

      // 5. Clear resumable local progress once onboarding is done.
      await tx.execute(
        'DELETE FROM onboarding_progress WHERE id = ?',
        <Object?>[userId],
      );
    });

    return OnboardingCommitResult(
      labelCount: persistedLabels,
      seriesCount: createdSeries,
      sleepDurationMin: draft.sleep.durationMin,
      timeZone: normalizedTz,
      startsOn: today,
    );
  }
}

@riverpod
OnboardingRepository onboardingRepository(Ref ref) {
  return OnboardingRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    recurrenceEngine: ref.watch(recurrenceEngineProvider),
  );
}
