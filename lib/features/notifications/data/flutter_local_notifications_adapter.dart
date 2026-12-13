import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/task_dump/data/system_settings_opener.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:timezone/timezone.dart' as tz;

/// Android & iOS adapter backed by `flutter_local_notifications` (v23) plus
/// embedded `timezone` data.
///
/// Key platform policies:
/// - **iOS**: Never uses provisional notifications (`provisional: false`);
///   `initialize()` sets `request*Permission: false` so permission is only
///   requested after PlanB's explainer dialog.
/// - **Android 13+**: Requests `POST_NOTIFICATIONS`.
/// - **Android 14+**: Asks for exact alarms (`SCHEDULE_EXACT_ALARM`), and if
///   denied gracefully falls back to
///   `AndroidScheduleMode.inexactAllowWhileIdle` (including automatic retry if
///   `exact_alarms_not_permitted` is thrown).
/// - **Headless / non-mobile tests**: Catches `MissingPluginException` cleanly
///   and reports `unsupported` without crashing.
class FlutterLocalNotificationsAdapter implements NotificationPlatformAdapter {
  FlutterLocalNotificationsAdapter({
    FlutterLocalNotificationsPlugin? plugin,
    SystemSettingsOpener? systemSettingsOpener,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _systemSettingsOpener =
           systemSettingsOpener ?? const MethodChannelSystemSettingsOpener();

  static const String androidChannelId = 'planb_reminders';
  static const String androidChannelName = 'PlanB reminders';
  static const String androidChannelDescription =
      'Timed task reminders, morning plan summary, and evening todo nudges.';

  final FlutterLocalNotificationsPlugin _plugin;
  final SystemSettingsOpener _systemSettingsOpener;

  final StreamController<NotificationPayload> _tapController =
      StreamController<NotificationPayload>.broadcast();

  bool _initialized = false;
  bool _hasRequestedPermissionInSession = false;
  bool _pluginUnavailable = false;
  bool _disposed = false;

  bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  bool get isWeb => false;

  @override
  Stream<NotificationPayload> get onNotificationTap => _tapController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    DayPolicy.ensureTimeZonesInitialized();
    if (!_isSupportedMobilePlatform) {
      _initialized = true;
      _pluginUnavailable = true;
      return;
    }

    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            androidChannelId,
            androidChannelName,
            description: androidChannelDescription,
            importance: Importance.high,
          ),
        );
      }

      _initialized = true;
    } on Object {
      // Covers MissingPluginException, PlatformException, and
      // LateInitializationError (flutter_local_notifications v23 platform
      // interface isn't registered in headless VM tests).
      _initialized = true;
      _pluginUnavailable = true;
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    if (_disposed || _tapController.isClosed) return;
    final payload = NotificationPayload.tryDecode(response.payload);
    if (payload != null) {
      _tapController.add(payload);
    }
  }

  @override
  Future<NotificationPayload?> getLaunchPayload() async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return NotificationPayload.tryDecode(
        details.notificationResponse?.payload,
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<NotificationPermissionSnapshot> checkPermission() async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) {
      return const NotificationPermissionSnapshot.unsupported();
    }

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (androidPlugin == null) {
          return const NotificationPermissionSnapshot.unsupported();
        }
        final enabled = await androidPlugin.areNotificationsEnabled() ?? false;
        final exact =
            await androidPlugin.canScheduleExactNotifications() ?? false;
        return NotificationPermissionSnapshot(
          status: enabled
              ? NotificationPermissionStatus.granted
              : (_hasRequestedPermissionInSession
                    ? NotificationPermissionStatus.denied
                    : NotificationPermissionStatus.notDetermined),
          exactAlarmsGranted: exact,
        );
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        if (iosPlugin == null) {
          return const NotificationPermissionSnapshot.unsupported();
        }
        final options = await iosPlugin.checkPermissions();
        final enabled =
            options != null &&
            (options.isEnabled ||
                options.isAlertEnabled ||
                options.isSoundEnabled ||
                options.isBadgeEnabled);
        return NotificationPermissionSnapshot(
          status: enabled
              ? NotificationPermissionStatus.granted
              : (_hasRequestedPermissionInSession
                    ? NotificationPermissionStatus.denied
                    : NotificationPermissionStatus.notDetermined),
        );
      }
    } on PlatformException {
      return const NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.denied,
        exactAlarmsGranted: false,
      );
    } on Object {
      _pluginUnavailable = true;
      return const NotificationPermissionSnapshot.unsupported();
    }

    return const NotificationPermissionSnapshot.unsupported();
  }

  @override
  Future<NotificationPermissionSnapshot> requestPermission() async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) {
      return const NotificationPermissionSnapshot.unsupported();
    }

    _hasRequestedPermissionInSession = true;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (androidPlugin == null) {
          return const NotificationPermissionSnapshot.unsupported();
        }

        final granted =
            await androidPlugin.requestNotificationsPermission() ??
            await androidPlugin.areNotificationsEnabled() ??
            false;

        var exactGranted = false;
        if (granted) {
          exactGranted =
              await androidPlugin.canScheduleExactNotifications() ?? false;
          if (!exactGranted) {
            try {
              final requestedExact = await androidPlugin
                  .requestExactAlarmsPermission();
              exactGranted =
                  requestedExact ??
                  await androidPlugin.canScheduleExactNotifications() ??
                  false;
            } on PlatformException {
              // Fall back calmly to inexact alarms on Android 14+.
              exactGranted = false;
            }
          }
        }

        return NotificationPermissionSnapshot(
          status: granted
              ? NotificationPermissionStatus.granted
              : NotificationPermissionStatus.denied,
          exactAlarmsGranted: exactGranted,
        );
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        if (iosPlugin == null) {
          return const NotificationPermissionSnapshot.unsupported();
        }
        // iOS provisional is intentionally not used per P08b; ask normally.
        final granted =
            await iosPlugin.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
        return NotificationPermissionSnapshot(
          status: granted
              ? NotificationPermissionStatus.granted
              : NotificationPermissionStatus.denied,
        );
      }
    } on PlatformException {
      return const NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.denied,
        exactAlarmsGranted: false,
      );
    } on Object {
      _pluginUnavailable = true;
      return const NotificationPermissionSnapshot.unsupported();
    }

    return const NotificationPermissionSnapshot.unsupported();
  }

  @override
  Future<bool> openSystemNotificationSettings() async {
    await initialize();
    if (_isSupportedMobilePlatform && !_pluginUnavailable) {
      try {
        if (defaultTargetPlatform == TargetPlatform.android) {
          final opened = await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.openAppNotificationSettings();
          if (opened ?? false) return true;
        } else if (defaultTargetPlatform == TargetPlatform.iOS) {
          final opened = await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.openAppNotificationSettings();
          if (opened ?? false) return true;
        }
      } on Object {
        // Fall through to MethodChannelSystemSettingsOpener.
      }
    }
    return await _systemSettingsOpener.openAppSettings();
  }

  @override
  Future<List<int>> getPendingNotificationIds() async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) {
      return const <int>[];
    }
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.map((p) => p.id).toList(growable: false);
    } on Object {
      return const <int>[];
    }
  }

  @override
  Future<void> cancelById(int id) async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) return;
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // Safe no-op in headless tests or individual cancel errors.
    }
  }

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool useExactAlarms,
  }) async {
    await initialize();
    if (_pluginUnavailable || !_isSupportedMobilePlatform) return;

    final location = DayPolicy(timeZone: notification.timeZone)
        .resolveLocation();
    final scheduledDate = tz.TZDateTime.from(notification.fireAtUtc, location);

    // Guard against clock tick race between planning and scheduling.
    if (!scheduledDate.isAfter(tz.TZDateTime.now(location))) {
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        androidChannelId,
        androidChannelName,
        channelDescription: androidChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    );

    final primaryMode = useExactAlarms
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    try {
      await _plugin.zonedSchedule(
        id: notification.id,
        title: notification.title,
        body: notification.body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: primaryMode,
        payload: notification.payload.encode(),
      );
    } on PlatformException catch (e) {
      if (useExactAlarms &&
          defaultTargetPlatform == TargetPlatform.android &&
          e.code == 'exact_alarms_not_permitted') {
        try {
          await _plugin.zonedSchedule(
            id: notification.id,
            title: notification.title,
            body: notification.body,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: notification.payload.encode(),
          );
        } on Object {
          // Swallow scheduling failures so one reminder never crashes the app.
        }
      }
    } on MissingPluginException {
      _pluginUnavailable = true;
    } on Object {
      // e.g. scheduledDate slipped into the past while awaiting platform
      // channel.
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_tapController.close());
  }
}
