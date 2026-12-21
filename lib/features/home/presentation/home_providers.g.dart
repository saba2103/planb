// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Controls whether Home's live countdown ticker and minute clock timers run.
///
/// Always `true` in production; tests calling `pumpAndSettle()` can override
/// this to `false` for deterministic settled layouts.

@ProviderFor(homeLiveTickerEnabled)
final homeLiveTickerEnabledProvider = HomeLiveTickerEnabledProvider._();

/// Controls whether Home's live countdown ticker and minute clock timers run.
///
/// Always `true` in production; tests calling `pumpAndSettle()` can override
/// this to `false` for deterministic settled layouts.

final class HomeLiveTickerEnabledProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Controls whether Home's live countdown ticker and minute clock timers run.
  ///
  /// Always `true` in production; tests calling `pumpAndSettle()` can override
  /// this to `false` for deterministic settled layouts.
  HomeLiveTickerEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeLiveTickerEnabledProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeLiveTickerEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return homeLiveTickerEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$homeLiveTickerEnabledHash() =>
    r'c93b1bb734a698c1054f735b8ec445f6d67e1924';

/// Current user's [DayPolicy] derived from their synced profile (or UTC
/// fallback before sign-in / profile sync).

@ProviderFor(homeDayPolicy)
final homeDayPolicyProvider = HomeDayPolicyProvider._();

/// Current user's [DayPolicy] derived from their synced profile (or UTC
/// fallback before sign-in / profile sync).

final class HomeDayPolicyProvider
    extends $FunctionalProvider<DayPolicy, DayPolicy, DayPolicy>
    with $Provider<DayPolicy> {
  /// Current user's [DayPolicy] derived from their synced profile (or UTC
  /// fallback before sign-in / profile sync).
  HomeDayPolicyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDayPolicyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDayPolicyHash();

  @$internal
  @override
  $ProviderElement<DayPolicy> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DayPolicy create(Ref ref) {
    return homeDayPolicy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DayPolicy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DayPolicy>(value),
    );
  }
}

String _$homeDayPolicyHash() => r'85f68645ef92eade380218d1f2133bd19e6655bc';

/// Tracks today's calendar date and current minute of day, advancing on minute
/// boundaries and immediately when local midnight passes.

@ProviderFor(HomeClock)
final homeClockProvider = HomeClockProvider._();

/// Tracks today's calendar date and current minute of day, advancing on minute
/// boundaries and immediately when local midnight passes.
final class HomeClockProvider
    extends $NotifierProvider<HomeClock, HomeClockSnapshot> {
  /// Tracks today's calendar date and current minute of day, advancing on minute
  /// boundaries and immediately when local midnight passes.
  HomeClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeClockProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeClockHash();

  @$internal
  @override
  HomeClock create() => HomeClock();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeClockSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeClockSnapshot>(value),
    );
  }
}

String _$homeClockHash() => r'b27895224c746d58488e6d405c357678299b6495';

/// Tracks today's calendar date and current minute of day, advancing on minute
/// boundaries and immediately when local midnight passes.

abstract class _$HomeClock extends $Notifier<HomeClockSnapshot> {
  HomeClockSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HomeClockSnapshot, HomeClockSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HomeClockSnapshot, HomeClockSnapshot>,
              HomeClockSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Watches resolved [DayTask] occurrences for `[today, tomorrow]` so both
/// today's schedule and tonight's midnight-crossing `countsTomorrow` tasks
/// stay live from local PowerSync SQLite.

@ProviderFor(homeDayTasks)
final homeDayTasksProvider = HomeDayTasksProvider._();

/// Watches resolved [DayTask] occurrences for `[today, tomorrow]` so both
/// today's schedule and tonight's midnight-crossing `countsTomorrow` tasks
/// stay live from local PowerSync SQLite.

final class HomeDayTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Watches resolved [DayTask] occurrences for `[today, tomorrow]` so both
  /// today's schedule and tonight's midnight-crossing `countsTomorrow` tasks
  /// stay live from local PowerSync SQLite.
  HomeDayTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDayTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDayTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<DayTask>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DayTask>> create(Ref ref) {
    return homeDayTasks(ref);
  }
}

String _$homeDayTasksHash() => r'9ac0ab079d54a9b41a5430c77f30e001f68f4db3';

/// Watches the count of active (non-cleared, non-deleted) dump tasks for the
/// donut's "Available" state (`"N in Task Dump"`).

@ProviderFor(activeDumpTaskCount)
final activeDumpTaskCountProvider = ActiveDumpTaskCountProvider._();

/// Watches the count of active (non-cleared, non-deleted) dump tasks for the
/// donut's "Available" state (`"N in Task Dump"`).

final class ActiveDumpTaskCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Watches the count of active (non-cleared, non-deleted) dump tasks for the
  /// donut's "Available" state (`"N in Task Dump"`).
  ActiveDumpTaskCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeDumpTaskCountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeDumpTaskCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return activeDumpTaskCount(ref);
  }
}

String _$activeDumpTaskCountHash() =>
    r'c5cd07e2ee713f4c48125b877306dc4052f492ee';

/// Complete reactive [HomeDaySnapshot] for today.

@ProviderFor(homeDaySnapshot)
final homeDaySnapshotProvider = HomeDaySnapshotProvider._();

/// Complete reactive [HomeDaySnapshot] for today.

final class HomeDaySnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<HomeDaySnapshot>,
          AsyncValue<HomeDaySnapshot>,
          AsyncValue<HomeDaySnapshot>
        >
    with $Provider<AsyncValue<HomeDaySnapshot>> {
  /// Complete reactive [HomeDaySnapshot] for today.
  HomeDaySnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDaySnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDaySnapshotHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<HomeDaySnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<HomeDaySnapshot> create(Ref ref) {
    return homeDaySnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<HomeDaySnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<HomeDaySnapshot>>(value),
    );
  }
}

String _$homeDaySnapshotHash() => r'c6e984e7fdb007e69da91bfd72db4d34995e3634';

/// Manages interactive selection state of Home's "TODAY" donut chart.

@ProviderFor(HomeDonutSelectionController)
final homeDonutSelectionControllerProvider =
    HomeDonutSelectionControllerProvider._();

/// Manages interactive selection state of Home's "TODAY" donut chart.
final class HomeDonutSelectionControllerProvider
    extends
        $NotifierProvider<HomeDonutSelectionController, HomeDonutSelection> {
  /// Manages interactive selection state of Home's "TODAY" donut chart.
  HomeDonutSelectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDonutSelectionControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDonutSelectionControllerHash();

  @$internal
  @override
  HomeDonutSelectionController create() => HomeDonutSelectionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeDonutSelection value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeDonutSelection>(value),
    );
  }
}

String _$homeDonutSelectionControllerHash() =>
    r'af7b38dfbfd324e6c2644e9d4751e5cbab3527f3';

/// Manages interactive selection state of Home's "TODAY" donut chart.

abstract class _$HomeDonutSelectionController
    extends $Notifier<HomeDonutSelection> {
  HomeDonutSelection build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HomeDonutSelection, HomeDonutSelection>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HomeDonutSelection, HomeDonutSelection>,
              HomeDonutSelection,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// On-device [FreshStartStore] persisting seen week/month fresh-start periods.

@ProviderFor(freshStartStore)
final freshStartStoreProvider = FreshStartStoreProvider._();

/// On-device [FreshStartStore] persisting seen week/month fresh-start periods.

final class FreshStartStoreProvider
    extends
        $FunctionalProvider<FreshStartStore, FreshStartStore, FreshStartStore>
    with $Provider<FreshStartStore> {
  /// On-device [FreshStartStore] persisting seen week/month fresh-start periods.
  FreshStartStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freshStartStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freshStartStoreHash();

  @$internal
  @override
  $ProviderElement<FreshStartStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FreshStartStore create(Ref ref) {
    return freshStartStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FreshStartStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FreshStartStore>(value),
    );
  }
}

String _$freshStartStoreHash() => r'8530c06387484f5b450762968ce13de0d91ee833';

/// Reactive seen fresh-start period keys loaded from [freshStartStoreProvider].

@ProviderFor(FreshStartSeenPeriods)
final freshStartSeenPeriodsProvider = FreshStartSeenPeriodsProvider._();

/// Reactive seen fresh-start period keys loaded from [freshStartStoreProvider].
final class FreshStartSeenPeriodsProvider
    extends $AsyncNotifierProvider<FreshStartSeenPeriods, Set<String>> {
  /// Reactive seen fresh-start period keys loaded from [freshStartStoreProvider].
  FreshStartSeenPeriodsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'freshStartSeenPeriodsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$freshStartSeenPeriodsHash();

  @$internal
  @override
  FreshStartSeenPeriods create() => FreshStartSeenPeriods();
}

String _$freshStartSeenPeriodsHash() =>
    r'83911b1585df3761ba080bda8582ff0fcf9247f6';

/// Reactive seen fresh-start period keys loaded from [freshStartStoreProvider].

abstract class _$FreshStartSeenPeriods extends $AsyncNotifier<Set<String>> {
  FutureOr<Set<String>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Set<String>>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Set<String>>, Set<String>>,
              AsyncValue<Set<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Session-only set of dismissed past-task check-in target keys.
///
/// Dismissing a check-in card writes nothing to SQLite — the task still has no
/// check-in and still counts as completed.

@ProviderFor(HomeDismissedCheckinKeys)
final homeDismissedCheckinKeysProvider = HomeDismissedCheckinKeysProvider._();

/// Session-only set of dismissed past-task check-in target keys.
///
/// Dismissing a check-in card writes nothing to SQLite — the task still has no
/// check-in and still counts as completed.
final class HomeDismissedCheckinKeysProvider
    extends $NotifierProvider<HomeDismissedCheckinKeys, Set<String>> {
  /// Session-only set of dismissed past-task check-in target keys.
  ///
  /// Dismissing a check-in card writes nothing to SQLite — the task still has no
  /// check-in and still counts as completed.
  HomeDismissedCheckinKeysProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDismissedCheckinKeysProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDismissedCheckinKeysHash();

  @$internal
  @override
  HomeDismissedCheckinKeys create() => HomeDismissedCheckinKeys();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$homeDismissedCheckinKeysHash() =>
    r'55315b45c001ded0402a4a3c4a5a359588ac1cd4';

/// Session-only set of dismissed past-task check-in target keys.
///
/// Dismissing a check-in card writes nothing to SQLite — the task still has no
/// check-in and still counts as completed.

abstract class _$HomeDismissedCheckinKeys extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Watches active check-ins for today from local PowerSync SQLite.

@ProviderFor(homeTodayCheckins)
final homeTodayCheckinsProvider = HomeTodayCheckinsProvider._();

/// Watches active check-ins for today from local PowerSync SQLite.

final class HomeTodayCheckinsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TaskCheckinModel>>,
          List<TaskCheckinModel>,
          Stream<List<TaskCheckinModel>>
        >
    with
        $FutureModifier<List<TaskCheckinModel>>,
        $StreamProvider<List<TaskCheckinModel>> {
  /// Watches active check-ins for today from local PowerSync SQLite.
  HomeTodayCheckinsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeTodayCheckinsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeTodayCheckinsHash();

  @$internal
  @override
  $StreamProviderElement<List<TaskCheckinModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TaskCheckinModel>> create(Ref ref) {
    return homeTodayCheckins(ref);
  }
}

String _$homeTodayCheckinsHash() => r'5910ad0e38fae0b2fd9c6af741447a4fc9a40afc';

/// Watches active (non-cleared, non-deleted) dump tasks for Fresh Start fit
/// evaluation.

@ProviderFor(homeActiveDumpTasks)
final homeActiveDumpTasksProvider = HomeActiveDumpTasksProvider._();

/// Watches active (non-cleared, non-deleted) dump tasks for Fresh Start fit
/// evaluation.

final class HomeActiveDumpTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DumpTaskModel>>,
          List<DumpTaskModel>,
          Stream<List<DumpTaskModel>>
        >
    with
        $FutureModifier<List<DumpTaskModel>>,
        $StreamProvider<List<DumpTaskModel>> {
  /// Watches active (non-cleared, non-deleted) dump tasks for Fresh Start fit
  /// evaluation.
  HomeActiveDumpTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeActiveDumpTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeActiveDumpTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<DumpTaskModel>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DumpTaskModel>> create(Ref ref) {
    return homeActiveDumpTasks(ref);
  }
}

String _$homeActiveDumpTasksHash() =>
    r'278e4ee97948e55e6af356d493a29801413fef1f';

/// Watches resolved tasks for the current planning week (plus the following
/// day for midnight-crossing spillover) for Fresh Start weekly free-time fit.

@ProviderFor(homeWeekTasks)
final homeWeekTasksProvider = HomeWeekTasksProvider._();

/// Watches resolved tasks for the current planning week (plus the following
/// day for midnight-crossing spillover) for Fresh Start weekly free-time fit.

final class HomeWeekTasksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayTask>>,
          List<DayTask>,
          Stream<List<DayTask>>
        >
    with $FutureModifier<List<DayTask>>, $StreamProvider<List<DayTask>> {
  /// Watches resolved tasks for the current planning week (plus the following
  /// day for midnight-crossing spillover) for Fresh Start weekly free-time fit.
  HomeWeekTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWeekTasksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWeekTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<DayTask>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<DayTask>> create(Ref ref) {
    return homeWeekTasks(ref);
  }
}

String _$homeWeekTasksHash() => r'6eec05161d07fb90cbd8871e689f1ad13347c773';

/// Complete reactive [HomeRevampSnapshot] combining today's schedule, R1
/// Countdown payoff, Slack note, Past task check-in, Fresh Start, and
/// Wind-down with strict priority order and 2-card cap.

@ProviderFor(homeRevampSnapshot)
final homeRevampSnapshotProvider = HomeRevampSnapshotProvider._();

/// Complete reactive [HomeRevampSnapshot] combining today's schedule, R1
/// Countdown payoff, Slack note, Past task check-in, Fresh Start, and
/// Wind-down with strict priority order and 2-card cap.

final class HomeRevampSnapshotProvider
    extends
        $FunctionalProvider<
          AsyncValue<HomeRevampSnapshot>,
          AsyncValue<HomeRevampSnapshot>,
          AsyncValue<HomeRevampSnapshot>
        >
    with $Provider<AsyncValue<HomeRevampSnapshot>> {
  /// Complete reactive [HomeRevampSnapshot] combining today's schedule, R1
  /// Countdown payoff, Slack note, Past task check-in, Fresh Start, and
  /// Wind-down with strict priority order and 2-card cap.
  HomeRevampSnapshotProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeRevampSnapshotProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeRevampSnapshotHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<HomeRevampSnapshot>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<HomeRevampSnapshot> create(Ref ref) {
    return homeRevampSnapshot(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<HomeRevampSnapshot> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<HomeRevampSnapshot>>(
        value,
      ),
    );
  }
}

String _$homeRevampSnapshotHash() =>
    r'cf2ebf48644904fb3ff57cce2abb4c2d6a1f791c';

/// Coordinates local-first SQLite mutations triggered by Home's R1 cards:
/// Slack one-tap shorten/move (with Undo, reusing [SeriesEditor] for repeating
/// tasks), Past task check-ins (with Undo), and Fresh Start dismissal.

@ProviderFor(HomeRevampActionsController)
final homeRevampActionsControllerProvider =
    HomeRevampActionsControllerProvider._();

/// Coordinates local-first SQLite mutations triggered by Home's R1 cards:
/// Slack one-tap shorten/move (with Undo, reusing [SeriesEditor] for repeating
/// tasks), Past task check-ins (with Undo), and Fresh Start dismissal.
final class HomeRevampActionsControllerProvider
    extends $NotifierProvider<HomeRevampActionsController, void> {
  /// Coordinates local-first SQLite mutations triggered by Home's R1 cards:
  /// Slack one-tap shorten/move (with Undo, reusing [SeriesEditor] for repeating
  /// tasks), Past task check-ins (with Undo), and Fresh Start dismissal.
  HomeRevampActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeRevampActionsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeRevampActionsControllerHash();

  @$internal
  @override
  HomeRevampActionsController create() => HomeRevampActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$homeRevampActionsControllerHash() =>
    r'8c17e63d473c71916a7a0ca98f619a235b40576d';

/// Coordinates local-first SQLite mutations triggered by Home's R1 cards:
/// Slack one-tap shorten/move (with Undo, reusing [SeriesEditor] for repeating
/// tasks), Past task check-ins (with Undo), and Fresh Start dismissal.

abstract class _$HomeRevampActionsController extends $Notifier<void> {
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
