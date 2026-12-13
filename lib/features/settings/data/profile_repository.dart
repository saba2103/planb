import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_repository.g.dart';

/// Local-first PowerSync repository for `public.profiles`.
///
/// Always reads and writes the local SQLite database; PowerSync handles
/// background synchronization with Supabase.
class ProfileRepository {
  ProfileRepository({
    required PowerSyncDatabase? database,
    this.clock = const SystemClock(),
  }) : _db = database;

  final PowerSyncDatabase? _db;
  final Clock clock;

  PowerSyncDatabase get _requireDb {
    final db = _db;
    if (db == null || db.closed) {
      throw StateError('Local database is not open. Sign in first.');
    }
    return db;
  }

  /// Watches the active (non-deleted) profile for [userId].
  Stream<ProfileModel?> watchProfile(String userId) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<ProfileModel?>.value(null);
    }
    return db
        .watch(
          'SELECT * FROM profiles '
          'WHERE id = ? AND deleted_at IS NULL '
          'LIMIT 1',
          parameters: <Object?>[userId],
        )
        .map((rows) {
          if (rows.isEmpty) return null;
          return ProfileModel.fromJson(Map<String, Object?>.from(rows.first));
        });
  }

  /// Reads the active profile for [userId] once.
  Future<ProfileModel?> getProfile(String userId) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM profiles '
      'WHERE id = ? AND deleted_at IS NULL '
      'LIMIT 1',
      <Object?>[userId],
    );
    if (row == null) return null;
    return ProfileModel.fromJson(Map<String, Object?>.from(row));
  }

  /// Creates or updates a user's profile row in local SQLite.
  Future<ProfileModel> upsertProfile({
    required String userId,
    String? displayName,
    String timeZone = 'UTC',
    bool onboardingDone = false,
    ThemePreference theme = ThemePreference.system,
    int? notifyTaskDefaultMin = 10,
    bool notifyMorningEnabled = true,
    String notifyMorningTime = '08:00:00',
    bool notifyEveningEnabled = true,
    String notifyEveningTime = '20:00:00',
  }) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final existing = await getProfile(userId);

    if (existing == null) {
      await db.execute(
        '''
        INSERT INTO profiles (
          id, user_id, display_name, time_zone, onboarding_done, theme,
          notify_task_default_min, notify_morning_enabled, notify_morning_time,
          notify_evening_enabled, notify_evening_time,
          created_at, updated_at, deleted_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
        ''',
        <Object?>[
          userId,
          userId,
          displayName,
          timeZone,
          if (onboardingDone) 1 else 0,
          theme.name,
          notifyTaskDefaultMin,
          if (notifyMorningEnabled) 1 else 0,
          notifyMorningTime,
          if (notifyEveningEnabled) 1 else 0,
          notifyEveningTime,
          nowIso,
          nowIso,
        ],
      );
      return ProfileModel(
        id: userId,
        userId: userId,
        displayName: displayName,
        timeZone: timeZone,
        onboardingDone: onboardingDone,
        theme: theme,
        notifyTaskDefaultMin: notifyTaskDefaultMin,
        notifyMorningEnabled: notifyMorningEnabled,
        notifyMorningTime: notifyMorningTime,
        notifyEveningEnabled: notifyEveningEnabled,
        notifyEveningTime: notifyEveningTime,
        createdAt: now,
        updatedAt: now,
      );
    }

    await db.execute(
      '''
      UPDATE profiles
      SET display_name = ?,
          time_zone = ?,
          onboarding_done = ?,
          theme = ?,
          notify_task_default_min = ?,
          notify_morning_enabled = ?,
          notify_morning_time = ?,
          notify_evening_enabled = ?,
          notify_evening_time = ?,
          updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        displayName ?? existing.displayName,
        timeZone,
        if (onboardingDone) 1 else 0,
        theme.name,
        notifyTaskDefaultMin,
        if (notifyMorningEnabled) 1 else 0,
        notifyMorningTime,
        if (notifyEveningEnabled) 1 else 0,
        notifyEveningTime,
        nowIso,
        userId,
      ],
    );
    return existing.copyWith(
      displayName: displayName ?? existing.displayName,
      timeZone: timeZone,
      onboardingDone: onboardingDone,
      theme: theme,
      notifyTaskDefaultMin: notifyTaskDefaultMin,
      notifyMorningEnabled: notifyMorningEnabled,
      notifyMorningTime: notifyMorningTime,
      notifyEveningEnabled: notifyEveningEnabled,
      notifyEveningTime: notifyEveningTime,
      updatedAt: now,
    );
  }

  /// Marks `profiles.onboarding_done = true` (creating the profile row first if
  /// it hasn't finished initial sync yet).
  Future<void> setOnboardingDone({
    required String userId,
    required bool done,
    String? displayName,
  }) async {
    final db = _requireDb;
    final existing = await getProfile(userId);
    if (existing == null) {
      await upsertProfile(
        userId: userId,
        displayName: displayName,
        onboardingDone: done,
      );
      return;
    }

    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE profiles '
      'SET onboarding_done = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[if (done) 1 else 0, nowIso, userId],
    );
  }

  /// Updates only notification settings on the user's profile row in local
  /// SQLite (creating the row with defaults first if it hasn't synced yet).
  ///
  /// Pass [updateTaskDefaultMin] = `true` to explicitly set
  /// [notifyTaskDefaultMin] (including setting it to `null` to switch task
  /// reminders off globally).
  Future<ProfileModel> updateNotificationSettings({
    required String userId,
    bool updateTaskDefaultMin = false,
    int? notifyTaskDefaultMin,
    bool? notifyMorningEnabled,
    String? notifyMorningTime,
    bool? notifyEveningEnabled,
    String? notifyEveningTime,
  }) async {
    final db = _requireDb;
    final existing = await getProfile(userId);
    if (existing == null) {
      return await upsertProfile(
        userId: userId,
        notifyTaskDefaultMin: updateTaskDefaultMin ? notifyTaskDefaultMin : 10,
        notifyMorningEnabled: notifyMorningEnabled ?? true,
        notifyMorningTime: notifyMorningTime ?? '08:00:00',
        notifyEveningEnabled: notifyEveningEnabled ?? true,
        notifyEveningTime: notifyEveningTime ?? '20:00:00',
      );
    }

    final nextTaskDefaultMin = updateTaskDefaultMin
        ? notifyTaskDefaultMin
        : existing.notifyTaskDefaultMin;
    final nextMorningEnabled =
        notifyMorningEnabled ?? existing.notifyMorningEnabled;
    final nextMorningTime = notifyMorningTime ?? existing.notifyMorningTime;
    final nextEveningEnabled =
        notifyEveningEnabled ?? existing.notifyEveningEnabled;
    final nextEveningTime = notifyEveningTime ?? existing.notifyEveningTime;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE profiles
      SET notify_task_default_min = ?,
          notify_morning_enabled = ?,
          notify_morning_time = ?,
          notify_evening_enabled = ?,
          notify_evening_time = ?,
          updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        nextTaskDefaultMin,
        if (nextMorningEnabled) 1 else 0,
        nextMorningTime,
        if (nextEveningEnabled) 1 else 0,
        nextEveningTime,
        nowIso,
        userId,
      ],
    );

    return existing.copyWith(
      notifyTaskDefaultMin: nextTaskDefaultMin,
      notifyMorningEnabled: nextMorningEnabled,
      notifyMorningTime: nextMorningTime,
      notifyEveningEnabled: nextEveningEnabled,
      notifyEveningTime: nextEveningTime,
      updatedAt: now,
    );
  }

  /// Updates only the user's `display_name` in local SQLite.
  Future<ProfileModel> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        displayName,
        'displayName',
        'Display name cannot be empty.',
      );
    }
    final db = _requireDb;
    final existing = await getProfile(userId);
    if (existing == null) {
      return await upsertProfile(userId: userId, displayName: trimmed);
    }
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    await db.execute(
      'UPDATE profiles SET display_name = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[trimmed, nowIso, userId],
    );
    return existing.copyWith(displayName: trimmed, updatedAt: now);
  }

  /// Updates only `profiles.theme` (`light`, `dark`, or `system`) in local
  /// SQLite so the preference syncs across devices via PowerSync.
  Future<ProfileModel> updateThemePreference({
    required String userId,
    required ThemePreference theme,
  }) async {
    final db = _requireDb;
    final existing = await getProfile(userId);
    if (existing == null) {
      return await upsertProfile(userId: userId, theme: theme);
    }
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    await db.execute(
      'UPDATE profiles SET theme = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[theme.key, nowIso, userId],
    );
    return existing.copyWith(theme: theme, updatedAt: now);
  }

  /// Soft-deletes the profile row (`deleted_at = now`).
  Future<void> softDeleteProfile(String userId) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE profiles SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, userId],
    );
  }
}

@riverpod
ProfileRepository profileRepository(Ref ref) {
  return ProfileRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
  );
}
