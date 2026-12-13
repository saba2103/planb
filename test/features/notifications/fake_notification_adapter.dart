import 'dart:async';

import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';

/// Recorded scheduled call for assertions in P08b tests.
class RecordedScheduledNotification {
  const RecordedScheduledNotification({
    required this.notification,
    required this.useExactAlarms,
  });

  final PlannedNotification notification;
  final bool useExactAlarms;
}

/// In-memory [NotificationPlatformAdapter] fake for deterministic unit,
/// repository, and widget tests.
class FakeNotificationPlatformAdapter implements NotificationPlatformAdapter {
  FakeNotificationPlatformAdapter({
    NotificationPermissionSnapshot? initialPermission,
    NotificationPermissionSnapshot? permissionAfterRequest,
    this.launchPayload,
    this.openSettingsResult = true,
    Iterable<int> initialForeignPendingIds = const <int>[],
  }) : permission =
           initialPermission ??
           const NotificationPermissionSnapshot(
             status: NotificationPermissionStatus.granted,
           ),
       permissionAfterRequest =
           permissionAfterRequest ??
           const NotificationPermissionSnapshot(
             status: NotificationPermissionStatus.granted,
           ) {
    pendingForeignIds.addAll(initialForeignPendingIds);
  }

  NotificationPermissionSnapshot permission;
  NotificationPermissionSnapshot permissionAfterRequest;
  NotificationPayload? launchPayload;
  bool openSettingsResult;

  final StreamController<NotificationPayload> _tapController =
      StreamController<NotificationPayload>.broadcast();

  final Map<int, RecordedScheduledNotification> scheduled =
      <int, RecordedScheduledNotification>{};
  final Set<int> pendingForeignIds = <int>{};
  final List<int> cancelledIds = <int>[];

  int initializeCalls = 0;
  int checkPermissionCalls = 0;
  int requestPermissionCalls = 0;
  int openSettingsCalls = 0;

  void emitTap(NotificationPayload payload) {
    if (!_tapController.isClosed) {
      _tapController.add(payload);
    }
  }

  @override
  bool get isWeb => permission.isWeb;

  @override
  Stream<NotificationPayload> get onNotificationTap => _tapController.stream;

  @override
  Future<void> initialize() async {
    initializeCalls += 1;
  }

  @override
  Future<NotificationPayload?> getLaunchPayload() async => launchPayload;

  @override
  Future<NotificationPermissionSnapshot> checkPermission() async {
    checkPermissionCalls += 1;
    return permission;
  }

  @override
  Future<NotificationPermissionSnapshot> requestPermission() async {
    requestPermissionCalls += 1;
    return permission = permissionAfterRequest;
  }

  @override
  Future<bool> openSystemNotificationSettings() async {
    openSettingsCalls += 1;
    return openSettingsResult;
  }

  @override
  Future<List<int>> getPendingNotificationIds() async {
    return <int>[...pendingForeignIds, ...scheduled.keys];
  }

  @override
  Future<void> cancelById(int id) async {
    cancelledIds.add(id);
    scheduled.remove(id);
    pendingForeignIds.remove(id);
  }

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool useExactAlarms,
  }) async {
    scheduled[notification.id] = RecordedScheduledNotification(
      notification: notification,
      useExactAlarms: useExactAlarms,
    );
  }

  @override
  void dispose() {
    unawaited(_tapController.close());
  }
}
