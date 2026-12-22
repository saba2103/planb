import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:timezone/timezone.dart' as tz;

/// Pure-Dart planner that computes PlanB's next 7 days of local notifications
/// while staying strictly at or below [maxPendingNotifications] (`60`, safely
/// under iOS's 64-pending limit).
class NotificationSchedulePlanner {
  const NotificationSchedulePlanner({
    this.windowDays = defaultWindowDays,
    this.maxPending = maxPendingNotifications,
  }) : assert(windowDays > 0, 'windowDays must be positive'),
       assert(
         maxPending > 0 && maxPending <= maxPendingNotifications,
         'maxPending must be in 1..60 to stay under iOS 64-pending limit',
       );

  static const int defaultWindowDays = 7;

  /// Hard ceiling kept strictly under iOS's 64 pending local notifications cap.
  static const int maxPendingNotifications = 60;

  final int windowDays;
  final int maxPending;

  /// Inclusive `[from, to]` date range to fetch resolved [DayTask]s for a
  /// 7-day planning window starting on [today].
  ///
  /// Fetches one extra day (`today + windowDays`) so midnight-crossing tasks
  /// stored on `today + windowDays` (`startMinute < 0`) whose evening-before
  /// start falls on `today + windowDays - 1` are included in both reminders
  /// and `DayBudget.countsTomorrow`.
  ({DateTime from, DateTime to}) taskQueryRange(DateTime today) {
    final normalizedToday = dateOnly(today);
    return (from: normalizedToday, to: addDays(normalizedToday, windowDays));
  }

  /// Plans up to [maxPending] chronologically ordered [PlannedNotification]s
  /// across the next [windowDays] calendar days starting from [clock]'s local
  /// `today` in `settings.timeZone`.
  List<PlannedNotification> plan({
    required Clock clock,
    required NotificationSettings settings,
    required Iterable<DayTask> tasks,
    required Iterable<TodoModel> todos,
    bool includeEveningDump = true,
    bool sleepFlagInUse = false,
  }) {
    final policy = DayPolicy(timeZone: settings.timeZone);
    final location = policy.resolveLocation();
    final nowUtc = clock.nowUtc();
    final nowZoned = tz.TZDateTime.from(nowUtc, location);
    final today = dateOnly(nowZoned);
    final windowEndZoned = tz.TZDateTime(
      location,
      today.year,
      today.month,
      today.day + windowDays,
    );

    final taskList = tasks.toList(growable: false);
    final candidates = <_NotificationCandidate>[];

    // 1. Timed task reminders (skipped when globally off, untimed, or off).
    if (settings.taskRemindersEnabled) {
      final seenTaskKeys = <String>{};
      for (final task in taskList) {
        final offsetMin = task.remindOffsetMin;
        if (!task.isTimed || offsetMin == null || offsetMin < 0) continue;

        final startWall = task.startDateTime!;
        final fireWall = startWall.subtract(Duration(minutes: offsetMin));
        final fireZoned = tz.TZDateTime(
          location,
          fireWall.year,
          fireWall.month,
          fireWall.day,
          fireWall.hour,
          fireWall.minute,
        );
        if (!fireZoned.isAfter(nowZoned) ||
            !fireZoned.isBefore(windowEndZoned)) {
          continue;
        }

        final fireUtc = fireZoned.toUtc();
        final stableKey =
            'task:${task.id}:${formatIsoDate(task.date)}:'
            '${fireUtc.millisecondsSinceEpoch}';
        if (!seenTaskKeys.add(stableKey)) continue;

        candidates.add(
          _NotificationCandidate(
            kind: NotificationKind.task,
            fireAtUtc: fireUtc,
            timeZone: location.name,
            title: 'Upcoming task',
            body: formatTaskReminderBody(
              title: task.title,
              remindOffsetMin: offsetMin,
            ),
            payload: NotificationPayload.task(taskId: task.id, date: task.date),
            stableKey: stableKey,
            date: task.date,
          ),
        );
      }
    }

    // 2. Morning plan summary (one per day in the 7-day window).
    if (settings.morningEnabled) {
      for (var dayOffset = 0; dayOffset < windowDays; dayOffset++) {
        final day = addDays(today, dayOffset);
        final fireZoned = tz.TZDateTime(
          location,
          day.year,
          day.month,
          day.day,
          settings.morningHour,
          settings.morningMinute,
        );
        if (!fireZoned.isAfter(nowZoned) ||
            !fireZoned.isBefore(windowEndZoned)) {
          continue;
        }
        final budget = DayBudget.compute(
          date: day,
          tasks: taskList,
          policy: policy,
        );
        candidates.add(
          _NotificationCandidate(
            kind: NotificationKind.morning,
            fireAtUtc: fireZoned.toUtc(),
            timeZone: location.name,
            title: 'Morning plan',
            body: formatMorningPlanBody(budget),
            payload: NotificationPayload.morning(date: day),
            stableKey: 'morning:${formatIsoDate(day)}',
            date: day,
          ),
        );
      }
    }

    // 3. Evening open-todo nudge (only for days with unticked todos).
    if (settings.eveningEnabled) {
      final openTodosByDate = <DateTime, int>{};
      for (final todo in todos) {
        if (todo.isDeleted || todo.isDone) continue;
        final todoDay = dateOnly(todo.date);
        openTodosByDate[todoDay] = (openTodosByDate[todoDay] ?? 0) + 1;
      }

      for (var dayOffset = 0; dayOffset < windowDays; dayOffset++) {
        final day = addDays(today, dayOffset);
        final openCount = openTodosByDate[day] ?? 0;
        if (openCount <= 0) continue;

        final fireZoned = tz.TZDateTime(
          location,
          day.year,
          day.month,
          day.day,
          settings.eveningHour,
          settings.eveningMinute,
        );
        if (!fireZoned.isAfter(nowZoned) ||
            !fireZoned.isBefore(windowEndZoned)) {
          continue;
        }
        candidates.add(
          _NotificationCandidate(
            kind: NotificationKind.evening,
            fireAtUtc: fireZoned.toUtc(),
            timeZone: location.name,
            title: 'Open todos',
            body: formatEveningTodoBody(openCount),
            payload: NotificationPayload.evening(date: day),
            stableKey: 'evening:${formatIsoDate(day)}',
            date: day,
          ),
        );
      }
    }

    // 4. Evening voice dump prompt, 30 min before each evening's Sleep task.
    if (settings.eveningDumpEnabled && includeEveningDump) {
      for (final prompt in eveningDumpPrompts(
        taskList,
        flagInUse: sleepFlagInUse,
      )) {
        final fire = prompt.fireAt;
        final fireZoned = tz.TZDateTime(
          location,
          fire.year,
          fire.month,
          fire.day,
          fire.hour,
          fire.minute,
        );
        if (!fireZoned.isAfter(nowZoned) ||
            !fireZoned.isBefore(windowEndZoned)) {
          continue;
        }
        final evening = prompt.eveningDate;
        candidates.add(
          _NotificationCandidate(
            kind: NotificationKind.eveningDump,
            fireAtUtc: fireZoned.toUtc(),
            timeZone: location.name,
            title: 'Task Dump',
            body: kEveningDumpPromptTitle,
            payload: NotificationPayload.eveningDump(date: evening),
            stableKey: 'eveningDump:${formatIsoDate(evening)}',
            date: evening,
          ),
        );
      }
    }

    // Sort chronologically so capping at 60 always keeps the 60 soonest.
    candidates.sort(_compareCandidates);

    final capped = candidates.length > maxPending
        ? candidates.sublist(0, maxPending)
        : candidates;

    final usedIds = <int>{};
    final result = <PlannedNotification>[];
    for (final candidate in capped) {
      final int id;
      switch (candidate.kind) {
        case NotificationKind.morning:
          id = PlanBNotificationIds.morningIdForDate(candidate.date);
          usedIds.add(id);
        case NotificationKind.evening:
          id = PlanBNotificationIds.eveningIdForDate(candidate.date);
          usedIds.add(id);
        case NotificationKind.eveningDump:
          id = PlanBNotificationIds.eveningDumpIdForDate(candidate.date);
          usedIds.add(id);
        case NotificationKind.task:
          id = PlanBNotificationIds.allocateTaskId(
            candidate.stableKey,
            usedIds,
          );
      }

      result.add(
        PlannedNotification(
          id: id,
          kind: candidate.kind,
          fireAtUtc: candidate.fireAtUtc,
          timeZone: candidate.timeZone,
          title: candidate.title,
          body: candidate.body,
          payload: candidate.payload,
        ),
      );
    }

    return List<PlannedNotification>.unmodifiable(result);
  }

  /// Formats the task reminder body copy (e.g. `"Gym starts in 10 min"` or
  /// `"Gym starts now"`).
  static String formatTaskReminderBody({
    required String title,
    required int remindOffsetMin,
  }) {
    final trimmed = title.trim();
    if (remindOffsetMin <= 0) {
      return '$trimmed starts now';
    }
    return '$trimmed starts in $remindOffsetMin min';
  }

  /// Formats the morning plan summary copy from [DayBudget]
  /// (e.g. `"You have 6h Fixed, 3h Flexible and 15h Available today."`).
  static String formatMorningPlanBody(DayBudget budget) {
    final fixed = formatDurationLower(budget.fixedMin);
    final flexible = formatDurationLower(budget.flexibleMin);
    final available = formatDurationLower(budget.availableMin);
    return 'You have $fixed Fixed, $flexible Flexible and $available '
        'Available today.';
  }

  /// Formats the evening open-todo nudge copy
  /// (e.g. `"1 todo still open today."` / `"3 todos still open today."`).
  static String formatEveningTodoBody(int openCount) {
    if (openCount == 1) {
      return '1 todo still open today.';
    }
    return '$openCount todos still open today.';
  }

  static int _compareCandidates(
    _NotificationCandidate a,
    _NotificationCandidate b,
  ) {
    final timeCmp = a.fireAtUtc.compareTo(b.fireAtUtc);
    if (timeCmp != 0) return timeCmp;
    final kindCmp = a.kind.index.compareTo(b.kind.index);
    if (kindCmp != 0) return kindCmp;
    return a.stableKey.compareTo(b.stableKey);
  }
}

class _NotificationCandidate {
  const _NotificationCandidate({
    required this.kind,
    required this.fireAtUtc,
    required this.timeZone,
    required this.title,
    required this.body,
    required this.payload,
    required this.stableKey,
    required this.date,
  });

  final NotificationKind kind;
  final DateTime fireAtUtc;
  final String timeZone;
  final String title;
  final String body;
  final NotificationPayload payload;
  final String stableKey;
  final DateTime date;
}
