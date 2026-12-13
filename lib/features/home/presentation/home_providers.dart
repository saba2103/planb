import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_providers.g.dart';

/// Controls whether Home's live countdown ticker and minute clock timers run.
///
/// Always `true` in production; tests calling `pumpAndSettle()` can override
/// this to `false` for deterministic settled layouts.
@riverpod
bool homeLiveTickerEnabled(Ref ref) => true;

/// Current user's [DayPolicy] derived from their synced profile (or UTC
/// fallback before sign-in / profile sync).
@riverpod
DayPolicy homeDayPolicy(Ref ref) {
  final profile = ref.watch(currentProfileProvider).asData?.value;
  return DayPolicy.fromProfile(profile);
}

/// Minute-granularity clock snapshot in the user's [DayPolicy] timezone.
@immutable
class HomeClockSnapshot {
  HomeClockSnapshot({required DateTime date, required this.minuteOfDay})
    : date = dateOnly(date);

  factory HomeClockSnapshot.fromClock(Clock clock, DayPolicy policy) {
    final zoned = policy.toZoned(clock.now());
    return HomeClockSnapshot(
      date: DateTime.utc(zoned.year, zoned.month, zoned.day),
      minuteOfDay: zoned.hour * minutesPerHour + zoned.minute,
    );
  }

  final DateTime date;
  final int minuteOfDay;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeClockSnapshot &&
          date == other.date &&
          minuteOfDay == other.minuteOfDay;

  @override
  int get hashCode => Object.hash(date, minuteOfDay);
}

/// Tracks today's calendar date and current minute of day, advancing on minute
/// boundaries and immediately when local midnight passes.
@riverpod
class HomeClock extends _$HomeClock {
  Timer? _minuteTimer;

  @override
  HomeClockSnapshot build() {
    final clock = ref.watch(clockProvider);
    final policy = ref.watch(homeDayPolicyProvider);
    final liveEnabled = ref.watch(homeLiveTickerEnabledProvider);

    _minuteTimer?.cancel();
    _minuteTimer = null;

    ref.onDispose(() {
      _minuteTimer?.cancel();
      _minuteTimer = null;
    });

    final snapshot = HomeClockSnapshot.fromClock(clock, policy);
    if (liveEnabled) {
      _scheduleNextMinuteTick(clock, policy);
    }
    return snapshot;
  }

  /// Immediately re-reads the injected [Clock] and updates [state] if the
  /// minute or calendar date has changed (e.g. midnight rollover or app
  /// resume).
  void syncWithClock() {
    final clock = ref.read(clockProvider);
    final policy = ref.read(homeDayPolicyProvider);
    final next = HomeClockSnapshot.fromClock(clock, policy);
    if (next != state) {
      state = next;
    }
    if (ref.read(homeLiveTickerEnabledProvider)) {
      _scheduleNextMinuteTick(clock, policy);
    }
  }

  void _scheduleNextMinuteTick(Clock clock, DayPolicy policy) {
    _minuteTimer?.cancel();
    final zoned = policy.toZoned(clock.now());
    final msIntoMinute = zoned.second * 1000 + zoned.millisecond;
    final delayMs = (60000 - msIntoMinute).clamp(50, 60000);
    _minuteTimer = Timer(Duration(milliseconds: delayMs), syncWithClock);
  }
}

/// Watches resolved [DayTask] occurrences for `[today, tomorrow]` so both
/// today's schedule and tonight's midnight-crossing `countsTomorrow` tasks
/// stay live from local PowerSync SQLite.
@riverpod
Stream<List<DayTask>> homeDayTasks(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  final tomorrow = addDays(today, 1);
  return ref.watch(taskRepositoryProvider).watchRange(today, tomorrow);
}

/// Watches the count of active (non-cleared, non-deleted) dump tasks for the
/// donut's "Available" state (`"N in Task Dump"`).
@riverpod
Stream<int> activeDumpTaskCount(Ref ref) {
  return ref
      .watch(dumpTaskRepositoryProvider)
      .watchDumpTasks()
      .map((items) => items.length);
}

/// Complete reactive [HomeDaySnapshot] for today.
@riverpod
AsyncValue<HomeDaySnapshot> homeDaySnapshot(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  final policy = ref.watch(homeDayPolicyProvider);
  final tasksAsync = ref.watch(homeDayTasksProvider);
  final dumpCount = ref.watch(activeDumpTaskCountProvider).asData?.value ?? 0;

  return tasksAsync.whenData(
    (tasks) => HomeDaySnapshot.build(
      date: today,
      tasks: tasks,
      activeDumpTaskCount: dumpCount,
      policy: policy,
    ),
  );
}

/// Manages interactive selection state of Home's "TODAY" donut chart.
@riverpod
class HomeDonutSelectionController extends _$HomeDonutSelectionController {
  @override
  HomeDonutSelection build() => HomeDonutSelection.initial;

  void onCenterTap() {
    state = state.onCenterTap();
  }

  void onTaskArcTap(DayTask task) {
    state = state.onTaskArcTap(task);
  }

  void onFreeArcTap(FreeSlot slot) {
    state = state.onFreeArcTap(slot);
  }

  void reset() {
    state = HomeDonutSelection.initial;
  }
}
