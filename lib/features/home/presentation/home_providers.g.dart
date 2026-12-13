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
