import 'package:planb/features/notifications/data/web_notification_bridge_stub.dart'
    if (dart.library.js_interop) 'package:planb/features/notifications/data/web_notification_bridge_web.dart'
    as impl;
import 'package:planb/features/notifications/domain/notification_permission_state.dart';

/// Wasm-safe abstraction over the browser `window.Notification` API.
abstract interface class WebNotificationBridge {
  bool get isSupported;

  NotificationPermissionStatus currentPermission();

  Future<NotificationPermissionStatus> requestPermission();

  /// Displays a browser notification when permission is granted.
  ///
  /// Returns `true` if displayed, `false` if unsupported, denied, or blocked.
  /// Must never throw.
  bool showNotification({
    required String title,
    required String body,
    required String tag,
    required void Function() onClick,
  });
}

/// Creates the platform-appropriate [WebNotificationBridge].
WebNotificationBridge createWebNotificationBridge() =>
    impl.createPlatformWebNotificationBridge();
