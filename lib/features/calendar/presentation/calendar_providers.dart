import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/domain/calendar_week_snapshot.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'calendar_providers.g.dart';

/// Watches resolved [DayTask] occurrences for `[date, date + 1 day]` keyed by
/// ISO date string (`YYYY-MM-DD`) so both the selected day's schedule and its
/// evening-before `countsTomorrow` blocks stay live from local SQLite.
@riverpod
Stream<List<DayTask>> calendarDayTasks(Ref ref, String isoDate) {
  final parsed = parseIsoDateOrNull(isoDate);
  final date = parsed ?? ref.watch(homeClockProvider).date;
  final normalized = dateOnly(date);
  return ref
      .watch(taskRepositoryProvider)
      .watchRange(normalized, addDays(normalized, 1));
}

/// Complete reactive [CalendarDaySnapshot] for [isoDate] (`YYYY-MM-DD`).
@riverpod
AsyncValue<CalendarDaySnapshot> calendarDaySnapshot(Ref ref, String isoDate) {
  final parsed = parseIsoDateOrNull(isoDate);
  final date = parsed ?? ref.watch(homeClockProvider).date;
  final policy = ref.watch(homeDayPolicyProvider);
  final tasksAsync = ref.watch(calendarDayTasksProvider(isoDate));

  return tasksAsync.whenData(
    (tasks) =>
        CalendarDaySnapshot.build(date: date, tasks: tasks, policy: policy),
  );
}

/// Watches resolved [DayTask] occurrences for the 7-day week starting at
/// [firstDayIso] (plus one more day for the last day's `countsTomorrow`).
@riverpod
Stream<List<DayTask>> calendarWeekTasks(Ref ref, String firstDayIso) {
  final parsed = parseIsoDateOrNull(firstDayIso);
  final weekStart = ref.watch(
    currentNudgeSettingsProvider.select((s) => s.weekStart),
  );
  final firstDay = calendarWeekStart(
    parsed ?? ref.watch(homeClockProvider).date,
    weekStart,
  );
  return ref
      .watch(taskRepositoryProvider)
      .watchRange(firstDay, addDays(firstDay, 7));
}

/// Reactive 7-day [CalendarWeekSnapshot] keyed by the week's first-day ISO
/// date (`YYYY-MM-DD`), starting on the user's "Week starts on" day.
@riverpod
AsyncValue<CalendarWeekSnapshot> calendarWeekSnapshot(
  Ref ref,
  String firstDayIso,
) {
  final parsed = parseIsoDateOrNull(firstDayIso);
  final weekStart = ref.watch(
    currentNudgeSettingsProvider.select((s) => s.weekStart),
  );
  final firstDay = calendarWeekStart(
    parsed ?? ref.watch(homeClockProvider).date,
    weekStart,
  );
  final policy = ref.watch(homeDayPolicyProvider);
  final tasksAsync = ref.watch(calendarWeekTasksProvider(firstDayIso));

  return tasksAsync.whenData(
    (tasks) => CalendarWeekSnapshot.build(
      anchorDate: firstDay,
      tasks: tasks,
      policy: policy,
      weekStart: weekStart,
    ),
  );
}
