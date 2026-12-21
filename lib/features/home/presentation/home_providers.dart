import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/core/time/fresh_start.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/data/shared_preferences_fresh_start_store.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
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

/// On-device [FreshStartStore] persisting seen week/month fresh-start periods.
@Riverpod(keepAlive: true)
FreshStartStore freshStartStore(Ref ref) => SharedPreferencesFreshStartStore();

/// Reactive seen fresh-start period keys loaded from [freshStartStoreProvider].
@Riverpod(keepAlive: true)
class FreshStartSeenPeriods extends _$FreshStartSeenPeriods {
  @override
  Future<Set<String>> build() {
    return ref.watch(freshStartStoreProvider).loadSeenPeriodKeys();
  }

  /// Marks [periodKeys] seen both in-memory (immediately hiding the Fresh Start
  /// card) and in [freshStartStoreProvider] (persisted across restarts).
  Future<void> markSeen(Iterable<String> periodKeys) async {
    final incoming = periodKeys.where((k) => k.trim().isNotEmpty).toSet();
    if (incoming.isEmpty) return;
    final current = state.asData?.value ?? const <String>{};
    state = AsyncData<Set<String>>(
      Set<String>.unmodifiable(<String>{...current, ...incoming}),
    );
    await ref.read(freshStartStoreProvider).markPeriodsSeen(incoming);
  }
}

/// Session-only set of dismissed past-task check-in target keys.
///
/// Dismissing a check-in card writes nothing to SQLite — the task still has no
/// check-in and still counts as completed.
@Riverpod(keepAlive: true)
class HomeDismissedCheckinKeys extends _$HomeDismissedCheckinKeys {
  @override
  Set<String> build() => const <String>{};

  void dismiss(DayTask task) {
    final key = TaskCheckinModel.targetKeyForDayTask(task);
    if (state.contains(key)) return;
    state = Set<String>.unmodifiable(<String>{...state, key});
  }

  void clear() {
    state = const <String>{};
  }
}

/// Watches active check-ins for today from local PowerSync SQLite.
@riverpod
Stream<List<TaskCheckinModel>> homeTodayCheckins(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  return ref
      .watch(checkinRepositoryProvider)
      .watchCheckinsInRange(today, today);
}

/// Watches active (non-cleared, non-deleted) dump tasks for Fresh Start fit
/// evaluation.
@riverpod
Stream<List<DumpTaskModel>> homeActiveDumpTasks(Ref ref) {
  return ref.watch(dumpTaskRepositoryProvider).watchDumpTasks();
}

/// Watches resolved tasks for the current planning week (plus the following
/// day for midnight-crossing spillover) for Fresh Start weekly free-time fit.
@riverpod
Stream<List<DayTask>> homeWeekTasks(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  final weekStart = ref.watch(
    currentNudgeSettingsProvider.select((s) => s.weekStart),
  );
  final start = weekStart.startOfWeek(today);
  final end = addDays(weekStart.endOfWeek(today), 1);
  return ref.watch(taskRepositoryProvider).watchRange(start, end);
}

/// Complete reactive [HomeRevampSnapshot] combining today's schedule, R1
/// Countdown payoff, Slack note, Past task check-in, Fresh Start, and
/// Wind-down with strict priority order and 2-card cap.
@riverpod
AsyncValue<HomeRevampSnapshot> homeRevampSnapshot(Ref ref) {
  final daySnapshotAsync = ref.watch(homeDaySnapshotProvider);
  final clock = ref.watch(clockProvider);
  final policy = ref.watch(homeDayPolicyProvider);
  // Depend on HomeClock so minute ticks and midnight rollovers recompute
  // payoff, check-ins, wind-down, and fresh-start automatically.
  final clockSnap = ref.watch(homeClockProvider);
  final settings = ref.watch(currentNudgeSettingsProvider);
  final checkins =
      ref.watch(homeTodayCheckinsProvider).asData?.value ??
      const <TaskCheckinModel>[];
  final dismissedKeys = ref.watch(homeDismissedCheckinKeysProvider);
  final seenPeriods =
      ref.watch(freshStartSeenPeriodsProvider).asData?.value ??
      const <String>{};

  final today = clockSnap.date;
  final rawZoned = policy.toZoned(clock.now());
  // Align minute precision with HomeClock while keeping real date/hour/minute.
  final zonedNow = DateTime(
    today.year,
    today.month,
    today.day,
    clockSnap.minuteOfDay ~/ minutesPerHour,
    clockSnap.minuteOfDay % minutesPerHour,
    rawZoned.second,
    rawZoned.millisecond,
  );

  final freshStart = FreshStartCalculator.evaluateForDate(
    date: today,
    weekStart: settings.weekStart,
    seenPeriodKeys: seenPeriods,
    enabled: settings.newWeekPromptEnabled,
  );

  final DumpFitResult weeklyDumpFit;
  if (freshStart.shouldShow) {
    final dumpTasks =
        ref.watch(homeActiveDumpTasksProvider).asData?.value ??
        const <DumpTaskModel>[];
    final weekTasks =
        ref.watch(homeWeekTasksProvider).asData?.value ??
        (daySnapshotAsync.asData?.value == null
            ? const <DayTask>[]
            : <DayTask>[
                ...daySnapshotAsync.asData!.value.timedTasks,
                ...daySnapshotAsync.asData!.value.untimedTasks,
                ...daySnapshotAsync.asData!.value.countsTomorrow,
              ]);
    final weekEnd = settings.weekStart.endOfWeek(today);
    final resolver = DumpFit.durationResolverFromHistory(
      tasks: weekTasks,
      checkins: checkins,
    );
    weeklyDumpFit = DumpFit.forDateRange(
      from: today,
      to: weekEnd,
      tasks: weekTasks,
      dumpTasks: dumpTasks,
      durationResolver: resolver,
    );
  } else {
    weeklyDumpFit = DumpFitResult(
      freeBlocks: const <FreeSlot>[],
      fittingTasks: const <DumpFitMatch>[],
      untimedTasks: const <DumpTaskModel>[],
      tooLongTasks: const <DumpFitMatch>[],
    );
  }

  return daySnapshotAsync.whenData(
    (daySnapshot) => HomeRevampSnapshot.build(
      daySnapshot: daySnapshot,
      zonedNow: zonedNow,
      settings: settings,
      checkinIndex: CheckinIndex.fromCheckins(checkins),
      freshStart: freshStart,
      weeklyDumpFit: weeklyDumpFit,
      dismissedCheckinKeys: dismissedKeys,
    ),
  );
}

/// Result of a one-tap Slack suggestion or check-in mutation, carrying an
/// optional async [undo] closure that restores the exact prior database state.
@immutable
class HomeActionOutcome {
  const HomeActionOutcome({
    required this.message,
    this.undo,
    this.editedTaskId,
    this.editedTaskDate,
  });

  final String message;
  final Future<void> Function()? undo;
  final String? editedTaskId;
  final DateTime? editedTaskDate;
}

/// Coordinates local-first SQLite mutations triggered by Home's R1 cards:
/// Slack one-tap shorten/move (with Undo, reusing [SeriesEditor] for repeating
/// tasks), Past task check-ins (with Undo), and Fresh Start dismissal.
@Riverpod(keepAlive: true)
class HomeRevampActionsController extends _$HomeRevampActionsController {
  @override
  void build() {}

  String? get _activeUserId =>
      ref.read(authUserStreamProvider).asData?.value?.id ??
      ref.read(currentProfileProvider).asData?.value?.userId;

  /// Shortens a Flexible task (one-off or single repeating occurrence) to
  /// [targetDurationMin] and returns an undo callback.
  Future<HomeActionOutcome?> shortenFlexibleTask({
    required DayTask task,
    required int targetDurationMin,
  }) {
    return _mutateFlexibleTask(
      task: task,
      nextDurationMin: targetDurationMin,
      nextDate: task.date,
      successMessage: 'Shortened ${task.title}',
    );
  }

  /// Moves a Flexible task (one-off or single repeating occurrence) to
  /// `task.date + 1 day` and returns an undo callback.
  Future<HomeActionOutcome?> moveFlexibleTaskToTomorrow({
    required DayTask task,
  }) {
    final tomorrow = addDays(task.date, 1);
    return _mutateFlexibleTask(
      task: task,
      nextDurationMin: task.durationMin,
      nextDate: tomorrow,
      successMessage: 'Moved ${task.title} to tomorrow',
    );
  }

  Future<HomeActionOutcome?> _mutateFlexibleTask({
    required DayTask task,
    required int nextDurationMin,
    required DateTime nextDate,
    required String successMessage,
  }) async {
    final taskRepo = ref.read(taskRepositoryProvider);
    final clock = ref.read(clockProvider);
    final idGenerator = ref.read(idGeneratorProvider);

    final target = await taskRepo.resolveEditTarget(
      id: task.id,
      occurrenceDate: task.occurrenceDate ?? task.date,
    );
    if (target == null) return null;

    if (!target.isRepeating) {
      final existing = target.task!;
      final updated = existing.copyWith(
        durationMin: nextDurationMin,
        date: dateOnly(nextDate),
      );
      await taskRepo.updateTask(updated);
      return HomeActionOutcome(
        message: successMessage,
        editedTaskId: existing.id,
        editedTaskDate: dateOnly(nextDate),
        undo: () async {
          await taskRepo.updateTask(existing);
        },
      );
    }

    final series = target.series!;
    final occDate = target.occurrenceDate!;
    final priorException = target.existingException;
    final plan = SeriesEditor.planEdit(
      series: series,
      occurrenceDate: occDate,
      scope: SeriesEditScope.thisTask,
      changes: SeriesTaskChanges(
        title: priorException?.title ?? series.title,
        kind: priorException?.kind ?? series.kind,
        labelId: priorException?.labelId ?? series.labelId,
        startMinute: priorException?.startMinute ?? series.startMinute,
        durationMin: nextDurationMin,
        remindOffsetMin:
            priorException?.remindOffsetMin ?? series.remindOffsetMin,
        date: dateOnly(nextDate),
      ),
      clock: clock,
      idGenerator: idGenerator,
      existingExceptions: priorException == null
          ? const <TaskModel>[]
          : <TaskModel>[priorException],
    );
    await taskRepo.applySeriesMutationPlan(plan);

    final insertedId = plan.tasksToInsert.isNotEmpty
        ? plan.tasksToInsert.first.id
        : priorException?.id;

    return HomeActionOutcome(
      message: successMessage,
      editedTaskId: insertedId ?? task.id,
      editedTaskDate: dateOnly(nextDate),
      undo: () async {
        if (priorException != null) {
          await taskRepo.updateTask(priorException);
        } else if (insertedId != null) {
          await taskRepo.softDeleteTask(insertedId);
        }
      },
    );
  }

  /// Records a past Flexible task check-in offline in local SQLite and returns
  /// an Undo callback that clears (soft-deletes) the check-in.
  Future<HomeActionOutcome?> recordCheckin({
    required DayTask task,
    required CheckinOutcome outcome,
    int? actualDurationMin,
  }) async {
    final userId = _activeUserId;
    if (userId == null) return null;
    final checkinRepo = ref.read(checkinRepositoryProvider);
    await checkinRepo.recordCheckin(
      userId: userId,
      task: task,
      outcome: outcome,
      actualDurationMin: actualDurationMin,
    );
    final label = switch (outcome) {
      CheckinOutcome.asPlanned => 'Checked in: As planned',
      CheckinOutcome.skipped => 'Marked as skipped',
      CheckinOutcome.ranOver => 'Updated actual time',
    };
    return HomeActionOutcome(
      message: label,
      undo: () => checkinRepo.clearCheckinForTask(task),
    );
  }

  /// Dismisses the check-in card for [task] in the current session without
  /// writing anything to SQLite (task still counts as completed).
  void dismissCheckin(DayTask task) {
    ref.read(homeDismissedCheckinKeysProvider.notifier).dismiss(task);
  }

  /// Hides the Fresh Start card for [periodKeys] (persisted on-device).
  Future<void> markFreshStartSeen(Iterable<String> periodKeys) {
    return ref
        .read(freshStartSeenPeriodsProvider.notifier)
        .markSeen(periodKeys);
  }
}
