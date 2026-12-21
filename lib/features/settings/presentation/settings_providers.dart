import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/nudge_settings.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_providers.g.dart';

/// Reactive profile summary combining local `profiles` + signed-in `AuthUser`.
@riverpod
SettingsProfileSummary settingsProfileSummary(Ref ref) {
  final profile = ref.watch(currentProfileProvider).asData?.value;
  final authUser = ref.watch(authUserStreamProvider).asData?.value;
  return SettingsProfileSummary.fromSources(
    profile: profile,
    authUser: authUser,
  );
}

/// Reactive avatar initial shown in every TitleBar and responsive navigation
/// shell (`'S'` fallback when signed out / in standalone tests).
@riverpod
String currentAvatarInitial(Ref ref) {
  final profile = ref.watch(currentProfileProvider).asData?.value;
  final authUser = ref.watch(authUserStreamProvider).asData?.value;
  if (profile == null && authUser == null) return 'S';
  return SettingsProfileSummary.fromSources(
    profile: profile,
    authUser: authUser,
  ).initial;
}

/// Reactive map of `label_id -> active task + series count`.
@riverpod
Stream<Map<String, int>> labelUsageCounts(Ref ref) {
  return ref.watch(labelRepositoryProvider).watchLabelUsageCounts();
}

/// Active labels paired with their live task/series counts.
@riverpod
AsyncValue<List<LabelWithCount>> labelsWithCounts(Ref ref) {
  final labelsAsync = ref.watch(labelsStreamProvider);
  final counts =
      ref.watch(labelUsageCountsProvider).asData?.value ??
      const <String, int>{};
  return labelsAsync.whenData(
    (labels) => labels
        .map(
          (label) =>
              LabelWithCount(label: label, taskCount: counts[label.id] ?? 0),
        )
        .toList(growable: false),
  );
}

/// Streams all active `task_series` rows for Settings -> Daily Routine.
@riverpod
Stream<List<TaskSeriesModel>> taskSeriesStream(Ref ref) {
  return ref.watch(taskSeriesRepositoryProvider).watchTaskSeries();
}

/// Reactive [RoutineOverviewSnapshot] for Settings -> Daily Routine.
@riverpod
AsyncValue<RoutineOverviewSnapshot> routineOverview(Ref ref) {
  final seriesAsync = ref.watch(taskSeriesStreamProvider);
  final labels =
      ref.watch(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
  final profile = ref.watch(currentProfileProvider).asData?.value;
  final clock = ref.watch(clockProvider);
  final recurrenceEngine = ref.watch(recurrenceEngineProvider);
  final today = DayPolicy(timeZone: profile?.timeZone ?? 'UTC').today(clock);

  return seriesAsync.whenData(
    (seriesList) => buildRoutineOverviewSnapshot(
      seriesList: seriesList,
      labels: labels,
      today: today,
      recurrenceEngine: recurrenceEngine,
    ),
  );
}

/// Effective [ThemePreference] combining instant local [ThemeMode] state.
@riverpod
ThemePreference activeThemePreference(Ref ref) {
  final mode = ref.watch(themeModeControllerProvider);
  return themeModeToThemePreference(mode);
}

/// Reactive revamp countdown, planning-week, and nudge preferences derived from
/// `profiles`.
@riverpod
NudgeSettings currentNudgeSettings(Ref ref) {
  final profile = ref.watch(currentProfileProvider).asData?.value;
  return NudgeSettings.fromProfile(profile);
}

/// Coordinates local-first Settings mutations (profile display name, theme
/// preference, and label create / rename / recolour / delete).
@Riverpod(keepAlive: true)
class SettingsActionsController extends _$SettingsActionsController {
  @override
  void build() {}

  String? get _activeUserId =>
      ref.read(authUserStreamProvider).asData?.value?.id ??
      ref.read(currentProfileProvider).asData?.value?.userId;

  Future<String?> updateDisplayName(String rawName) async {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'Enter a name to save.';
    }
    final userId = _activeUserId;
    if (userId == null) {
      return 'Sign in to update your profile.';
    }
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateDisplayName(userId: userId, displayName: trimmed);
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'display_name');
      return null;
    } on Object {
      return 'Could not save your name right now. Please try again.';
    }
  }

  /// Applies [preference] immediately to [ThemeModeController] and persists it
  /// to `profiles.theme` in local SQLite for PowerSync sync.
  Future<void> setThemePreference(ThemePreference preference) async {
    ref
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(themePreferenceToThemeMode(preference));
    ref
        .read(planBAnalyticsProvider)
        .trackSettingsChanged(settingKey: 'theme', value: preference.name);
    final userId = _activeUserId;
    if (userId == null) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateThemePreference(userId: userId, theme: preference);
    } on Object {
      // Theme is already applied locally; ignore transient DB errors in
      // offline/unauthenticated preview states.
    }
  }

  Future<({LabelModel? label, String? error})> createLabel({
    required String name,
    required LabelColour colour,
  }) async {
    final existing =
        ref.read(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
    final validationError = validateLabelName(name, existing);
    if (validationError != null) {
      return (label: null, error: validationError);
    }
    final userId = _activeUserId;
    if (userId == null) {
      return (label: null, error: 'Sign in to create labels.');
    }
    try {
      final created = await ref
          .read(labelRepositoryProvider)
          .createLabel(
            userId: userId,
            name: name.trim(),
            colourKey: colour.key,
            sortOrder: existing.length,
          );
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'label_created', value: colour.key);
      return (label: created, error: null);
    } on Object {
      return (
        label: null,
        error: 'Could not save that label right now. Please try again.',
      );
    }
  }

  Future<({LabelModel? label, String? error})> updateLabel({
    required LabelModel existingLabel,
    required String name,
    required LabelColour colour,
  }) async {
    final existing =
        ref.read(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
    final validationError = validateLabelName(
      name,
      existing,
      excludeLabelId: existingLabel.id,
    );
    if (validationError != null) {
      return (label: null, error: validationError);
    }
    try {
      final updated = await ref
          .read(labelRepositoryProvider)
          .updateLabel(
            existingLabel.copyWith(name: name.trim(), colourKey: colour.key),
          );
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'label_updated', value: colour.key);
      return (label: updated, error: null);
    } on Object {
      return (
        label: null,
        error: 'Could not update that label right now. Please try again.',
      );
    }
  }

  Future<String?> deleteLabel(String labelId) async {
    try {
      await ref
          .read(labelRepositoryProvider)
          .deleteLabelAndClearReferences(labelId);
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'label_deleted');
      return null;
    } on Object {
      return 'Could not delete that label right now. Please try again.';
    }
  }

  Future<String?> updateCountdownFormat(CountdownFormat format) =>
      _updateNudgeField(
        settingKey: 'countdown_format',
        value: format.key,
        save: (userId) => ref
            .read(profileRepositoryProvider)
            .updateCountdownFormat(userId: userId, format: format),
      );

  Future<String?> updateEveningDumpEnabled(bool enabled) => _updateNudgeField(
    settingKey: 'evening_dump_enabled',
    value: '$enabled',
    save: (userId) => ref
        .read(profileRepositoryProvider)
        .updateEveningDumpEnabled(userId: userId, enabled: enabled),
  );

  Future<String?> updateNewWeekPromptEnabled(bool enabled) => _updateNudgeField(
    settingKey: 'new_week_prompt_enabled',
    value: '$enabled',
    save: (userId) => ref
        .read(profileRepositoryProvider)
        .updateNewWeekPromptEnabled(userId: userId, enabled: enabled),
  );

  Future<String?> updateCheckinEnabled(bool enabled) => _updateNudgeField(
    settingKey: 'checkin_enabled',
    value: '$enabled',
    save: (userId) => ref
        .read(profileRepositoryProvider)
        .updateCheckinEnabled(userId: userId, enabled: enabled),
  );

  Future<String?> updateSlackNoteEnabled(bool enabled) => _updateNudgeField(
    settingKey: 'slack_note_enabled',
    value: '$enabled',
    save: (userId) => ref
        .read(profileRepositoryProvider)
        .updateSlackNoteEnabled(userId: userId, enabled: enabled),
  );

  Future<String?> updateWeekStart(WeekStart weekStart) => _updateNudgeField(
    settingKey: 'week_start',
    value: weekStart.key,
    save: (userId) => ref
        .read(profileRepositoryProvider)
        .updateWeekStart(userId: userId, weekStart: weekStart),
  );

  Future<String?> _updateNudgeField({
    required String settingKey,
    required String value,
    required Future<void> Function(String userId) save,
  }) async {
    final userId = _activeUserId;
    if (userId == null) {
      return 'Sign in to update your settings.';
    }
    try {
      await save(userId);
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: settingKey, value: value);
      return null;
    } on Object {
      return 'Could not save that setting right now. Please try again.';
    }
  }
}
