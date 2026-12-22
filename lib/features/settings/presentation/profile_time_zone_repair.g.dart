// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_time_zone_repair.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Gives a profile stuck on the `UTC` default the device's time zone, once per
/// signed-in user per app run.
///
/// PlanB has no time zone setting, so a stored `UTC` only ever means "not
/// detected". Any other valid zone is kept, even if the device is elsewhere.
// PRODUCT-QUESTION: should the profile's zone follow the device when the user
// travels? For now it stays on the zone detected first.

@ProviderFor(profileTimeZoneRepair)
final profileTimeZoneRepairProvider = ProfileTimeZoneRepairProvider._();

/// Gives a profile stuck on the `UTC` default the device's time zone, once per
/// signed-in user per app run.
///
/// PlanB has no time zone setting, so a stored `UTC` only ever means "not
/// detected". Any other valid zone is kept, even if the device is elsewhere.
// PRODUCT-QUESTION: should the profile's zone follow the device when the user
// travels? For now it stays on the zone detected first.

final class ProfileTimeZoneRepairProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Gives a profile stuck on the `UTC` default the device's time zone, once per
  /// signed-in user per app run.
  ///
  /// PlanB has no time zone setting, so a stored `UTC` only ever means "not
  /// detected". Any other valid zone is kept, even if the device is elsewhere.
  // PRODUCT-QUESTION: should the profile's zone follow the device when the user
  // travels? For now it stays on the zone detected first.
  ProfileTimeZoneRepairProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileTimeZoneRepairProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileTimeZoneRepairHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return profileTimeZoneRepair(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$profileTimeZoneRepairHash() =>
    r'81b73d4ae181b12345aa1ba5a7ca092583a878de';
