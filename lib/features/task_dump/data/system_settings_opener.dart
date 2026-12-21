import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';

/// Opens the native app settings page on iOS
/// (`UIApplication.openSettingsURLString`) and Android
/// (`ACTION_APPLICATION_DETAILS_SETTINGS`) via a lightweight [MethodChannel].
/// Returns `false` on web/desktop where browsers manage mic permissions in the
/// address bar.
class MethodChannelSystemSettingsOpener implements SystemSettingsOpener {
  const MethodChannelSystemSettingsOpener();

  static const MethodChannel _channel = MethodChannel(
    'club.planbapp/system_settings',
  );

  @override
  Future<bool> openAppSettings() async {
    if (kIsWeb) return false;
    try {
      final opened = await _channel.invokeMethod<bool>('openAppSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
