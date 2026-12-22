import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'charts_providers.g.dart';

/// Pure-Dart [ChartsService] provider.
@riverpod
ChartsService chartsService(Ref ref) => const ChartsService();

/// Interactive range and sub-view state for the Charts tab.
@immutable
class ChartsFilterState {
  ChartsFilterState({
    required this.rangeKind,
    required this.subView,
    required DateTime anchorDate,
    this.reviewRequested = false,
    this.weekStart = WeekStart.monday,
  }) : anchorDate = dateOnly(anchorDate);

  final ChartsRangeKind rangeKind;
  final ChartsSubView subView;
  final DateTime anchorDate;

  /// `true` when the weekly review was opened explicitly (e.g. from Home's
  /// fresh-start card) so it shows on any day, not only Mondays.
  final bool reviewRequested;

  /// First day of the week from `profiles.week_start`.
  final WeekStart weekStart;

  ChartsDateRange get range =>
      ChartsDateRange.forAnchor(rangeKind, anchorDate, weekStart: weekStart);

  /// Whether Week > Overview shows the R6 weekly review for [today]: the
  /// viewed week is the current week and today is the first day of the week
  /// ([weekStart]) or it was requested.
  bool showsWeeklyReview(DateTime today) =>
      rangeKind == ChartsRangeKind.week &&
      subView == ChartsSubView.overview &&
      range.contains(today) &&
      (reviewRequested || weekStart.isStartDay(today));

  ChartsFilterState copyWith({
    ChartsRangeKind? rangeKind,
    ChartsSubView? subView,
    DateTime? anchorDate,
    bool? reviewRequested,
    WeekStart? weekStart,
  }) {
    return ChartsFilterState(
      rangeKind: rangeKind ?? this.rangeKind,
      subView: subView ?? this.subView,
      anchorDate: anchorDate ?? this.anchorDate,
      reviewRequested: reviewRequested ?? this.reviewRequested,
      weekStart: weekStart ?? this.weekStart,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChartsFilterState &&
          rangeKind == other.rangeKind &&
          subView == other.subView &&
          anchorDate == other.anchorDate &&
          reviewRequested == other.reviewRequested &&
          weekStart == other.weekStart;

  @override
  int get hashCode =>
      Object.hash(rangeKind, subView, anchorDate, reviewRequested, weekStart);
}

/// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
/// (`Overview` / `By label` / `Patterns`), and anchor date navigation.
@riverpod
class ChartsFilterController extends _$ChartsFilterController {
  @override
  ChartsFilterState build() {
    final today = ref.watch(homeClockProvider.select((s) => s.date));
    // Follow Settings › Week starts on without resetting the current view.
    ref.listen(currentNudgeSettingsProvider.select((s) => s.weekStart), (
      _,
      next,
    ) {
      state = state.copyWith(weekStart: next);
    });
    return ChartsFilterState(
      rangeKind: ChartsRangeKind.day,
      subView: ChartsSubView.overview,
      anchorDate: today,
      weekStart: ref.read(currentNudgeSettingsProvider).weekStart,
    );
  }

  void setRangeKind(ChartsRangeKind kind) {
    if (state.rangeKind == kind) return;
    state = state.copyWith(
      rangeKind: kind,
      subView: kind == ChartsRangeKind.day
          ? ChartsSubView.overview
          : state.subView,
    );
  }

  void setSubView(ChartsSubView subView) {
    if (state.subView == subView) return;
    state = state.copyWith(subView: subView);
  }

  void goPrevious() {
    final prev = state.range.previous();
    state = state.copyWith(anchorDate: prev.start);
  }

  void goNext() {
    final next = state.range.next();
    state = state.copyWith(anchorDate: next.start);
  }

  /// Opens Week > Overview on the current week with the weekly review shown.
  void openWeeklyReview() {
    final today = ref.read(homeClockProvider).date;
    state = ChartsFilterState(
      rangeKind: ChartsRangeKind.week,
      subView: ChartsSubView.overview,
      anchorDate: today,
      reviewRequested: true,
      weekStart: state.weekStart,
    );
  }

  void goToToday() {
    final today = ref.read(homeClockProvider).date;
    state = state.copyWith(anchorDate: today);
  }

  void goToDate(DateTime date, {ChartsRangeKind? rangeKind}) {
    final nextKind = rangeKind ?? state.rangeKind;
    state = ChartsFilterState(
      rangeKind: nextKind,
      subView: nextKind == ChartsRangeKind.day
          ? ChartsSubView.overview
          : state.subView,
      anchorDate: dateOnly(date),
      weekStart: state.weekStart,
    );
  }
}

/// Active inclusive [ChartsDateRange] derived from
/// [chartsFilterControllerProvider].
@riverpod
ChartsDateRange chartsDateRange(Ref ref) {
  return ref.watch(chartsFilterControllerProvider.select((s) => s.range));
}

/// Streams resolved [DayTask] occurrences for the active Charts range plus one
/// trailing day so midnight-crossing `countsTomorrow` tasks are preserved.
@riverpod
Stream<List<DayTask>> chartsRangeTasks(Ref ref) {
  final range = ref.watch(chartsDateRangeProvider);
  return ref
      .watch(taskRepositoryProvider)
      .watchRange(range.fetchStartDate, range.fetchEndDate);
}

/// Streams active check-ins for the active Charts range so skipped tasks are
/// excluded from completed totals and check-in breakdowns stay reactive.
@riverpod
Stream<List<TaskCheckinModel>> chartsRangeCheckins(Ref ref) {
  final range = ref.watch(chartsDateRangeProvider);
  return ref
      .watch(checkinRepositoryProvider)
      .watchCheckinsInRange(range.fetchStartDate, range.end);
}

/// Streams UTC `cleared_at` timestamps of cleared dump tasks for Charts
/// `"Dump tasks cleared"` metrics.
@riverpod
Stream<List<DateTime>> chartsClearedDumpTimestamps(Ref ref) {
  return ref.watch(dumpTaskRepositoryProvider).watchClearedDumpTimestamps();
}

/// Computed [ChartsViewSnapshot] for the active Charts range, re-evaluated
/// reactively whenever local tasks, check-ins, cleared dump tasks, clock
/// minute, or filter range changes.
@riverpod
AsyncValue<ChartsViewSnapshot> chartsViewSnapshot(Ref ref) {
  final range = ref.watch(chartsDateRangeProvider);
  final service = ref.watch(chartsServiceProvider);
  final policy = ref.watch(homeDayPolicyProvider);
  final clock = ref.watch(clockProvider);
  // Watch minute-level HomeClock so completion updates as task end times pass.
  ref.watch(homeClockProvider);

  final tasksAsync = ref.watch(chartsRangeTasksProvider);
  final checkins =
      ref.watch(chartsRangeCheckinsProvider).asData?.value ??
      const <TaskCheckinModel>[];
  final clearedDumpTimestamps =
      ref.watch(chartsClearedDumpTimestampsProvider).asData?.value ??
      const <DateTime>[];

  return tasksAsync.whenData(
    (tasks) => service.compute(
      range: range,
      tasks: tasks,
      now: clock.now(),
      policy: policy,
      clearedDumpTimestamps: clearedDumpTimestamps,
      checkins: checkins,
      weekStart: ref.watch(
        chartsFilterControllerProvider.select((s) => s.weekStart),
      ),
    ),
  );
}

/// Number of active (not cleared) dump tasks, for the weekly review's
/// "N dump tasks waiting" chip.
@riverpod
Stream<int> chartsWaitingDumpCount(Ref ref) {
  return ref
      .watch(dumpTaskRepositoryProvider)
      .watchDumpTasks()
      .map((tasks) => tasks.length);
}

/// Local-first writes triggered from Charts.
@riverpod
class ChartsActionsController extends _$ChartsActionsController {
  @override
  void build() {}

  /// Sets a repeat's length to [durationMin] from today on. Past occurrences
  /// keep their planned length (uses the "This and following tasks" scope).
  ///
  /// Returns `false` when the series can't be found.
  // PRODUCT-QUESTION: "Plan 1h 20m" changes this and following tasks from
  // today, so past weeks keep their numbers. Should it change all tasks?
  Future<bool> planRepeatLength({
    required String seriesId,
    required int durationMin,
  }) async {
    final series = await ref
        .read(taskSeriesRepositoryProvider)
        .getTaskSeries(seriesId);
    if (series == null) return false;
    final taskRepo = ref.read(taskRepositoryProvider);
    final today = ref.read(homeClockProvider).date;
    final from = today.isBefore(series.startsOn) ? series.startsOn : today;
    final plan = SeriesEditor.planEdit(
      series: series,
      occurrenceDate: from,
      scope: SeriesEditScope.thisAndFollowing,
      changes: SeriesTaskChanges(
        title: series.title,
        kind: series.kind,
        durationMin: durationMin,
        labelId: series.labelId,
        startMinute: series.startMinute,
        remindOffsetMin: series.remindOffsetMin,
      ),
      clock: ref.read(clockProvider),
      idGenerator: ref.read(idGeneratorProvider),
      existingExceptions: await taskRepo.getExceptionsForSeries(seriesId),
    );
    await taskRepo.applySeriesMutationPlan(plan);
    return true;
  }
}
