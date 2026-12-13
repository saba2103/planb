import 'package:flutter/foundation.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/features/notifications/data/flutter_local_notifications_adapter.dart';
import 'package:planb/features/notifications/data/web_notification_adapter.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';

/// Creates the default [NotificationPlatformAdapter] for the current runtime
/// platform (web timers + browser Notification API on web;
/// `flutter_local_notifications` on Android & iOS).
NotificationPlatformAdapter createPlatformNotificationAdapter({
  Clock clock = const SystemClock(),
}) {
  if (kIsWeb) {
    return WebNotificationAdapter(clock: clock);
  }
  return FlutterLocalNotificationsAdapter();
}
