import 'package:flutter/services.dart';

const _channel = MethodChannel('club.planbapp/system_settings');

/// Reads the native iOS (`TimeZone.current.identifier`) or Android
/// (`TimeZone.getDefault().id`) IANA time zone identifier via MethodChannel.
Future<String?> readRawPlatformTimeZone() async {
  try {
    final result = await _channel.invokeMethod<String>('getTimeZone');
    final trimmed = result?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed;
    }
  } on PlatformException {
    // Fall back gracefully in unsupported environments.
  } on MissingPluginException {
    // Expected in headless unit/widget tests without platform channels.
  }
  return null;
}
