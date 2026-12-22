// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dump_revamp_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app runs on web (overridable in tests). Web has no local
/// notifications, so the evening dump prompt shows in-app instead.

@ProviderFor(isWebPlatform)
final isWebPlatformProvider = IsWebPlatformProvider._();

/// Whether the app runs on web (overridable in tests). Web has no local
/// notifications, so the evening dump prompt shows in-app instead.

final class IsWebPlatformProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the app runs on web (overridable in tests). Web has no local
  /// notifications, so the evening dump prompt shows in-app instead.
  IsWebPlatformProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isWebPlatformProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isWebPlatformHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isWebPlatform(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isWebPlatformHash() => r'9777026ee4ecf9f5fdaa44e667923ef176c7da8c';

@ProviderFor(dumpPromptStore)
final dumpPromptStoreProvider = DumpPromptStoreProvider._();

final class DumpPromptStoreProvider
    extends
        $FunctionalProvider<DumpPromptStore, DumpPromptStore, DumpPromptStore>
    with $Provider<DumpPromptStore> {
  DumpPromptStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpPromptStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpPromptStoreHash();

  @$internal
  @override
  $ProviderElement<DumpPromptStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DumpPromptStore create(Ref ref) {
    return dumpPromptStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DumpPromptStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DumpPromptStore>(value),
    );
  }
}

String _$dumpPromptStoreHash() => r'4b3037699015341c490a973e1e63cc61a03a60a5';

/// "Later" on the review card and "Not tonight" on the evening dump card.

@ProviderFor(DumpPromptPrefs)
final dumpPromptPrefsProvider = DumpPromptPrefsProvider._();

/// "Later" on the review card and "Not tonight" on the evening dump card.
final class DumpPromptPrefsProvider
    extends $AsyncNotifierProvider<DumpPromptPrefs, DumpPromptDates> {
  /// "Later" on the review card and "Not tonight" on the evening dump card.
  DumpPromptPrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpPromptPrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpPromptPrefsHash();

  @$internal
  @override
  DumpPromptPrefs create() => DumpPromptPrefs();
}

String _$dumpPromptPrefsHash() => r'3e84153c0281abe00cfa93f60b244c0f557f0f59';

/// "Later" on the review card and "Not tonight" on the evening dump card.

abstract class _$DumpPromptPrefs extends $AsyncNotifier<DumpPromptDates> {
  FutureOr<DumpPromptDates> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DumpPromptDates>, DumpPromptDates>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DumpPromptDates>, DumpPromptDates>,
              AsyncValue<DumpPromptDates>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Past four weeks plus today and tomorrow: history for duration estimates
/// and today's free slots (tomorrow covers midnight-crossing tasks).

@ProviderFor(dumpReviewTasks)
final dumpReviewTasksProvider = DumpReviewTasksProvider._();

/// Past four weeks plus today and tomorrow: history for duration estimates
/// and today's free slots (tomorrow covers midnight-crossing tasks).

final class DumpReviewTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Past four weeks plus today and tomorrow: history for duration estimates
  /// and today's free slots (tomorrow covers midnight-crossing tasks).
  DumpReviewTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpReviewTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpReviewTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<DayTask>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DayTask>> create(Ref ref) {
    return dumpReviewTasks(ref);
  }
}

String _$dumpReviewTasksHash() => r'efba661a929fc0dfadbb3ea201d16eb2c5afa0ba';

@ProviderFor(dumpReviewCheckins)
final dumpReviewCheckinsProvider = DumpReviewCheckinsProvider._();

final class DumpReviewCheckinsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TaskCheckinModel>>,
          List<TaskCheckinModel>,
          Stream<List<TaskCheckinModel>>
        >
    with
        $FutureModifier<List<TaskCheckinModel>>,
        $StreamProvider<List<TaskCheckinModel>> {
  DumpReviewCheckinsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpReviewCheckinsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpReviewCheckinsHash();

  @$internal
  @override
  $StreamProviderElement<List<TaskCheckinModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TaskCheckinModel>> create(Ref ref) {
    return dumpReviewCheckins(ref);
  }
}

String _$dumpReviewCheckinsHash() =>
    r'3582ebddb08968335dcd4132210d80a72d40620e';

/// Calculated review summary for [scope], or `null` while loading.

@ProviderFor(dumpReviewSummary)
final dumpReviewSummaryProvider = DumpReviewSummaryFamily._();

/// Calculated review summary for [scope], or `null` while loading.

final class DumpReviewSummaryProvider
    extends
        $FunctionalProvider<
          DumpReviewSummary?,
          DumpReviewSummary?,
          DumpReviewSummary?
        >
    with $Provider<DumpReviewSummary?> {
  /// Calculated review summary for [scope], or `null` while loading.
  DumpReviewSummaryProvider._({
    required DumpReviewSummaryFamily super.from,
    required DumpReviewScope super.argument,
  }) : super(
         retry: null,
         name: r'dumpReviewSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dumpReviewSummaryHash();

  @override
  String toString() {
    return r'dumpReviewSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<DumpReviewSummary?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DumpReviewSummary? create(Ref ref) {
    final argument = this.argument as DumpReviewScope;
    return dumpReviewSummary(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DumpReviewSummary? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DumpReviewSummary?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DumpReviewSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dumpReviewSummaryHash() => r'ab1bd973578b2a806476a1a5b55efd670cc7759a';

/// Calculated review summary for [scope], or `null` while loading.

final class DumpReviewSummaryFamily extends $Family
    with $FunctionalFamilyOverride<DumpReviewSummary?, DumpReviewScope> {
  DumpReviewSummaryFamily._()
    : super(
        retry: null,
        name: r'dumpReviewSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Calculated review summary for [scope], or `null` while loading.

  DumpReviewSummaryProvider call(DumpReviewScope scope) =>
      DumpReviewSummaryProvider._(argument: scope, from: this);

  @override
  String toString() => r'dumpReviewSummaryProvider';
}

/// Whether the review card shows: tasks are waiting and "Later" wasn't
/// tapped today.

@ProviderFor(dumpReviewCardVisible)
final dumpReviewCardVisibleProvider = DumpReviewCardVisibleProvider._();

/// Whether the review card shows: tasks are waiting and "Later" wasn't
/// tapped today.

final class DumpReviewCardVisibleProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the review card shows: tasks are waiting and "Later" wasn't
  /// tapped today.
  DumpReviewCardVisibleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dumpReviewCardVisibleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dumpReviewCardVisibleHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return dumpReviewCardVisible(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$dumpReviewCardVisibleHash() =>
    r'2447ef994d52304c1404eebc2bc6c8f3687c0e05';

/// Whether the user's sleep task is found by its onboarding flag (Q37).

@ProviderFor(sleepFlagInUse)
final sleepFlagInUseProvider = SleepFlagInUseProvider._();

/// Whether the user's sleep task is found by its onboarding flag (Q37).

final class SleepFlagInUseProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether the user's sleep task is found by its onboarding flag (Q37).
  SleepFlagInUseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepFlagInUseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepFlagInUseHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return sleepFlagInUse(ref);
  }
}

String _$sleepFlagInUseHash() => r'04c1322935dd628245d287234c6c46af939a02ee';

/// Tonight's evening dump prompt (or the next one), from today's and
/// tomorrow's sleep tasks.

@ProviderFor(upcomingEveningDumpPrompt)
final upcomingEveningDumpPromptProvider = UpcomingEveningDumpPromptProvider._();

/// Tonight's evening dump prompt (or the next one), from today's and
/// tomorrow's sleep tasks.

final class UpcomingEveningDumpPromptProvider
    extends
        $FunctionalProvider<
          EveningDumpPrompt?,
          EveningDumpPrompt?,
          EveningDumpPrompt?
        >
    with $Provider<EveningDumpPrompt?> {
  /// Tonight's evening dump prompt (or the next one), from today's and
  /// tomorrow's sleep tasks.
  UpcomingEveningDumpPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingEveningDumpPromptProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingEveningDumpPromptHash();

  @$internal
  @override
  $ProviderElement<EveningDumpPrompt?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EveningDumpPrompt? create(Ref ref) {
    return upcomingEveningDumpPrompt(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EveningDumpPrompt? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EveningDumpPrompt?>(value),
    );
  }
}

String _$upcomingEveningDumpPromptHash() =>
    r'3bb71f324ae01664599fbcfbdf9a17c08fe8fc59';

/// Whether Task Dump shows the evening dump card.
///
/// Shown when opened from the evening notification ([fromNotification]). On
/// web, which has no local notification, it also shows while the app is open
/// during the prompt window (30 min before Sleep until Sleep starts).

@ProviderFor(eveningDumpCardVisible)
final eveningDumpCardVisibleProvider = EveningDumpCardVisibleFamily._();

/// Whether Task Dump shows the evening dump card.
///
/// Shown when opened from the evening notification ([fromNotification]). On
/// web, which has no local notification, it also shows while the app is open
/// during the prompt window (30 min before Sleep until Sleep starts).

final class EveningDumpCardVisibleProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Task Dump shows the evening dump card.
  ///
  /// Shown when opened from the evening notification ([fromNotification]). On
  /// web, which has no local notification, it also shows while the app is open
  /// during the prompt window (30 min before Sleep until Sleep starts).
  EveningDumpCardVisibleProvider._({
    required EveningDumpCardVisibleFamily super.from,
    required bool super.argument,
  }) : super(
         retry: null,
         name: r'eveningDumpCardVisibleProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$eveningDumpCardVisibleHash();

  @override
  String toString() {
    return r'eveningDumpCardVisibleProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as bool;
    return eveningDumpCardVisible(ref, fromNotification: argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EveningDumpCardVisibleProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$eveningDumpCardVisibleHash() =>
    r'4c1b4ea4bd5262e26b65653527dc1daa2bbe6d81';

/// Whether Task Dump shows the evening dump card.
///
/// Shown when opened from the evening notification ([fromNotification]). On
/// web, which has no local notification, it also shows while the app is open
/// during the prompt window (30 min before Sleep until Sleep starts).

final class EveningDumpCardVisibleFamily extends $Family
    with $FunctionalFamilyOverride<bool, bool> {
  EveningDumpCardVisibleFamily._()
    : super(
        retry: null,
        name: r'eveningDumpCardVisibleProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether Task Dump shows the evening dump card.
  ///
  /// Shown when opened from the evening notification ([fromNotification]). On
  /// web, which has no local notification, it also shows while the app is open
  /// during the prompt window (30 min before Sleep until Sleep starts).

  EveningDumpCardVisibleProvider call({required bool fromNotification}) =>
      EveningDumpCardVisibleProvider._(argument: fromNotification, from: this);

  @override
  String toString() => r'eveningDumpCardVisibleProvider';
}
