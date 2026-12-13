// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the active [PlanBAnalytics] sink.
///
/// Defaults to [NoOpPlanBAnalytics] until P10b wires PostHog.

@ProviderFor(planBAnalytics)
final planBAnalyticsProvider = PlanBAnalyticsProvider._();

/// Provides the active [PlanBAnalytics] sink.
///
/// Defaults to [NoOpPlanBAnalytics] until P10b wires PostHog.

final class PlanBAnalyticsProvider
    extends $FunctionalProvider<PlanBAnalytics, PlanBAnalytics, PlanBAnalytics>
    with $Provider<PlanBAnalytics> {
  /// Provides the active [PlanBAnalytics] sink.
  ///
  /// Defaults to [NoOpPlanBAnalytics] until P10b wires PostHog.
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

String _$planBAnalyticsHash() => r'51c32e0cd7ba0bd84bc560a69b805fd7495d4c40';
