// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Persistence store for the "Share usage data" Settings toggle.
/// Override in tests with [InMemoryAnalyticsConsentStore].

@ProviderFor(analyticsConsentStore)
final analyticsConsentStoreProvider = AnalyticsConsentStoreProvider._();

/// Persistence store for the "Share usage data" Settings toggle.
/// Override in tests with [InMemoryAnalyticsConsentStore].

final class AnalyticsConsentStoreProvider
    extends
        $FunctionalProvider<
          AnalyticsConsentStore,
          AnalyticsConsentStore,
          AnalyticsConsentStore
        >
    with $Provider<AnalyticsConsentStore> {
  /// Persistence store for the "Share usage data" Settings toggle.
  /// Override in tests with [InMemoryAnalyticsConsentStore].
  AnalyticsConsentStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsConsentStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsConsentStoreHash();

  @$internal
  @override
  $ProviderElement<AnalyticsConsentStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AnalyticsConsentStore create(Ref ref) {
    return analyticsConsentStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsConsentStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsConsentStore>(value),
    );
  }
}

String _$analyticsConsentStoreHash() =>
    r'b10b3bd26bb8c0f61ea7ab41138a5212a4cd3e55';

/// Reactive state of the Settings "Share usage data" toggle.
///
/// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
/// until hydrated from [analyticsConsentStoreProvider].

@ProviderFor(AnalyticsConsentController)
final analyticsConsentControllerProvider =
    AnalyticsConsentControllerProvider._();

/// Reactive state of the Settings "Share usage data" toggle.
///
/// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
/// until hydrated from [analyticsConsentStoreProvider].
final class AnalyticsConsentControllerProvider
    extends $NotifierProvider<AnalyticsConsentController, bool> {
  /// Reactive state of the Settings "Share usage data" toggle.
  ///
  /// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
  /// until hydrated from [analyticsConsentStoreProvider].
  AnalyticsConsentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsConsentControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsConsentControllerHash();

  @$internal
  @override
  AnalyticsConsentController create() => AnalyticsConsentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$analyticsConsentControllerHash() =>
    r'4a7ac00cdbbeb1b94fdb30570c0d89df3fe8b8f1';

/// Reactive state of the Settings "Share usage data" toggle.
///
/// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
/// until hydrated from [analyticsConsentStoreProvider].

abstract class _$AnalyticsConsentController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provides the active [PlanBAnalytics] sink.
///
/// Uses [PostHogPlanBAnalytics] whenever `POSTHOG_KEY` is configured via
/// `--dart-define-from-file`; otherwise returns [NoOpPlanBAnalytics].

@ProviderFor(planBAnalytics)
final planBAnalyticsProvider = PlanBAnalyticsProvider._();

/// Provides the active [PlanBAnalytics] sink.
///
/// Uses [PostHogPlanBAnalytics] whenever `POSTHOG_KEY` is configured via
/// `--dart-define-from-file`; otherwise returns [NoOpPlanBAnalytics].

final class PlanBAnalyticsProvider
    extends $FunctionalProvider<PlanBAnalytics, PlanBAnalytics, PlanBAnalytics>
    with $Provider<PlanBAnalytics> {
  /// Provides the active [PlanBAnalytics] sink.
  ///
  /// Uses [PostHogPlanBAnalytics] whenever `POSTHOG_KEY` is configured via
  /// `--dart-define-from-file`; otherwise returns [NoOpPlanBAnalytics].
  PlanBAnalyticsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'planBAnalyticsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$planBAnalyticsHash();

  @$internal
  @override
  $ProviderElement<PlanBAnalytics> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlanBAnalytics create(Ref ref) {
    return planBAnalytics(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlanBAnalytics value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlanBAnalytics>(value),
    );
  }
}

String _$planBAnalyticsHash() => r'36d6a438ccb5e93cbfc7a6b8da5d58057a84e33d';
