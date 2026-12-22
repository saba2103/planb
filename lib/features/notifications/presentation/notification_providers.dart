import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/notifications/data/notification_scheduler_service.dart';
import 'package:planb/features/notifications/data/platform_notification_adapter_factory.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/notification_schedule_planner.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/onboarding/domain/notification_permission_hook.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_providers.g.dart';

/// Platform notification adapter (mobile `flutter_local_notifications` or
/// web Notification API + timers). Overrideable in tests.
@Riverpod(keepAlive: true)
NotificationPlatformAdapter notificationPlatformAdapter(Ref ref) {
  final clock = ref.watch(clockProvider);
  final adapter = createPlatformNotificationAdapter(clock: clock);
  ref.onDispose(adapter.dispose);
  return adapter;
}

/// Pure-Dart 7-day notification schedule planner (capped at 60 pending).
@riverpod
NotificationSchedulePlanner notificationSchedulePlanner(Ref ref) {
  return const NotificationSchedulePlanner();
}

/// Local-first offline scheduler service coordinating SQLite reads and
/// idempotent PlanB-owned notification rescheduling.
@Riverpod(keepAlive: true)
NotificationSchedulerService notificationSchedulerService(Ref ref) {
  final adapter = ref.watch(notificationPlatformAdapterProvider);
  final planner = ref.watch(notificationSchedulePlannerProvider);
  final clock = ref.watch(clockProvider);

  return NotificationSchedulerService(
    adapter: adapter,
    planner: planner,
    clock: clock,
    loadSettings: () async {
      final user = ref.read(authUserStreamProvider).asData?.value;
      if (user == null) {
        return const NotificationSettings();
      }
      final profile = await ref
          .read(profileRepositoryProvider)
          .getProfile(user.id);
      return NotificationSettings.fromProfile(profile);
    },
    loadTasks: (from, to) async {
      final db = ref.read(activePowerSyncDatabaseProvider);
      if (db == null || db.closed) return const <DayTask>[];
      return await ref.read(taskRepositoryProvider).getRange(from, to);
    },
    loadSleepFlagInUse: () async {
      final db = ref.read(activePowerSyncDatabaseProvider);
      if (db == null || db.closed) return false;
      return await ref.read(taskRepositoryProvider).sleepFlagInUse();
    },
    loadTodos: () async {
      final db = ref.read(activePowerSyncDatabaseProvider);
      if (db == null || db.closed) return const <TodoModel>[];
      return await ref.read(todoRepositoryProvider).getActiveTodos();
    },
  );
}

/// Reactive effective notification settings from the active user's profile.
///
/// Consumed by P09b's Settings -> Notifications section.
@riverpod
NotificationSettings notificationSettings(Ref ref) {
  final profile = ref.watch(currentProfileProvider).asData?.value;
  return NotificationSettings.fromProfile(profile);
}

/// Returns the web limitation note when running on web, or `null` on mobile.
///
/// Consumed by P09b's Settings -> Notifications section.
@riverpod
String? notificationWebNote(Ref ref) {
  final isWeb = ref.watch(notificationPlatformAdapterProvider).isWeb;
  return isWeb ? kWebNotificationLimitationNote : null;
}

/// Settings mutations for P09b's Notifications section (toggles, Fixed default
/// minutes, morning plan time, and evening todo nudge time).
///
/// Writes to local SQLite via [ProfileRepository] so changes sync via
/// PowerSync and immediately trigger a local notification reschedule.
@Riverpod(keepAlive: true)
class NotificationSettingsController extends _$NotificationSettingsController {
  int _lastEnabledTaskDefaultMin = kDefaultFixedReminderMin;

  @override
  NotificationSettings build() {
    final settings = ref.watch(notificationSettingsProvider);
    if (settings.notifyTaskDefaultMin != null) {
      _lastEnabledTaskDefaultMin = settings.notifyTaskDefaultMin!;
    }
    return settings;
  }

  String? get _activeUserId =>
      ref.read(authUserStreamProvider).asData?.value?.id ??
      ref.read(currentProfileProvider).asData?.value?.userId;

  Future<bool> setTaskRemindersEnabled({required bool enabled}) async {
    final nextMin = enabled ? _lastEnabledTaskDefaultMin : null;
    final ok = await _update(
      updateTaskDefaultMin: true,
      notifyTaskDefaultMin: nextMin,
    );
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(
            settingKey: 'notify_task_reminders',
            value: '$enabled',
          );
    }
    return ok;
  }

  Future<bool> setDefaultTaskReminderMin(int? minutes) async {
    if (minutes != null) {
      _lastEnabledTaskDefaultMin = minutes;
    }
    final ok = await _update(
      updateTaskDefaultMin: true,
      notifyTaskDefaultMin: minutes,
    );
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(
            settingKey: 'notify_task_default_min',
            value: minutes == null ? 'off' : '$minutes',
          );
    }
    return ok;
  }

  Future<bool> setMorningEnabled({required bool enabled}) async {
    final ok = await _update(notifyMorningEnabled: enabled);
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(
            settingKey: 'notify_morning_enabled',
            value: '$enabled',
          );
    }
    return ok;
  }

  Future<bool> setMorningTime({required int hour, required int minute}) async {
    final minuteOfDay = (hour * minutesPerHour + minute) % minutesPerDay;
    final ok = await _update(
      notifyMorningTime: formatMinuteOfDayToSqlTime(minuteOfDay),
    );
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'notify_morning_time');
    }
    return ok;
  }

  Future<bool> setEveningEnabled({required bool enabled}) async {
    final ok = await _update(notifyEveningEnabled: enabled);
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(
            settingKey: 'notify_evening_enabled',
            value: '$enabled',
          );
    }
    return ok;
  }

  Future<bool> setEveningTime({required int hour, required int minute}) async {
    final minuteOfDay = (hour * minutesPerHour + minute) % minutesPerDay;
    final ok = await _update(
      notifyEveningTime: formatMinuteOfDayToSqlTime(minuteOfDay),
    );
    if (ok) {
      ref
          .read(planBAnalyticsProvider)
          .trackSettingsChanged(settingKey: 'notify_evening_time');
    }
    return ok;
  }

  Future<bool> _update({
    bool updateTaskDefaultMin = false,
    int? notifyTaskDefaultMin,
    bool? notifyMorningEnabled,
    String? notifyMorningTime,
    bool? notifyEveningEnabled,
    String? notifyEveningTime,
  }) async {
    final userId = _activeUserId;
    if (userId == null) return false;
    final profileRepo = ref.read(profileRepositoryProvider);
    final scheduler = ref.read(notificationSchedulerServiceProvider);
    try {
      await profileRepo.updateNotificationSettings(
        userId: userId,
        updateTaskDefaultMin: updateTaskDefaultMin,
        notifyTaskDefaultMin: notifyTaskDefaultMin,
        notifyMorningEnabled: notifyMorningEnabled,
        notifyMorningTime: notifyMorningTime,
        notifyEveningEnabled: notifyEveningEnabled,
        notifyEveningTime: notifyEveningTime,
      );
      unawaited(scheduler.reschedule());
      return true;
    } on Object {
      return false;
    }
  }
}

/// Manages cross-platform notification permission status, prompts, and opening
/// system notification settings (shared by Onboarding P08a and Settings P09b).
@Riverpod(keepAlive: true)
class NotificationPermissionController
    extends _$NotificationPermissionController {
  @override
  NotificationPermissionSnapshot build() {
    final adapter = ref.watch(notificationPlatformAdapterProvider);
    return NotificationPermissionSnapshot(
      status: NotificationPermissionStatus.notDetermined,
      isWeb: adapter.isWeb,
    );
  }

  /// Queries OS/browser permission state without showing a prompt.
  Future<NotificationPermissionSnapshot> refresh() async {
    final adapter = ref.read(notificationPlatformAdapterProvider);
    final snapshot = await adapter.checkPermission();
    if (ref.mounted) {
      state = snapshot;
    }
    return snapshot;
  }

  /// Prompts the OS/browser for notification permission (and exact alarms on
  /// Android 14+, falling back to inexact if denied). Triggers an immediate
  /// reschedule when granted.
  Future<NotificationPermissionSnapshot> requestPermission() async {
    final adapter = ref.read(notificationPlatformAdapterProvider);
    final snapshot = await adapter.requestPermission();
    if (ref.mounted) {
      state = snapshot;
    }
    if (snapshot.canSchedule) {
      unawaited(ref.read(notificationSchedulerServiceProvider).reschedule());
    }
    return snapshot;
  }

  /// Opens the native app notification settings screen when supported.
  Future<bool> openSystemSettings() {
    return ref
        .read(notificationPlatformAdapterProvider)
        .openSystemNotificationSettings();
  }
}

/// Production [NotificationPermissionRequester] wired into P08a onboarding.
class PlanBNotificationPermissionRequester
    implements NotificationPermissionRequester {
  const PlanBNotificationPermissionRequester(this._controller);

  final NotificationPermissionController _controller;

  @override
  Future<bool> requestPermissionAfterRoutine() async {
    final snapshot = await _controller.requestPermission();
    return snapshot.isGranted;
  }
}

/// Reactive coordinator that:
/// 1. Reschedules on app start, app resume, and whenever `tasks`,
///    `task_series`, `todos`, or `profiles` change in local SQLite (including
///    changes arriving through PowerSync sync).
/// 2. Cancels PlanB-owned notifications on sign-out.
/// 3. Deep-links notification taps (foreground, background, and cold launch)
///    to Task Detail (`/task/:id?date=...`), Home (`/home`), or Todo (`/todo`).
@Riverpod(keepAlive: true)
class NotificationCoordinator extends _$NotificationCoordinator {
  StreamSubscription<Object?>? _dbWatchSub;
  StreamSubscription<NotificationPayload>? _tapSub;
  Timer? _debounceTimer;
  NotificationPayload? _pendingPayload;
  GoRouter? _attachedRouter;
  bool _launchChecked = false;
  PowerSyncDatabase? _watchedDb;

  /// Latest planned notifications scheduled by this coordinator (useful for
  /// inspection & tests).
  List<PlannedNotification> lastScheduled = const <PlannedNotification>[];

  /// Attaches the active [GoRouter] from `NotificationLifecycleHost` so deep
  /// links work with both production `appRouterProvider` and test router
  /// overrides.
  void attachRouter(GoRouter router) {
    _attachedRouter = router;
    _flushPendingPayloadIfReady();
  }

  @override
  void build() {
    final adapter = ref.watch(notificationPlatformAdapterProvider);

    unawaited(_tapSub?.cancel());
    _tapSub = adapter.onNotificationTap.listen(_handleTapPayload);

    ref.listen<AsyncValue<AuthUser?>>(authUserStreamProvider, (previous, next) {
      if (!next.hasValue) return;
      final user = next.value;
      if (user == null) {
        _pendingPayload = null;
        _detachDbWatch();
        unawaited(_cancelOnSignOut());
      } else {
        _flushPendingPayloadIfReady();
      }
    }, fireImmediately: true);

    ref.listen<AsyncValue<ProfileModel?>>(currentProfileProvider, (
      previous,
      next,
    ) {
      if (next.asData?.value?.onboardingDone ?? false) {
        _flushPendingPayloadIfReady();
      }
    }, fireImmediately: true);

    ref.listen<PowerSyncDatabase?>(activePowerSyncDatabaseProvider, (
      previous,
      next,
    ) {
      if (next == null || next.closed) {
        _detachDbWatch();
      } else {
        _attachDbWatch(next);
      }
    }, fireImmediately: true);

    if (!_launchChecked) {
      _launchChecked = true;
      unawaited(_bootstrapAdapter(adapter));
    }

    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
      _attachedRouter = null;
      _detachDbWatch();
      unawaited(_tapSub?.cancel());
      _tapSub = null;
    });
  }

  Future<void> _bootstrapAdapter(NotificationPlatformAdapter adapter) async {
    try {
      await adapter.initialize();
      await ref
          .read(notificationPermissionControllerProvider.notifier)
          .refresh();
      final launchPayload = await adapter.getLaunchPayload();
      if (launchPayload != null && ref.mounted) {
        _handleTapPayload(launchPayload);
      }
      if (ref.mounted && _watchedDb != null && !_watchedDb!.closed) {
        await rescheduleNow();
      }
    } on Object {
      // Never crash app startup if notification platform setup is unavailable.
    }
  }

  void _attachDbWatch(PowerSyncDatabase db) {
    if (identical(_watchedDb, db) && _dbWatchSub != null) return;
    _detachDbWatch();
    _watchedDb = db;
    _dbWatchSub = db
        .watch(
          'SELECT 1',
          triggerOnTables: const <String>[
            'tasks',
            'task_series',
            'todos',
            'profiles',
          ],
        )
        .listen(
          (_) => _scheduleDebouncedReschedule(),
          onError: (Object _) {
            // Keep scheduler resilient if DB closes mid-watch.
          },
        );
  }

  void _detachDbWatch() {
    unawaited(_dbWatchSub?.cancel());
    _dbWatchSub = null;
    _watchedDb = null;
  }

  void _scheduleDebouncedReschedule() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 120), () {
      if (!ref.mounted) return;
      unawaited(rescheduleNow());
    });
  }

  /// Called by `NotificationLifecycleHost` when the app returns to foreground.
  Future<void> onAppResumed() async {
    if (!ref.mounted) return;
    try {
      await ref
          .read(notificationPermissionControllerProvider.notifier)
          .refresh();
      if (_watchedDb != null && !_watchedDb!.closed) {
        await rescheduleNow();
      }
    } on Object {
      // Ignore transient lifecycle errors.
    }
  }

  /// Immediately reschedules PlanB's next 7 days of local notifications.
  Future<List<PlannedNotification>> rescheduleNow() async {
    if (!ref.mounted) return const <PlannedNotification>[];
    try {
      final scheduled = await ref
          .read(notificationSchedulerServiceProvider)
          .reschedule();
      lastScheduled = scheduled;
      return scheduled;
    } on Object {
      return const <PlannedNotification>[];
    }
  }

  Future<void> _cancelOnSignOut() async {
    try {
      await ref
          .read(notificationSchedulerServiceProvider)
          .cancelOwnedNotifications();
      lastScheduled = const <PlannedNotification>[];
    } on Object {
      // Ignore platform errors during sign-out cleanup.
    }
  }

  /// Handles a notification tap payload, deferring navigation until the user
  /// is signed in and has completed onboarding.
  @visibleForTesting
  void handleNotificationPayload(NotificationPayload payload) =>
      _handleTapPayload(payload);

  bool get _isReadyForDeepLink {
    if (_attachedRouter == null) return false;
    final user = ref.read(authUserStreamProvider).asData?.value;
    if (user == null) return false;
    final profile = ref.read(currentProfileProvider).asData?.value;
    return profile?.onboardingDone ?? false;
  }

  void _handleTapPayload(NotificationPayload payload) {
    if (!ref.mounted) return;
    if (!_isReadyForDeepLink) {
      _pendingPayload = payload;
      return;
    }
    _navigateToPayload(payload);
  }

  void _flushPendingPayloadIfReady() {
    final payload = _pendingPayload;
    if (payload == null) return;
    if (!_isReadyForDeepLink) {
      return;
    }
    _pendingPayload = null;
    _navigateToPayload(payload);
  }

  void _navigateToPayload(NotificationPayload payload) {
    final router = _attachedRouter;
    if (router == null) {
      _pendingPayload = payload;
      return;
    }
    final location = payload.toRouteLocation();
    switch (payload.kind) {
      case NotificationKind.morning:
      case NotificationKind.evening:
      case NotificationKind.eveningDump:
        router.go(location);
      case NotificationKind.task:
        final currentPath = router.routeInformationProvider.value.uri.path;
        if (currentPath == '/auth' || currentPath == '/onboarding') {
          router.go('/home');
        }
        unawaited(router.push(location));
    }
  }
}
