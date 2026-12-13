import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/features/notifications/data/web_notification_adapter.dart';
import 'package:planb/features/notifications/data/web_notification_bridge.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';

class _ShownWebNotification {
  const _ShownWebNotification({
    required this.title,
    required this.body,
    required this.tag,
    required this.onClick,
  });

  final String title;
  final String body;
  final String tag;
  final void Function() onClick;
}

class _FakeWebNotificationBridge implements WebNotificationBridge {
  _FakeWebNotificationBridge({
    this.supported = true,
    this.permission = NotificationPermissionStatus.granted,
    this.permissionAfterRequest = NotificationPermissionStatus.granted,
  });

  bool supported;
  NotificationPermissionStatus permission;
  NotificationPermissionStatus permissionAfterRequest;
  final List<_ShownWebNotification> shown = <_ShownWebNotification>[];

  @override
  bool get isSupported => supported;

  @override
  NotificationPermissionStatus currentPermission() => permission;

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    return permission = permissionAfterRequest;
  }

  @override
  bool showNotification({
    required String title,
    required String body,
    required String tag,
    required void Function() onClick,
  }) {
    if (!supported || permission != NotificationPermissionStatus.granted) {
      return false;
    }
    shown.add(
      _ShownWebNotification(
        title: title,
        body: body,
        tag: tag,
        onClick: onClick,
      ),
    );
    return true;
  }
}

void main() {
  group('WebNotificationAdapter', () {
    testWidgets(
      'fires browser notification when timer elapses while tab is open and '
      'emits tap payload on click',
      (tester) async {
        final now = DateTime.utc(2026, 12, 15, 8);
        final bridge = _FakeWebNotificationBridge();
        final adapter = WebNotificationAdapter(
          bridge: bridge,
          clock: FixedClock(now),
        );
        addTearDown(adapter.dispose);

        final tapped = <NotificationPayload>[];
        final sub = adapter.onNotificationTap.listen(tapped.add);
        addTearDown(sub.cancel);

        final payload = NotificationPayload.task(
          taskId: 'gym-1',
          date: DateTime.utc(2026, 12, 15),
        );
        final planned = PlannedNotification(
          id: 412001,
          kind: NotificationKind.task,
          fireAtUtc: now.add(const Duration(minutes: 10)),
          timeZone: 'UTC',
          title: 'Upcoming task',
          body: 'Gym starts in 10 min',
          payload: payload,
        );

        await adapter.schedule(planned, useExactAlarms: true);

        // Not fired before 10 min.
        await tester.pump(const Duration(minutes: 9));
        expect(bridge.shown, isEmpty);

        // Fires right at 10 min!
        await tester.pump(const Duration(minutes: 1));
        expect(bridge.shown, hasLength(1));
        expect(bridge.shown.single.body, 'Gym starts in 10 min');
        expect(bridge.shown.single.tag, 'planb_412001');

        // Clicking web notification emits payload for deep-linking.
        bridge.shown.single.onClick();
        await tester.pump();
        expect(tapped, <NotificationPayload>[payload]);
      },
    );

    testWidgets('cancelling by id prevents stale timer from firing', (
      tester,
    ) async {
      final now = DateTime.utc(2026, 12, 15, 8);
      final bridge = _FakeWebNotificationBridge();
      final adapter = WebNotificationAdapter(
        bridge: bridge,
        clock: FixedClock(now),
      );
      addTearDown(adapter.dispose);

      final planned = PlannedNotification(
        id: 412002,
        kind: NotificationKind.task,
        fireAtUtc: now.add(const Duration(minutes: 5)),
        timeZone: 'UTC',
        title: 'Upcoming task',
        body: 'Standup starts in 5 min',
        payload: NotificationPayload.task(
          taskId: 'standup',
          date: DateTime.utc(2026, 12, 15),
        ),
      );

      await adapter.schedule(planned, useExactAlarms: true);
      await adapter.cancelById(412002);

      await tester.pump(const Duration(minutes: 10));
      expect(bridge.shown, isEmpty);
    });

    testWidgets(
      'never errors when browser permission is denied, revoked, or unsupported',
      (tester) async {
        final now = DateTime.utc(2026, 12, 15, 8);
        final deniedBridge = _FakeWebNotificationBridge(
          permission: NotificationPermissionStatus.denied,
          permissionAfterRequest: NotificationPermissionStatus.denied,
        );
        final adapter = WebNotificationAdapter(
          bridge: deniedBridge,
          clock: FixedClock(now),
        );
        addTearDown(adapter.dispose);

        final snapshot = await adapter.requestPermission();
        expect(snapshot.status, NotificationPermissionStatus.denied);
        expect(snapshot.isWeb, isTrue);

        final planned = PlannedNotification(
          id: 410001,
          kind: NotificationKind.morning,
          fireAtUtc: now.add(const Duration(minutes: 5)),
          timeZone: 'UTC',
          title: 'Morning plan',
          body: 'You have 6h Fixed, 3h Flexible and 15h Available today.',
          payload: NotificationPayload.morning(
            date: DateTime.utc(2026, 12, 15),
          ),
        );

        await adapter.schedule(planned, useExactAlarms: true);
        await tester.pump(const Duration(minutes: 10));
        expect(deniedBridge.shown, isEmpty);

        // Revoked after scheduling -> timer wakes up and quietly skips.
        deniedBridge.permission = NotificationPermissionStatus.granted;
        await adapter.schedule(planned, useExactAlarms: true);
        deniedBridge.permission = NotificationPermissionStatus.denied;
        await tester.pump(const Duration(minutes: 10));
        expect(deniedBridge.shown, isEmpty);

        // Unsupported browser API never throws.
        final unsupportedAdapter = WebNotificationAdapter(
          bridge: _FakeWebNotificationBridge(supported: false),
          clock: FixedClock(now),
        );
        addTearDown(unsupportedAdapter.dispose);
        final unsupportedSnap = await unsupportedAdapter.checkPermission();
        expect(
          unsupportedSnap.status,
          NotificationPermissionStatus.unsupported,
        );
      },
    );
  });
}
