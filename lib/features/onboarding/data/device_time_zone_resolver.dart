import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/onboarding/data/device_time_zone_stub.dart'
    if (dart.library.js_interop) 'package:planb/features/onboarding/data/device_time_zone_web.dart'
    if (dart.library.io) 'package:planb/features/onboarding/data/device_time_zone_io.dart';

/// Resolves the device's current IANA time zone identifier (e.g.
/// `'Asia/Kolkata'`, `'America/New_York'`, `'UTC'`).
abstract interface class DeviceTimeZoneResolver {
  Future<String> resolveTimeZone();
}

/// Platform implementation backed by native MethodChannel on iOS/Android and
/// Wasm-safe `Intl.DateTimeFormat().resolvedOptions().timeZone` on web,
/// validated against [DayPolicy.normalizeTimeZone].
class PlatformDeviceTimeZoneResolver implements DeviceTimeZoneResolver {
  const PlatformDeviceTimeZoneResolver();

  @override
  Future<String> resolveTimeZone() async {
    final raw = await readRawPlatformTimeZone();
    return DayPolicy.normalizeTimeZone(raw);
  }
}

/// Fixed time zone resolver for deterministic tests.
class FixedDeviceTimeZoneResolver implements DeviceTimeZoneResolver {
  const FixedDeviceTimeZoneResolver(this.timeZone);

  final String timeZone;

  @override
  Future<String> resolveTimeZone() async =>
      DayPolicy.normalizeTimeZone(timeZone);
}
