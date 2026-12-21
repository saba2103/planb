import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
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
  }) : anchorDate = dateOnly(anchorDate);

  final ChartsRangeKind rangeKind;
  final ChartsSubView subView;
  final DateTime anchorDate;

  ChartsDateRange get range => ChartsDateRange.forAnchor(rangeKind, anchorDate);

  ChartsFilterState copyWith({
    ChartsRangeKind? rangeKind,
    ChartsSubView? subView,
    DateTime? anchorDate,
  }) {
    return ChartsFilterState(
      rangeKind: rangeKind ?? this.rangeKind,
      subView: subView ?? this.subView,
      anchorDate: anchorDate ?? this.anchorDate,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChartsFilterState &&
          rangeKind == other.rangeKind &&
          subView == other.subView &&
          anchorDate == other.anchorDate;

  @override
  int get hashCode => Object.hash(rangeKind, subView, anchorDate);
}

/// Manages active Charts range (`Day` / `Week` / `Month`), sub-view
/// (`Overview` / `By label` / `Patterns`), and anchor date navigation.
@riverpod
class ChartsFilterController extends _$ChartsFilterController {
  @override
  ChartsFilterState build() {
    final today = ref.watch(homeClockProvider.select((s) => s.date));
    return ChartsFilterState(
      rangeKind: ChartsRangeKind.day,
      subView: ChartsSubView.overview,
      anchorDate: today,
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
      .watchRange(range.start, range.fetchEndDate);
}

/// Streams active check-ins for the active Charts range so skipped tasks are
/// excluded from completed totals and check-in breakdowns stay reactive.
@riverpod
Stream<List<TaskCheckinModel>> chartsRangeCheckins(Ref ref) {
  final range = ref.watch(chartsDateRangeProvider);
  return ref
      .watch(checkinRepositoryProvider)
      .watchCheckinsInRange(range.start, range.end);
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
    ),
  );
}
