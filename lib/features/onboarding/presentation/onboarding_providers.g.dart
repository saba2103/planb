// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the platform device IANA time zone resolver (overrideable in tests).

@ProviderFor(deviceTimeZoneResolver)
final deviceTimeZoneResolverProvider = DeviceTimeZoneResolverProvider._();

/// Provides the platform device IANA time zone resolver (overrideable in tests).

final class DeviceTimeZoneResolverProvider
    extends
        $FunctionalProvider<
          DeviceTimeZoneResolver,
          DeviceTimeZoneResolver,
          DeviceTimeZoneResolver
        >
    with $Provider<DeviceTimeZoneResolver> {
  /// Provides the platform device IANA time zone resolver (overrideable in tests).
  DeviceTimeZoneResolverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceTimeZoneResolverProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceTimeZoneResolverHash();

  @$internal
  @override
  $ProviderElement<DeviceTimeZoneResolver> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DeviceTimeZoneResolver create(Ref ref) {
    return deviceTimeZoneResolver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceTimeZoneResolver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceTimeZoneResolver>(value),
    );
  }
}

String _$deviceTimeZoneResolverHash() =>
    r'ac697cc2c91393812edd5ea83d22cf11eb29d0b4';

/// Provides the notification permission hook invoked right after Step 7
/// (Routine). P08b overrides/replaces this with `flutter_local_notifications`.
// TODO(P08b): Wire P08b's NotificationPermissionRequester implementation here.

@ProviderFor(notificationPermissionRequester)
final notificationPermissionRequesterProvider =
    NotificationPermissionRequesterProvider._();

/// Provides the notification permission hook invoked right after Step 7
/// (Routine). P08b overrides/replaces this with `flutter_local_notifications`.
// TODO(P08b): Wire P08b's NotificationPermissionRequester implementation here.

final class NotificationPermissionRequesterProvider
    extends
        $FunctionalProvider<
          NotificationPermissionRequester,
          NotificationPermissionRequester,
          NotificationPermissionRequester
        >
    with $Provider<NotificationPermissionRequester> {
  /// Provides the notification permission hook invoked right after Step 7
  /// (Routine). P08b overrides/replaces this with `flutter_local_notifications`.
  // TODO(P08b): Wire P08b's NotificationPermissionRequester implementation here.
  NotificationPermissionRequesterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionRequesterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionRequesterHash();

  @$internal
  @override
  $ProviderElement<NotificationPermissionRequester> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationPermissionRequester create(Ref ref) {
    return notificationPermissionRequester(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationPermissionRequester value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationPermissionRequester>(
        value,
      ),
    );
  }
}

String _$notificationPermissionRequesterHash() =>
    r'55f0a986fc341df6168bc5d467e39568b90fe42a';

/// State controller managing resumable onboarding state, Step 1 profile
/// identity save, Step 7 -> Step 8 notification permission prompt hook, and
/// Step 8 atomic database commit.

@ProviderFor(OnboardingController)
final onboardingControllerProvider = OnboardingControllerProvider._();

/// State controller managing resumable onboarding state, Step 1 profile
/// identity save, Step 7 -> Step 8 notification permission prompt hook, and
/// Step 8 atomic database commit.
final class OnboardingControllerProvider
    extends $NotifierProvider<OnboardingController, OnboardingUiState> {
  /// State controller managing resumable onboarding state, Step 1 profile
  /// identity save, Step 7 -> Step 8 notification permission prompt hook, and
  /// Step 8 atomic database commit.
  OnboardingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingControllerHash();

  @$internal
  @override
  OnboardingController create() => OnboardingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingUiState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingUiState>(value),
    );
  }
}

String _$onboardingControllerHash() =>
    r'd2afef3c378f647f77311da5f734fef1e8bd2eea';

/// State controller managing resumable onboarding state, Step 1 profile
/// identity save, Step 7 -> Step 8 notification permission prompt hook, and
/// Step 8 atomic database commit.

abstract class _$OnboardingController extends $Notifier<OnboardingUiState> {
  OnboardingUiState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OnboardingUiState, OnboardingUiState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OnboardingUiState, OnboardingUiState>,
              OnboardingUiState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Live computed Step 8 summary backed by P04's [DayBudget] and
/// [RecurrenceEngine].

@ProviderFor(onboardingSummary)
final onboardingSummaryProvider = OnboardingSummaryProvider._();

/// Live computed Step 8 summary backed by P04's [DayBudget] and
/// [RecurrenceEngine].

final class OnboardingSummaryProvider
    extends
        $FunctionalProvider<
          OnboardingSummary,
          OnboardingSummary,
          OnboardingSummary
        >
    with $Provider<OnboardingSummary> {
  /// Live computed Step 8 summary backed by P04's [DayBudget] and
  /// [RecurrenceEngine].
  OnboardingSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingSummaryHash();

  @$internal
  @override
  $ProviderElement<OnboardingSummary> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnboardingSummary create(Ref ref) {
    return onboardingSummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingSummary value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingSummary>(value),
    );
  }
}

String _$onboardingSummaryHash() => r'44702012bf2a83c31efdbb0d2de0e7bde2038e06';
