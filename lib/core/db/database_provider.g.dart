// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Singleton manager owning the local PowerSync SQLite database lifecycle.

@ProviderFor(planBDatabaseManager)
final planBDatabaseManagerProvider = PlanBDatabaseManagerProvider._();

/// Singleton manager owning the local PowerSync SQLite database lifecycle.

final class PlanBDatabaseManagerProvider
    extends
        $FunctionalProvider<
          PlanBDatabaseManager,
          PlanBDatabaseManager,
          PlanBDatabaseManager
        >
    with $Provider<PlanBDatabaseManager> {
  /// Singleton manager owning the local PowerSync SQLite database lifecycle.
  PlanBDatabaseManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planBDatabaseManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planBDatabaseManagerHash();

  @$internal
  @override
  $ProviderElement<PlanBDatabaseManager> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlanBDatabaseManager create(Ref ref) {
    return planBDatabaseManager(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanBDatabaseManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanBDatabaseManager>(value),
    );
  }
}

String _$planBDatabaseManagerHash() =>
    r'a9e4f361bc064e87df7a95733b9831b3b6e9d9d9';

/// Exposes the currently open [PowerSyncDatabase] (or `null` when signed out
/// or before database initialization completes).
///
/// Overridable in tests with an isolated local SQLite [PowerSyncDatabase].

@ProviderFor(ActivePowerSyncDatabase)
final activePowerSyncDatabaseProvider = ActivePowerSyncDatabaseProvider._();

/// Exposes the currently open [PowerSyncDatabase] (or `null` when signed out
/// or before database initialization completes).
///
/// Overridable in tests with an isolated local SQLite [PowerSyncDatabase].
final class ActivePowerSyncDatabaseProvider
    extends $NotifierProvider<ActivePowerSyncDatabase, PowerSyncDatabase?> {
  /// Exposes the currently open [PowerSyncDatabase] (or `null` when signed out
  /// or before database initialization completes).
  ///
  /// Overridable in tests with an isolated local SQLite [PowerSyncDatabase].
  ActivePowerSyncDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activePowerSyncDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activePowerSyncDatabaseHash();

  @$internal
  @override
  ActivePowerSyncDatabase create() => ActivePowerSyncDatabase();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PowerSyncDatabase? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PowerSyncDatabase?>(value),
    );
  }
}

String _$activePowerSyncDatabaseHash() =>
    r'eb6c05ba38babc65318cb7155f4a6e67a949b13d';

/// Exposes the currently open [PowerSyncDatabase] (or `null` when signed out
/// or before database initialization completes).
///
/// Overridable in tests with an isolated local SQLite [PowerSyncDatabase].

abstract class _$ActivePowerSyncDatabase extends $Notifier<PowerSyncDatabase?> {
  PowerSyncDatabase? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PowerSyncDatabase?, PowerSyncDatabase?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PowerSyncDatabase?, PowerSyncDatabase?>,
              PowerSyncDatabase?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Live stream of PlanB's sync status snapshot (connected, syncing, offline,
/// error).

@ProviderFor(syncStatus)
final syncStatusProvider = SyncStatusProvider._();

/// Live stream of PlanB's sync status snapshot (connected, syncing, offline,
/// error).

final class SyncStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncStatusSnapshot>,
          SyncStatusSnapshot,
          Stream<SyncStatusSnapshot>
        >
    with
        $FutureModifier<SyncStatusSnapshot>,
        $StreamProvider<SyncStatusSnapshot> {
  /// Live stream of PlanB's sync status snapshot (connected, syncing, offline,
  /// error).
  SyncStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStatusHash();

  @$internal
  @override
  $StreamProviderElement<SyncStatusSnapshot> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SyncStatusSnapshot> create(Ref ref) {
    return syncStatus(ref);
  }
}

String _$syncStatusHash() => r'a84c54d1561294b545faee01ba0f43aa3d018dde';

/// Sync indicator state shown in the TitleBar avatar area.
///
/// Returns `null` when no user database is active (e.g. signed out or isolated
/// widget/golden tests without a session), and returns the live
/// [SyncIndicatorState] whenever a user is signed in.

@ProviderFor(titleBarSyncIndicator)
final titleBarSyncIndicatorProvider = TitleBarSyncIndicatorProvider._();

/// Sync indicator state shown in the TitleBar avatar area.
///
/// Returns `null` when no user database is active (e.g. signed out or isolated
/// widget/golden tests without a session), and returns the live
/// [SyncIndicatorState] whenever a user is signed in.

final class TitleBarSyncIndicatorProvider
    extends
        $FunctionalProvider<
          SyncIndicatorState?,
          SyncIndicatorState?,
          SyncIndicatorState?
        >
    with $Provider<SyncIndicatorState?> {
  /// Sync indicator state shown in the TitleBar avatar area.
  ///
  /// Returns `null` when no user database is active (e.g. signed out or isolated
  /// widget/golden tests without a session), and returns the live
  /// [SyncIndicatorState] whenever a user is signed in.
  TitleBarSyncIndicatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'titleBarSyncIndicatorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$titleBarSyncIndicatorHash();

  @$internal
  @override
  $ProviderElement<SyncIndicatorState?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SyncIndicatorState? create(Ref ref) {
    return titleBarSyncIndicator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncIndicatorState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncIndicatorState?>(value),
    );
  }
}

String _$titleBarSyncIndicatorHash() =>
    r'4a2a98c12d9209e5653a463258b9856217dedf18';
