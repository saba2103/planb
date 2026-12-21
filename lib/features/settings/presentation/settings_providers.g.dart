// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Reactive profile summary combining local `profiles` + signed-in `AuthUser`.

@ProviderFor(settingsProfileSummary)
final settingsProfileSummaryProvider = SettingsProfileSummaryProvider._();

/// Reactive profile summary combining local `profiles` + signed-in `AuthUser`.

final class SettingsProfileSummaryProvider
    extends
        $FunctionalProvider<
          SettingsProfileSummary,
          SettingsProfileSummary,
          SettingsProfileSummary
        >
    with $Provider<SettingsProfileSummary> {
  /// Reactive profile summary combining local `profiles` + signed-in `AuthUser`.
  SettingsProfileSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsProfileSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsProfileSummaryHash();

  @$internal
  @override
  $ProviderElement<SettingsProfileSummary> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SettingsProfileSummary create(Ref ref) {
    return settingsProfileSummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsProfileSummary value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsProfileSummary>(value),
    );
  }
}

String _$settingsProfileSummaryHash() =>
    r'd5e76c8493d3c03e23f4ffac0b1cf647b7606780';

/// Reactive avatar initial shown in every TitleBar and responsive navigation
/// shell (`'S'` fallback when signed out / in standalone tests).

@ProviderFor(currentAvatarInitial)
final currentAvatarInitialProvider = CurrentAvatarInitialProvider._();

/// Reactive avatar initial shown in every TitleBar and responsive navigation
/// shell (`'S'` fallback when signed out / in standalone tests).

final class CurrentAvatarInitialProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Reactive avatar initial shown in every TitleBar and responsive navigation
  /// shell (`'S'` fallback when signed out / in standalone tests).
  CurrentAvatarInitialProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentAvatarInitialProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentAvatarInitialHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return currentAvatarInitial(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$currentAvatarInitialHash() =>
    r'4ad73fc1fff62c6f6e0f4db589bc0db95d971547';

/// Reactive map of `label_id -> active task + series count`.

@ProviderFor(labelUsageCounts)
final labelUsageCountsProvider = LabelUsageCountsProvider._();

/// Reactive map of `label_id -> active task + series count`.

final class LabelUsageCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          Stream<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $StreamProvider<Map<String, int>> {
  /// Reactive map of `label_id -> active task + series count`.
  LabelUsageCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labelUsageCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labelUsageCountsHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, int>> create(Ref ref) {
    return labelUsageCounts(ref);
  }
}

String _$labelUsageCountsHash() => r'45b007b612d4f35a9ea3bc553435d68e07f7ce6a';

/// Active labels paired with their live task/series counts.

@ProviderFor(labelsWithCounts)
final labelsWithCountsProvider = LabelsWithCountsProvider._();

/// Active labels paired with their live task/series counts.

final class LabelsWithCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LabelWithCount>>,
          AsyncValue<List<LabelWithCount>>,
          AsyncValue<List<LabelWithCount>>
        >
    with $Provider<AsyncValue<List<LabelWithCount>>> {
  /// Active labels paired with their live task/series counts.
  LabelsWithCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labelsWithCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labelsWithCountsHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<List<LabelWithCount>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<List<LabelWithCount>> create(Ref ref) {
    return labelsWithCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<LabelWithCount>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<List<LabelWithCount>>>(
        value,
      ),
    );
  }
}

String _$labelsWithCountsHash() => r'18dcb82f79ec410afc561e9ed54ac993c2a51a7d';

/// Streams all active `task_series` rows for Settings -> Daily Routine.

@ProviderFor(taskSeriesStream)
final taskSeriesStreamProvider = TaskSeriesStreamProvider._();

/// Streams all active `task_series` rows for Settings -> Daily Routine.

final class TaskSeriesStreamProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TaskSeriesModel>>,
          List<TaskSeriesModel>,
          Stream<List<TaskSeriesModel>>
        >
    with
        $FutureModifier<List<TaskSeriesModel>>,
        $StreamProvider<List<TaskSeriesModel>> {
  /// Streams all active `task_series` rows for Settings -> Daily Routine.
  TaskSeriesStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskSeriesStreamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskSeriesStreamHash();

  @$internal
  @override
  $StreamProviderElement<List<TaskSeriesModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TaskSeriesModel>> create(Ref ref) {
    return taskSeriesStream(ref);
  }
}

String _$taskSeriesStreamHash() => r'd58c0731089555601af38f665b3a6112c37deff0';

/// Reactive [RoutineOverviewSnapshot] for Settings -> Daily Routine.

@ProviderFor(routineOverview)
final routineOverviewProvider = RoutineOverviewProvider._();

/// Reactive [RoutineOverviewSnapshot] for Settings -> Daily Routine.

final class RoutineOverviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<RoutineOverviewSnapshot>,
          AsyncValue<RoutineOverviewSnapshot>,
          AsyncValue<RoutineOverviewSnapshot>
        >
    with $Provider<AsyncValue<RoutineOverviewSnapshot>> {
  /// Reactive [RoutineOverviewSnapshot] for Settings -> Daily Routine.
  RoutineOverviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routineOverviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routineOverviewHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<RoutineOverviewSnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<RoutineOverviewSnapshot> create(Ref ref) {
    return routineOverview(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<RoutineOverviewSnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<RoutineOverviewSnapshot>>(
        value,
      ),
    );
  }
}

String _$routineOverviewHash() => r'42c292bf747a6d419a6e5909779a44aeb67c8f01';

/// Effective [ThemePreference] combining instant local [ThemeMode] state.

@ProviderFor(activeThemePreference)
final activeThemePreferenceProvider = ActiveThemePreferenceProvider._();

/// Effective [ThemePreference] combining instant local [ThemeMode] state.

final class ActiveThemePreferenceProvider
    extends
        $FunctionalProvider<ThemePreference, ThemePreference, ThemePreference>
    with $Provider<ThemePreference> {
  /// Effective [ThemePreference] combining instant local [ThemeMode] state.
  ActiveThemePreferenceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeThemePreferenceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeThemePreferenceHash();

  @$internal
  @override
  $ProviderElement<ThemePreference> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ThemePreference create(Ref ref) {
    return activeThemePreference(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemePreference value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemePreference>(value),
    );
  }
}

String _$activeThemePreferenceHash() =>
    r'7cc3e984d6f7ec68347cc3076d92b51d529a631e';

/// Reactive revamp countdown, planning-week, and nudge preferences derived from
/// `profiles`.

@ProviderFor(currentNudgeSettings)
final currentNudgeSettingsProvider = CurrentNudgeSettingsProvider._();

/// Reactive revamp countdown, planning-week, and nudge preferences derived from
/// `profiles`.

final class CurrentNudgeSettingsProvider
    extends $FunctionalProvider<NudgeSettings, NudgeSettings, NudgeSettings>
    with $Provider<NudgeSettings> {
  /// Reactive revamp countdown, planning-week, and nudge preferences derived from
  /// `profiles`.
  CurrentNudgeSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentNudgeSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentNudgeSettingsHash();

  @$internal
  @override
  $ProviderElement<NudgeSettings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NudgeSettings create(Ref ref) {
    return currentNudgeSettings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NudgeSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NudgeSettings>(value),
    );
  }
}

String _$currentNudgeSettingsHash() =>
    r'16fe3391e52ff7b931c3b79a6ec3223853cd926a';

/// Coordinates local-first Settings mutations (profile display name, theme
/// preference, and label create / rename / recolour / delete).

@ProviderFor(SettingsActionsController)
final settingsActionsControllerProvider = SettingsActionsControllerProvider._();

/// Coordinates local-first Settings mutations (profile display name, theme
/// preference, and label create / rename / recolour / delete).
final class SettingsActionsControllerProvider
    extends $NotifierProvider<SettingsActionsController, void> {
  /// Coordinates local-first Settings mutations (profile display name, theme
  /// preference, and label create / rename / recolour / delete).
  SettingsActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsActionsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsActionsControllerHash();

  @$internal
  @override
  SettingsActionsController create() => SettingsActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$settingsActionsControllerHash() =>
    r'7e249374e64368e7326e39eaf91f451d854870c7';

/// Coordinates local-first Settings mutations (profile display name, theme
/// preference, and label create / rename / recolour / delete).

abstract class _$SettingsActionsController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
