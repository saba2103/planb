import 'package:planb/features/notifications/data/web_notification_bridge.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';

class _NoOpWebNotificationBridge implements WebNotificationBridge {
  const _NoOpWebNotificationBridge();

  @override
  bool get isSupported => false;

  @override
  NotificationPermissionStatus currentPermission() =>
      NotificationPermissionStatus.unsupported;

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.unsupported;

  @override
  bool showNotification({
    required String title,
    required String body,
    required String tag,
    required void Function() onClick,
  }) => false;
}

WebNotificationBridge createPlatformWebNotificationBridge() =>
    const _NoOpWebNotificationBridge();
