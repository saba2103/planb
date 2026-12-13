import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';

/// Platform-agnostic interface wrapping mobile (`flutter_local_notifications`),
/// web (browser Notification API + timers), and test fakes.
abstract interface class NotificationPlatformAdapter {
  /// Whether this adapter runs on web (reminders only fire while tab is open).
  bool get isWeb;

  /// Stream of payloads emitted when the user taps a notification while the
  /// app is open or resumed from background.
  Stream<NotificationPayload> get onNotificationTap;

  /// Initializes the underlying notification subsystem (idempotent).
  Future<void> initialize();

  /// Returns the notification payload that cold-launched the app, if any.
  Future<NotificationPayload?> getLaunchPayload();

  /// Queries current OS/browser notification permission without prompting.
  Future<NotificationPermissionSnapshot> checkPermission();

  /// Prompts the user for notification permission (and exact alarms on
  /// Android 14+, falling back to inexact if denied). Never throws.
  Future<NotificationPermissionSnapshot> requestPermission();

  /// Opens the native app notification settings page when supported.
  Future<bool> openSystemNotificationSettings();

  /// Lists all currently pending notification IDs known to the platform.
  Future<List<int>> getPendingNotificationIds();

  /// Cancels a single pending or active notification by [id].
  Future<void> cancelById(int id);

  /// Schedules [notification] to fire at [PlannedNotification.fireAtUtc].
  Future<void> schedule(
    PlannedNotification notification, {
    required bool useExactAlarms,
  });

  /// Releases timers and stream controllers.
  void dispose();
}
