import 'dart:async';

import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/notification_schedule_planner.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/todo/data/todo_model.dart';

/// Coordinates idempotent rescheduling of PlanB's local notifications from the
/// local SQLite database across Android, iOS, and Web.
///
/// Guarantees:
/// - Cancels ONLY PlanB-owned notification IDs
///   (`PlanBNotificationIds.isOwnedId`).
/// - Serializes concurrent reschedule triggers so rapid DB writes or sync
///   batches never interleave cancel & schedule calls.
/// - Never schedules more than 60 pending notifications (staying safely under
///   iOS's 64-pending cap).
class NotificationSchedulerService {
  NotificationSchedulerService({
    required this.adapter,
    required this.loadSettings,
    required this.loadTasks,
    required this.loadTodos,
    this.loadSleepFlagInUse,
    this.clock = const SystemClock(),
    this.planner = const NotificationSchedulePlanner(),
  });

  final NotificationPlatformAdapter adapter;
  final Future<NotificationSettings> Function() loadSettings;
  final Future<List<DayTask>> Function(DateTime from, DateTime to) loadTasks;
  final Future<List<TodoModel>> Function() loadTodos;

  /// Whether the user's sleep task is found by its flag (Q37). Defaults to
  /// `false` (title/label fallback) when not provided.
  final Future<bool> Function()? loadSleepFlagInUse;
  final Clock clock;
  final NotificationSchedulePlanner planner;

  Future<List<PlannedNotification>>? _inFlight;
  bool _rerunRequested = false;
  bool _cancelRequested = false;

  /// Recomputes and reschedules PlanB's next 7 days of notifications.
  ///
  /// Concurrent calls are coalesced so the latest local DB state always wins.
  Future<List<PlannedNotification>> reschedule() {
    _cancelRequested = false;
    if (_inFlight != null) {
      _rerunRequested = true;
      return _inFlight!;
    }
    final future = _runLoop();
    _inFlight = future;
    return future;
  }

  /// Cancels all PlanB-owned pending notifications (for example on sign-out or
  /// account deletion), leaving any non-PlanB notification IDs untouched.
  Future<void> cancelOwnedNotifications() async {
    _cancelRequested = true;
    _rerunRequested = false;
    if (_inFlight != null) {
      await _inFlight;
    }
    await _cancelOwnedInternal();
  }

  Future<List<PlannedNotification>> _runLoop() async {
    var lastPlanned = const <PlannedNotification>[];
    try {
      do {
        _rerunRequested = false;
        if (_cancelRequested) {
          await _cancelOwnedInternal();
          lastPlanned = const <PlannedNotification>[];
          break;
        }
        lastPlanned = await _rescheduleOnce();
      } while (_rerunRequested && !_cancelRequested);
      return lastPlanned;
    } finally {
      _inFlight = null;
    }
  }

  Future<void> _cancelOwnedInternal() async {
    await adapter.initialize();
    final pendingIds = await adapter.getPendingNotificationIds();
    for (final id in pendingIds) {
      if (PlanBNotificationIds.isOwnedId(id)) {
        await adapter.cancelById(id);
      }
    }
  }

  Future<List<PlannedNotification>> _rescheduleOnce() async {
    await adapter.initialize();
    final permission = await adapter.checkPermission();

    // Always clear PlanB's own pending IDs first so edits, deletes, completed
    // todos, or revoked permissions leave zero stale reminders.
    await _cancelOwnedInternal();

    if (!permission.canSchedule) {
      return const <PlannedNotification>[];
    }

    final settings = await loadSettings();
    final policy = DayPolicy(timeZone: settings.timeZone);
    final today = policy.today(clock);
    final range = planner.taskQueryRange(today);

    final tasks = await loadTasks(range.from, range.to);
    final todos = await loadTodos();
    final sleepFlagInUse = await loadSleepFlagInUse?.call() ?? false;

    final planned = planner.plan(
      clock: clock,
      settings: settings,
      tasks: tasks,
      todos: todos,
      // Web has no local notifications for the evening dump; the app shows
      // the prompt in-app instead (P13b).
      includeEveningDump: !adapter.isWeb,
      sleepFlagInUse: sleepFlagInUse,
    );

    for (final notification in planned) {
      await adapter.schedule(
        notification,
        useExactAlarms: permission.exactAlarmsGranted,
      );
    }

    return planned;
  }
}
