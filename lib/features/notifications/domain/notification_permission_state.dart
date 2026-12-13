import 'package:meta/meta.dart';

/// Cross-platform notification permission state.
enum NotificationPermissionStatus {
  /// Permission has not been requested yet (or can still be prompted).
  notDetermined,

  /// Notifications are permitted by the OS or browser.
  granted,

  /// User denied notifications (may need system/browser settings to re-enable).
  denied,

  /// Platform or browser does not support notifications.
  unsupported,
}

/// Note shown in Settings and the web explainer per P08b / P09b.
const String kWebNotificationLimitationNote =
    'Browser reminders only appear while PlanB is open in a tab.';

/// Snapshot of notification permissions across Android, iOS, and Web.
@immutable
class NotificationPermissionSnapshot {
  const NotificationPermissionSnapshot({
    required this.status,
    this.exactAlarmsGranted = true,
    this.isWeb = false,
  });

  const NotificationPermissionSnapshot.unsupported({this.isWeb = false})
    : status = NotificationPermissionStatus.unsupported,
      exactAlarmsGranted = false;

  final NotificationPermissionStatus status;

  /// On Android 14+, indicates whether `SCHEDULE_EXACT_ALARM` is granted.
  /// When `false`, PlanB falls back to inexact alarms (a few minutes late is
  /// acceptable) without failing. Always `true` on iOS.
  final bool exactAlarmsGranted;

  /// Whether the app is currently running on web (where reminders only work
  /// while a PlanB tab is open).
  final bool isWeb;

  bool get isGranted => status == NotificationPermissionStatus.granted;
  bool get isDenied => status == NotificationPermissionStatus.denied;
  bool get isUnsupported => status == NotificationPermissionStatus.unsupported;
  bool get shouldExplainBeforeRequest =>
      status == NotificationPermissionStatus.notDetermined;

  /// Whether reminders can be scheduled (even if Android exact alarms fell
  /// back to inexact).
  bool get canSchedule => isGranted;

  NotificationPermissionSnapshot copyWith({
    NotificationPermissionStatus? status,
    bool? exactAlarmsGranted,
    bool? isWeb,
  }) {
    return NotificationPermissionSnapshot(
      status: status ?? this.status,
      exactAlarmsGranted: exactAlarmsGranted ?? this.exactAlarmsGranted,
      isWeb: isWeb ?? this.isWeb,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPermissionSnapshot &&
          status == other.status &&
          exactAlarmsGranted == other.exactAlarmsGranted &&
          isWeb == other.isWeb;

  @override
  int get hashCode => Object.hash(status, exactAlarmsGranted, isWeb);

  @override
  String toString() =>
      'NotificationPermissionSnapshot(status: ${status.name}, '
      'exactAlarmsGranted: $exactAlarmsGranted, isWeb: $isWeb)';
}
