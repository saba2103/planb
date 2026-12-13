import 'dart:async';

import 'package:planb/core/time/clock.dart';
import 'package:planb/features/notifications/data/web_notification_bridge.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';

/// Web notification adapter backed by the browser `Notification` API and
/// in-tab Dart [Timer]s.
///
/// Reminders fire while a PlanB tab is open, never throw when permission is
/// denied or unsupported, and cleanly cancel stale timers on reschedule or
/// sign-out.
class WebNotificationAdapter implements NotificationPlatformAdapter {
  WebNotificationAdapter({
    WebNotificationBridge? bridge,
    this.clock = const SystemClock(),
  }) : _bridge = bridge ?? createWebNotificationBridge();

  final WebNotificationBridge _bridge;
  final Clock clock;

  final StreamController<NotificationPayload> _tapController =
      StreamController<NotificationPayload>.broadcast();
  final Map<int, Timer> _timers = <int, Timer>{};
  bool _disposed = false;

  @override
  bool get isWeb => true;

  @override
  Stream<NotificationPayload> get onNotificationTap => _tapController.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPayload?> getLaunchPayload() async => null;

  @override
  Future<NotificationPermissionSnapshot> checkPermission() async {
    if (!_bridge.isSupported) {
      return const NotificationPermissionSnapshot.unsupported(isWeb: true);
    }
    return NotificationPermissionSnapshot(
      status: _bridge.currentPermission(),
      isWeb: true,
    );
  }

  @override
  Future<NotificationPermissionSnapshot> requestPermission() async {
    if (!_bridge.isSupported) {
      return const NotificationPermissionSnapshot.unsupported(isWeb: true);
    }
    final status = await _bridge.requestPermission();
    return NotificationPermissionSnapshot(status: status, isWeb: true);
  }

  @override
  Future<bool> openSystemNotificationSettings() async => false;

  @override
  Future<List<int>> getPendingNotificationIds() async =>
      _timers.keys.toList(growable: false);

  @override
  Future<void> cancelById(int id) async {
    _timers.remove(id)?.cancel();
  }

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool useExactAlarms,
  }) async {
    if (_disposed || !_bridge.isSupported) return;
    if (_bridge.currentPermission() != NotificationPermissionStatus.granted) {
      return;
    }

    _timers.remove(notification.id)?.cancel();

    final delay = notification.fireAtUtc.difference(clock.nowUtc());
    if (delay <= Duration.zero) return;

    _timers[notification.id] = Timer(delay, () {
      _timers.remove(notification.id);
      if (_disposed) return;
      if (_bridge.currentPermission() != NotificationPermissionStatus.granted) {
        return;
      }
      _bridge.showNotification(
        title: notification.title,
        body: notification.body,
        tag: 'planb_${notification.id}',
        onClick: () {
          if (!_disposed && !_tapController.isClosed) {
            _tapController.add(notification.payload);
          }
        },
      );
    });
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    unawaited(_tapController.close());
  }
}
