import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_prompt_store.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dump_revamp_providers.g.dart';

/// Days of past tasks used to estimate dump task durations.
const int _historyDays = 28;

/// Whether the app runs on web (overridable in tests). Web has no local
/// notifications, so the evening dump prompt shows in-app instead.
@riverpod
bool isWebPlatform(Ref ref) => kIsWeb;

@Riverpod(keepAlive: true)
DumpPromptStore dumpPromptStore(Ref ref) => SharedPreferencesDumpPromptStore();

/// "Later" on the review card and "Not tonight" on the evening dump card.
@Riverpod(keepAlive: true)
class DumpPromptPrefs extends _$DumpPromptPrefs {
  @override
  Future<DumpPromptDates> build() => ref.watch(dumpPromptStoreProvider).load();

  /// Hides the review card until tomorrow.
  Future<void> hideReviewUntilTomorrow(DateTime today) => _update(
    (d) => DumpPromptDates(
      reviewHiddenOn: dateOnly(today),
      eveningDismissedOn: d.eveningDismissedOn,
    ),
  );

  /// Hides the evening dump card for [evening].
  Future<void> dismissEvening(DateTime evening) => _update(
    (d) => DumpPromptDates(
      reviewHiddenOn: d.reviewHiddenOn,
      eveningDismissedOn: dateOnly(evening),
    ),
  );

  Future<void> _update(DumpPromptDates Function(DumpPromptDates) change) async {
    final next = change(state.asData?.value ?? DumpPromptDates.none);
    state = AsyncData<DumpPromptDates>(next);
    await ref.read(dumpPromptStoreProvider).save(next);
  }
}

/// Past four weeks plus today and tomorrow: history for duration estimates
/// and today's free slots (tomorrow covers midnight-crossing tasks).
@riverpod
Stream<List<DayTask>> dumpReviewTasks(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  return ref
      .watch(taskRepositoryProvider)
      .watchRange(addDays(today, -_historyDays), addDays(today, 1));
}

@riverpod
Stream<List<TaskCheckinModel>> dumpReviewCheckins(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  return ref
      .watch(checkinRepositoryProvider)
      .watchCheckinsInRange(addDays(today, -_historyDays), today);
}

/// Calculated review summary for [scope], or `null` while loading.
@riverpod
DumpReviewSummary? dumpReviewSummary(Ref ref, DumpReviewScope scope) {
  final snapshot = ref.watch(dumpListSnapshotProvider).asData?.value;
  if (snapshot == null) return null;
  final clock = ref.watch(homeClockProvider);
  final history =
      ref.watch(dumpReviewTasksProvider).asData?.value ?? const <DayTask>[];
  final checkins =
      ref.watch(dumpReviewCheckinsProvider).asData?.value ??
      const <TaskCheckinModel>[];
  final resolver = DumpFit.durationResolverFromHistory(
    tasks: history,
    checkins: checkins,
  );
  final dumpTasks = snapshot.activeItems;

  switch (scope) {
    case DumpReviewScope.today:
      return DumpReviewSummary.forToday(
        today: clock.date,
        nowMinute: clock.minuteOfDay,
        tasks: history,
        dumpTasks: dumpTasks,
        durationResolver: resolver,
      );
    case DumpReviewScope.week:
      final weekStart = ref.watch(
        currentNudgeSettingsProvider.select((s) => s.weekStart),
      );
      final weekTasks =
          ref.watch(homeWeekTasksProvider).asData?.value ?? const <DayTask>[];
      return DumpReviewSummary.forWeek(
        today: clock.date,
        weekEnd: weekStart.endOfWeek(clock.date),
        tasks: weekTasks,
        dumpTasks: dumpTasks,
        durationResolver: resolver,
      );
  }
}

/// Whether the review card shows: tasks are waiting and "Later" wasn't
/// tapped today.
@riverpod
bool dumpReviewCardVisible(Ref ref) {
  final summary = ref.watch(dumpReviewSummaryProvider(DumpReviewScope.today));
  if (summary == null || summary.waitingCount == 0) return false;
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  final prefs = ref.watch(dumpPromptPrefsProvider).asData?.value;
  if (prefs == null) return false;
  return !prefs.isReviewHidden(today);
}

/// The wall-clock "now" in the user's time zone, at minute precision.
DateTime _nowWall(HomeClockSnapshot clock) => DateTime(
  clock.date.year,
  clock.date.month,
  clock.date.day,
  clock.minuteOfDay ~/ minutesPerHour,
  clock.minuteOfDay % minutesPerHour,
);

/// Whether the user's sleep task is found by its onboarding flag (Q37).
@riverpod
Stream<bool> sleepFlagInUse(Ref ref) =>
    ref.watch(taskRepositoryProvider).watchSleepFlagInUse();

/// Tonight's evening dump prompt (or the next one), from today's and
/// tomorrow's sleep tasks.
@riverpod
EveningDumpPrompt? upcomingEveningDumpPrompt(Ref ref) {
  final clock = ref.watch(homeClockProvider);
  final tasks =
      ref.watch(homeDayTasksProvider).asData?.value ?? const <DayTask>[];
  final flagInUse = ref.watch(sleepFlagInUseProvider).asData?.value ?? false;
  return nextEveningDumpPrompt(tasks, _nowWall(clock), flagInUse: flagInUse);
}

/// Whether Task Dump shows the evening dump card.
///
/// Shown when opened from the evening notification ([fromNotification]). On
/// web, which has no local notification, it also shows while the app is open
/// during the prompt window (30 min before Sleep until Sleep starts).
@riverpod
bool eveningDumpCardVisible(Ref ref, {required bool fromNotification}) {
  final enabled = ref.watch(
    currentNudgeSettingsProvider.select((s) => s.eveningDumpEnabled),
  );
  if (!enabled) return false;
  final clock = ref.watch(homeClockProvider);
  final prompt = ref.watch(upcomingEveningDumpPromptProvider);
  final prefs = ref.watch(dumpPromptPrefsProvider).asData?.value;
  if (prefs == null) return false;
  if (prefs.isEveningDismissed(prompt?.eveningDate ?? clock.date)) {
    return false;
  }
  if (fromNotification) return true;
  return ref.watch(isWebPlatformProvider) &&
      prompt != null &&
      prompt.isActiveAt(_nowWall(clock));
}

/// Live waiting dump task by id, or `null` once placed or deleted.
DumpTaskModel? findWaitingDumpTask(List<DumpTaskModel> active, String id) {
  for (final item in active) {
    if (item.id == id) return item;
  }
  return null;
}
