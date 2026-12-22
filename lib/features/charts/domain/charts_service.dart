import 'dart:math' as math;

import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';

/// Pure-Dart domain service that computes all PlanB Charts series from resolved
/// [DayTask] occurrences (expanded repeats, applied exceptions/cancellations,
/// midnight-crossing rule, untimed counted on their day).
///
/// Dump tasks and todos are never counted as planned time. Cleared dump task
/// timestamps are counted only for `"Dump tasks cleared"` metrics.
class ChartsService {
  const ChartsService();

  /// Computes the active [ChartsViewSnapshot] for [range].
  ChartsViewSnapshot compute({
    required ChartsDateRange range,
    required Iterable<DayTask> tasks,
    required DateTime now,
    DayPolicy policy = const DayPolicy(),
    Iterable<DateTime> clearedDumpTimestamps = const <DateTime>[],
    Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
    WeekStart weekStart = WeekStart.monday,
  }) {
    switch (range.kind) {
      case ChartsRangeKind.day:
        return ChartsViewSnapshot.day(
          computeDay(
            date: range.start,
            tasks: tasks,
            now: now,
            policy: policy,
            clearedDumpTimestamps: clearedDumpTimestamps,
            checkins: checkins,
          ),
        );
      case ChartsRangeKind.week:
        return ChartsViewSnapshot.week(
          computeWeek(
            weekStart: range.start,
            tasks: tasks,
            now: now,
            policy: policy,
            clearedDumpTimestamps: clearedDumpTimestamps,
            checkins: checkins,
          ),
        );
      case ChartsRangeKind.month:
        return ChartsViewSnapshot.month(
          computeMonth(
            year: range.start.year,
            month: range.start.month,
            tasks: tasks,
            now: now,
            policy: policy,
            clearedDumpTimestamps: clearedDumpTimestamps,
            checkins: checkins,
            weekStart: weekStart,
          ),
        );
    }
  }

  /// Computes all Day charts for [date].
  ///
  /// Uses [DayBudget.compute] and [FreeSlots.compute] directly so Day chart
  /// totals are mathematically identical to Home's totals for the same day.
  DayChartData computeDay({
    required DateTime date,
    required Iterable<DayTask> tasks,
    required DateTime now,
    DayPolicy policy = const DayPolicy(),
    Iterable<DateTime> clearedDumpTimestamps = const <DateTime>[],
    Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
  }) {
    final targetDate = dateOnly(date);
    final range = ChartsDateRange.forAnchor(ChartsRangeKind.day, targetDate);
    final zonedNow = policy.toZoned(now);
    final today = DateTime.utc(zonedNow.year, zonedNow.month, zonedNow.day);
    final checkinIndex = CheckinIndex.fromCheckins(checkins);

    final byDate = _bucketTasksByDate(tasks);
    final dayTasks = byDate[targetDate] ?? const <DayTask>[];
    final nextDayTasks = byDate[addDays(targetDate, 1)] ?? const <DayTask>[];

    final combinedForBudget = nextDayTasks.isEmpty
        ? dayTasks
        : <DayTask>[...dayTasks, ...nextDayTasks];

    final budget = DayBudget.compute(
      date: targetDate,
      tasks: combinedForBudget,
      policy: policy,
    );
    final completion = computeCompletionSummary(
      tasks: dayTasks,
      now: zonedNow,
      from: targetDate,
      to: targetDate,
      checkinIndex: checkinIndex,
    );
    final checkinStats = computeCheckinCompletionStats(
      tasks: dayTasks,
      now: zonedNow,
      checkinIndex: checkinIndex,
      from: targetDate,
      to: targetDate,
    );
    final freeSlots = FreeSlots.compute(
      date: targetDate,
      tasks: dayTasks,
      countsTomorrow: budget.countsTomorrow,
    );
    final busyIntervals = _mergedTimedIntervalsForDay(
      dayTasks: dayTasks,
      countsTomorrow: budget.countsTomorrow,
    );
    final hourlyBins = _computeHourlyBins(busyIntervals);
    final labelBreakdown = computeLabelBreakdown(dayTasks);
    final clearedDumpCount = _countClearedInRange(
      timestamps: clearedDumpTimestamps,
      from: targetDate,
      to: targetDate,
      policy: policy,
    );

    return DayChartData(
      range: range,
      budget: budget,
      completion: completion,
      checkinStats: checkinStats,
      isToday: isSameCalendarDate(targetDate, today),
      isPast: targetDate.isBefore(today),
      isFuture: targetDate.isAfter(today),
      labelBreakdown: labelBreakdown,
      hourlyBins: hourlyBins,
      freeSlots: freeSlots,
      freeBlocksSummary: _formatFreeBlocksSummary(freeSlots),
      clearedDumpCount: clearedDumpCount,
      radial: computeDayRadial(
        dayTasks: dayTasks,
        tomorrowTasks: nextDayTasks,
        isToday: isSameCalendarDate(targetDate, today),
        now: zonedNow,
      ),
    );
  }

  /// Computes all Week charts for the 7-day week starting on [weekStart].
  ///
  /// When [includeReview] is `true`, also computes the R6 weekly review of the
  /// previous week (from tasks loaded before [weekStart]).
  WeekChartData computeWeek({
    required DateTime weekStart,
    required Iterable<DayTask> tasks,
    required DateTime now,
    DayPolicy policy = const DayPolicy(),
    Iterable<DateTime> clearedDumpTimestamps = const <DateTime>[],
    Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
    bool includeReview = true,
    String periodLabel = 'this week',
    String previousPeriodLabel = 'last week',
  }) {
    final checkinList = checkins is List<TaskCheckinModel>
        ? checkins
        : checkins.toList(growable: false);
    final taskList = tasks is List<DayTask>
        ? tasks
        : tasks.toList(growable: false);
    final range = ChartsDateRange(
      kind: ChartsRangeKind.week,
      start: weekStart,
      end: addDays(weekStart, 6),
    );
    final zonedNow = policy.toZoned(now);
    final today = DateTime.utc(zonedNow.year, zonedNow.month, zonedNow.day);
    final checkinIndex = CheckinIndex.fromCheckins(checkinList);

    final byDate = _bucketTasksByDate(taskList);
    final days = <ChartDaySummary>[];
    final inRangeTasks = <DayTask>[];

    var plannedMin = 0;
    var fixedMin = 0;
    var flexibleMin = 0;
    var availableMin = 0;
    var totalTaskCount = 0;

    for (var i = 0; i < 7; i++) {
      final date = addDays(range.start, i);
      final dayTasks = byDate[date] ?? const <DayTask>[];
      final nextDayTasks = byDate[addDays(date, 1)] ?? const <DayTask>[];
      inRangeTasks.addAll(dayTasks);

      final combined = nextDayTasks.isEmpty
          ? dayTasks
          : <DayTask>[...dayTasks, ...nextDayTasks];
      final budget = DayBudget.compute(
        date: date,
        tasks: combined,
        policy: policy,
      );
      final completion = computeCompletionSummary(
        tasks: dayTasks,
        now: zonedNow,
        from: date,
        to: date,
        checkinIndex: checkinIndex,
      );

      plannedMin += budget.plannedMin;
      fixedMin += budget.fixedMin;
      flexibleMin += budget.flexibleMin;
      availableMin += budget.availableMin;
      totalTaskCount += budget.taskCount;

      days.add(
        ChartDaySummary(
          date: date,
          budget: budget,
          completion: completion,
          isToday: isSameCalendarDate(date, today),
          isFuture: date.isAfter(today),
        ),
      );
    }

    final totalCompletion = computeCompletionSummary(
      tasks: inRangeTasks,
      now: zonedNow,
      from: range.start,
      to: range.end,
      checkinIndex: checkinIndex,
    );
    final checkinStats = computeCheckinCompletionStats(
      tasks: inRangeTasks,
      now: zonedNow,
      checkinIndex: checkinIndex,
      from: range.start,
      to: range.end,
    );
    final labelBreakdown = computeLabelBreakdown(inRangeTasks);
    final prevRange = range.previous();
    final clearedDumpCount = _countClearedInRange(
      timestamps: clearedDumpTimestamps,
      from: range.start,
      to: range.end,
      policy: policy,
    );
    final prevClearedDumpCount = _countClearedInRange(
      timestamps: clearedDumpTimestamps,
      from: prevRange.start,
      to: prevRange.end,
      policy: policy,
    );
    final patterns = computePatterns(
      range: range,
      days: days,
      tasksByDate: byDate,
      clearedDumpCount: clearedDumpCount,
      prevClearedDumpCount: prevClearedDumpCount,
      periodLabel: periodLabel,
      previousPeriodLabel: previousPeriodLabel,
      firstWeekday: range.start.weekday,
    );

    final historyTasks = taskList
        .where((t) => !t.date.isAfter(range.end))
        .toList(growable: false);
    final realism = computePlanRealism(
      weekStats: checkinStats,
      weekTasks: inRangeTasks,
      historyTasks: historyTasks,
      checkins: checkinList,
      checkinIndex: checkinIndex,
      now: zonedNow,
    );

    WeeklyReviewData? weeklyReview;
    if (includeReview) {
      final prev = computeWeek(
        weekStart: prevRange.start,
        tasks: taskList,
        now: now,
        policy: policy,
        clearedDumpTimestamps: clearedDumpTimestamps,
        checkins: checkinList,
        includeReview: false,
        periodLabel: 'last week',
        previousPeriodLabel: 'the week before',
      );
      final prevTasks = <DayTask>[
        for (var i = 0; i < 7; i++) ...?byDate[addDays(prevRange.start, i)],
      ];
      weeklyReview = WeeklyReviewData(
        range: prev.range,
        plannedMin: prev.plannedMin,
        dumpPlacedCount: prev.clearedDumpCount,
        realism: prev.realism!,
        repeats: computeRepeatsKept(
          weekTasks: prevTasks,
          checkinIndex: checkinIndex,
          now: zonedNow,
        ),
        insights: prev.patterns.insights,
      );
    }

    return WeekChartData(
      range: range,
      days: days,
      plannedMin: plannedMin,
      fixedMin: fixedMin,
      flexibleMin: flexibleMin,
      availableMin: availableMin,
      totalTaskCount: totalTaskCount,
      totalCompletion: totalCompletion,
      checkinStats: checkinStats,
      labelBreakdown: labelBreakdown,
      availableTrendInsight: _computeAvailableTrendInsight(
        days: days,
        totalTaskCount: totalTaskCount,
      ),
      patterns: patterns,
      clearedDumpCount: clearedDumpCount,
      prevClearedDumpCount: prevClearedDumpCount,
      intensity: computeWeekIntensity(
        dates: [for (final d in days) d.date],
        tasksByDate: byDate,
      ),
      realism: realism,
      weeklyReview: weeklyReview,
    );
  }

  /// Computes all Month charts for [year]/[month] in a single O(N) pass.
  MonthChartData computeMonth({
    required int year,
    required int month,
    required Iterable<DayTask> tasks,
    required DateTime now,
    DayPolicy policy = const DayPolicy(),
    Iterable<DateTime> clearedDumpTimestamps = const <DateTime>[],
    Iterable<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
    WeekStart weekStart = WeekStart.monday,
  }) {
    final range = ChartsDateRange.forAnchor(
      ChartsRangeKind.month,
      DateTime.utc(year, month),
    );
    final zonedNow = policy.toZoned(now);
    final today = DateTime.utc(zonedNow.year, zonedNow.month, zonedNow.day);
    final checkinIndex = CheckinIndex.fromCheckins(checkins);

    final byDate = _bucketTasksByDate(tasks);
    final days = <ChartDaySummary>[];
    final inRangeTasks = <DayTask>[];

    var totalPlannedMin = 0;
    var totalFixedMin = 0;
    var totalFlexibleMin = 0;
    var totalAvailableMin = 0;
    var totalTaskCount = 0;
    ChartDaySummary? busiestDay;

    final dayCount = range.dayCount;
    for (var i = 0; i < dayCount; i++) {
      final date = addDays(range.start, i);
      final dayTasks = byDate[date] ?? const <DayTask>[];
      final nextDayTasks = byDate[addDays(date, 1)] ?? const <DayTask>[];
      inRangeTasks.addAll(dayTasks);

      final combined = nextDayTasks.isEmpty
          ? dayTasks
          : <DayTask>[...dayTasks, ...nextDayTasks];
      final budget = DayBudget.compute(
        date: date,
        tasks: combined,
        policy: policy,
      );
      final completion = computeCompletionSummary(
        tasks: dayTasks,
        now: zonedNow,
        from: date,
        to: date,
        checkinIndex: checkinIndex,
      );

      totalPlannedMin += budget.plannedMin;
      totalFixedMin += budget.fixedMin;
      totalFlexibleMin += budget.flexibleMin;
      totalAvailableMin += budget.availableMin;
      totalTaskCount += budget.taskCount;

      final summary = ChartDaySummary(
        date: date,
        budget: budget,
        completion: completion,
        isToday: isSameCalendarDate(date, today),
        isFuture: date.isAfter(today),
      );
      days.add(summary);

      if (budget.plannedMin > 0 &&
          (busiestDay == null ||
              budget.plannedMin > busiestDay.budget.plannedMin)) {
        busiestDay = summary;
      }
    }

    final avgPlannedMin = dayCount == 0
        ? 0
        : (totalPlannedMin / dayCount).round();
    final avgFreeMin = dayCount == 0
        ? 0
        : (totalAvailableMin / dayCount).round();
    final fixedPercent = totalPlannedMin == 0
        ? 0
        : (totalFixedMin * 100 / totalPlannedMin).round();
    final flexiblePercent = totalPlannedMin == 0 ? 0 : 100 - fixedPercent;

    final weeklyBuckets = <MonthWeekBucket>[];
    for (var startIdx = 0; startIdx < days.length; startIdx += 7) {
      final endIdx = math.min(startIdx + 7, days.length);
      var bucketFixed = 0;
      var bucketFlexible = 0;
      var bucketAvailable = 0;
      var bucketBudget = 0;
      for (var j = startIdx; j < endIdx; j++) {
        final b = days[j].budget;
        bucketFixed += b.fixedMin;
        bucketFlexible += b.flexibleMin;
        bucketAvailable += b.availableMin;
        bucketBudget += b.budgetMin;
      }
      weeklyBuckets.add(
        MonthWeekBucket(
          weekNumber: (startIdx ~/ 7) + 1,
          startDate: days[startIdx].date,
          endDate: days[endIdx - 1].date,
          fixedMin: bucketFixed,
          flexibleMin: bucketFlexible,
          availableMin: bucketAvailable,
          budgetMin: bucketBudget,
        ),
      );
    }

    final checkinStats = computeCheckinCompletionStats(
      tasks: inRangeTasks,
      now: zonedNow,
      checkinIndex: checkinIndex,
      from: range.start,
      to: range.end,
    );
    final labelBreakdown = computeLabelBreakdown(inRangeTasks);
    final prevRange = range.previous();
    final clearedDumpCount = _countClearedInRange(
      timestamps: clearedDumpTimestamps,
      from: range.start,
      to: range.end,
      policy: policy,
    );
    final prevClearedDumpCount = _countClearedInRange(
      timestamps: clearedDumpTimestamps,
      from: prevRange.start,
      to: prevRange.end,
      policy: policy,
    );
    final patterns = computePatterns(
      range: range,
      days: days,
      tasksByDate: byDate,
      clearedDumpCount: clearedDumpCount,
      prevClearedDumpCount: prevClearedDumpCount,
      firstWeekday: weekStart.isoWeekday,
    );

    return MonthChartData(
      range: range,
      checkinStats: checkinStats,
      leadingEmptyCells: (range.start.weekday - weekStart.isoWeekday) % 7,
      firstWeekday: weekStart.isoWeekday,
      days: days,
      totalPlannedMin: totalPlannedMin,
      totalFixedMin: totalFixedMin,
      totalFlexibleMin: totalFlexibleMin,
      totalAvailableMin: totalAvailableMin,
      totalTaskCount: totalTaskCount,
      avgPlannedMin: avgPlannedMin,
      avgFreeMin: avgFreeMin,
      fixedPercent: fixedPercent,
      flexiblePercent: flexiblePercent,
      busiestDay: busiestDay,
      clearedDumpCount: clearedDumpCount,
      prevClearedDumpCount: prevClearedDumpCount,
      weeklyBuckets: weeklyBuckets,
      labelBreakdown: labelBreakdown,
      patterns: patterns,
    );
  }

  /// Aggregates [tasks] by label, sorted descending by planned duration with
  /// `"No label"` placed last.
  List<LabelBreakdownEntry> computeLabelBreakdown(Iterable<DayTask> tasks) {
    final buckets = <String, _MutableLabelBucket>{};
    var totalPlannedMin = 0;

    for (final task in tasks) {
      totalPlannedMin += task.durationMin;
      final label = task.label;
      final key = label?.id ?? '__no_label__';
      buckets.putIfAbsent(
          key,
          () => _MutableLabelBucket(
            labelId: label?.id,
            name: label?.name ?? 'No label',
            colourKey: label?.colourKey,
            isNoLabel: label == null,
          ),
        )
        ..minutes += task.durationMin
        ..taskCount += 1;
    }

    if (buckets.isEmpty) {
      return const <LabelBreakdownEntry>[];
    }

    final entries =
        buckets.values
            .map(
              (b) => LabelBreakdownEntry(
                labelId: b.labelId,
                name: b.name,
                colourKey: b.colourKey,
                minutes: b.minutes,
                taskCount: b.taskCount,
                share: totalPlannedMin == 0 ? 0.0 : b.minutes / totalPlannedMin,
                isNoLabel: b.isNoLabel,
              ),
            )
            .toList()
          ..sort((a, b) {
            if (a.isNoLabel != b.isNoLabel) {
              return a.isNoLabel ? 1 : -1;
            }
            final byMin = b.minutes.compareTo(a.minutes);
            if (byMin != 0) return byMin;
            return a.name.toLowerCase().compareTo(b.name.toLowerCase());
          });

    return List<LabelBreakdownEntry>.unmodifiable(entries);
  }

  /// Computes the 6×7 (`hour × weekday`) planned-density matrix and calm
  /// deterministic insights for a multi-day range.
  PatternsData computePatterns({
    required ChartsDateRange range,
    required List<ChartDaySummary> days,
    required Map<DateTime, List<DayTask>> tasksByDate,
    required int clearedDumpCount,
    required int prevClearedDumpCount,
    String? periodLabel,
    String? previousPeriodLabel,
    int firstWeekday = DateTime.monday,
  }) {
    const windows = PatternTimeWindow.standard;
    final sumFractions = List<List<double>>.generate(
      windows.length,
      (_) => List<double>.filled(7, 0),
    );
    final weekdayCounts = List<int>.filled(7, 0);
    final weekdayFlexibleSum = List<int>.filled(7, 0);

    for (final day in days) {
      final col = day.weekday - DateTime.monday;
      weekdayCounts[col] += 1;
      weekdayFlexibleSum[col] += day.budget.flexibleMin;

      final dayTasks = tasksByDate[day.date] ?? const <DayTask>[];
      final intervals = _mergedTimedIntervalsForDay(
        dayTasks: dayTasks,
        countsTomorrow: day.budget.countsTomorrow,
      );

      for (final window in windows) {
        final busyMin = _intersectMinutes(
          intervals,
          window.startMinute,
          window.endMinute,
        );
        sumFractions[window.index][col] += busyMin / window.durationMin;
      }
    }

    final rows = <List<PatternCell>>[];
    for (final window in windows) {
      final row = <PatternCell>[];
      for (var col = 0; col < 7; col++) {
        final count = weekdayCounts[col];
        final avg = count == 0
            ? 0.0
            : (sumFractions[window.index][col] / count).clamp(0.0, 1.0);
        row.add(
          PatternCell(
            windowIndex: window.index,
            weekday: DateTime.monday + col,
            averageBusyFraction: avg,
            sampleDays: count,
          ),
        );
      }
      rows.add(row);
    }

    final insights = _buildPatternInsights(
      range: range,
      rows: rows,
      weekdayCounts: weekdayCounts,
      weekdayFlexibleSum: weekdayFlexibleSum,
      clearedDumpCount: clearedDumpCount,
      prevClearedDumpCount: prevClearedDumpCount,
      periodLabel: periodLabel,
      previousPeriodLabel: previousPeriodLabel,
    );

    // Columns start on the user's week start (Q53, Q48). Insights above are
    // computed in Monday order so their wording doesn't depend on it.
    final shift = (firstWeekday - DateTime.monday) % 7;
    final orderedRows = <List<PatternCell>>[
      for (final row in rows)
        <PatternCell>[for (var i = 0; i < 7; i++) row[(shift + i) % 7]],
    ];

    return PatternsData(rows: orderedRows, insights: insights);
  }

  static Map<DateTime, List<DayTask>> _bucketTasksByDate(
    Iterable<DayTask> tasks,
  ) {
    final map = <DateTime, List<DayTask>>{};
    for (final task in tasks) {
      final d = dateOnly(task.date);
      map.putIfAbsent(d, () => <DayTask>[]).add(task);
    }
    return map;
  }

  static List<(int, int)> _mergedTimedIntervalsForDay({
    required List<DayTask> dayTasks,
    required List<DayTask> countsTomorrow,
  }) {
    final raw = <(int, int)>[];

    void addClamped(int start, int end) {
      final s = start.clamp(0, minutesPerDay);
      final e = end.clamp(0, minutesPerDay);
      if (e > s) raw.add((s, e));
    }

    for (final task in dayTasks) {
      if (!task.isTimed) continue;
      addClamped(task.startMinute!, task.endMinute!);
    }
    for (final task in countsTomorrow) {
      if (!task.isTimed || task.startMinute! >= 0) continue;
      addClamped(minutesPerDay + task.startMinute!, minutesPerDay);
    }

    if (raw.isEmpty) return const <(int, int)>[];

    raw.sort((a, b) {
      final cmp = a.$1.compareTo(b.$1);
      return cmp != 0 ? cmp : a.$2.compareTo(b.$2);
    });

    final merged = <(int, int)>[];
    var curStart = raw.first.$1;
    var curEnd = raw.first.$2;
    for (var i = 1; i < raw.length; i++) {
      final next = raw[i];
      if (next.$1 <= curEnd) {
        curEnd = math.max(curEnd, next.$2);
      } else {
        merged.add((curStart, curEnd));
        curStart = next.$1;
        curEnd = next.$2;
      }
    }
    merged.add((curStart, curEnd));
    return merged;
  }

  static int _intersectMinutes(
    List<(int, int)> mergedIntervals,
    int windowStart,
    int windowEnd,
  ) {
    var total = 0;
    for (final interval in mergedIntervals) {
      if (interval.$2 <= windowStart) continue;
      if (interval.$1 >= windowEnd) break;
      final s = math.max(interval.$1, windowStart);
      final e = math.min(interval.$2, windowEnd);
      if (e > s) total += e - s;
    }
    return total;
  }

  static List<HourlyAvailabilityBin> _computeHourlyBins(
    List<(int, int)> mergedIntervals,
  ) {
    return List<HourlyAvailabilityBin>.generate(24, (hour) {
      final start = hour * minutesPerHour;
      final end = start + minutesPerHour;
      final busyMin = _intersectMinutes(mergedIntervals, start, end);
      return HourlyAvailabilityBin(
        hour: hour,
        busyMin: busyMin,
        freeMin: minutesPerHour - busyMin,
      );
    }, growable: false);
  }

  static String _formatFreeBlocksSummary(List<FreeSlot> slots) {
    if (slots.isEmpty) {
      return 'No open timed blocks left.';
    }
    if (slots.length == 1 &&
        slots.first.startMinute == 0 &&
        slots.first.endMinute == minutesPerDay) {
      return 'All day open: 12 AM \u2013 12 AM';
    }
    // Prefer blocks >= 30m when there are many tiny gaps, otherwise show all.
    final meaningful = slots.where((s) => s.length >= 30).toList();
    final chosen = meaningful.isNotEmpty ? meaningful : slots;
    if (chosen.length == 1) {
      final s = chosen.first;
      return 'Free block: ${formatTimeRange(s.startMinute, s.endMinute)}';
    }
    if (chosen.length == 2) {
      final a = chosen[0];
      final b = chosen[1];
      return 'Free blocks: ${formatTimeRange(a.startMinute, a.endMinute)} '
          'and ${formatTimeRange(b.startMinute, b.endMinute)}';
    }
    final a = chosen[0];
    final b = chosen[1];
    final extra = chosen.length - 2;
    return 'Free blocks: ${formatTimeRange(a.startMinute, a.endMinute)}, '
        '${formatTimeRange(b.startMinute, b.endMinute)} and $extra more';
  }

  static int _countClearedInRange({
    required Iterable<DateTime> timestamps,
    required DateTime from,
    required DateTime to,
    required DayPolicy policy,
  }) {
    final start = dateOnly(from);
    final end = dateOnly(to);
    var count = 0;
    for (final ts in timestamps) {
      final zoned = policy.toZoned(ts);
      final day = DateTime.utc(zoned.year, zoned.month, zoned.day);
      if (!day.isBefore(start) && !day.isAfter(end)) {
        count += 1;
      }
    }
    return count;
  }

  static String _computeAvailableTrendInsight({
    required List<ChartDaySummary> days,
    required int totalTaskCount,
  }) {
    if (totalTaskCount == 0 || days.isEmpty) {
      return 'Add tasks to see your available-time trend.';
    }
    var weekdaySum = 0;
    var weekdayCount = 0;
    var weekendSum = 0;
    var weekendCount = 0;
    ChartDaySummary? bestDay;
    var minAvailable = minutesPerDay + 1;

    for (final day in days) {
      final avail = day.budget.availableMin;
      if (bestDay == null || avail > bestDay.budget.availableMin) {
        bestDay = day;
      }
      if (avail < minAvailable) {
        minAvailable = avail;
      }
      if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
        weekendSum += avail;
        weekendCount += 1;
      } else {
        weekdaySum += avail;
        weekdayCount += 1;
      }
    }

    if (weekdayCount > 0 && weekendCount > 0) {
      final weekdayAvg = weekdaySum / weekdayCount;
      final weekendAvg = weekendSum / weekendCount;
      if (weekendAvg > weekdayAvg + 30) {
        return 'You keep the most free time on weekends.';
      }
    }

    if (bestDay != null && bestDay.budget.availableMin - minAvailable >= 60) {
      return 'Most free time on ${weekdayFullName(bestDay.weekday)} '
          '(${formatDurationLower(bestDay.budget.availableMin)}).';
    }
    return 'Your free time stays steady across the week.';
  }

  static List<PatternInsight> _buildPatternInsights({
    required ChartsDateRange range,
    required List<List<PatternCell>> rows,
    required List<int> weekdayCounts,
    required List<int> weekdayFlexibleSum,
    required int clearedDumpCount,
    required int prevClearedDumpCount,
    String? periodLabel,
    String? previousPeriodLabel,
  }) {
    final insights = <PatternInsight>[];

    // 1. Flexible time rhythm across weekdays.
    var minCol = -1;
    var maxCol = -1;
    var minFlexAvg = double.infinity;
    var maxFlexAvg = -1.0;

    for (var col = 0; col < 7; col++) {
      final count = weekdayCounts[col];
      if (count == 0) continue;
      final avg = weekdayFlexibleSum[col] / count;
      if (avg < minFlexAvg) {
        minFlexAvg = avg;
        minCol = col;
      }
      if (avg > maxFlexAvg) {
        maxFlexAvg = avg;
        maxCol = col;
      }
    }

    if (minCol >= 0 && maxCol >= 0) {
      final minMin = minFlexAvg.round();
      final maxMin = maxFlexAvg.round();
      final minWeekday = DateTime.monday + minCol;
      final maxWeekday = DateTime.monday + maxCol;
      final isMidweek =
          minWeekday == DateTime.tuesday ||
          minWeekday == DateTime.wednesday ||
          minWeekday == DateTime.thursday;
      if (maxMin - minMin >= 30 && isMidweek) {
        insights.add(
          PatternInsight(
            kind: PatternInsightKind.flexibleRhythm,
            title: 'Your Flexible time shrinks midweek',
            subtitle:
                '${weekdayFullName(minWeekday)} has only '
                '${formatDurationLower(minMin)} Flexible on average.',
          ),
        );
      } else if (maxMin - minMin >= 30) {
        insights.add(
          PatternInsight(
            kind: PatternInsightKind.flexibleRhythm,
            title: 'Lightest Flexible day: ${weekdayFullName(minWeekday)}',
            subtitle:
                '${formatDurationLower(minMin)} on '
                '${weekdayFullName(minWeekday)} vs '
                '${formatDurationLower(maxMin)} on '
                '${weekdayFullName(maxWeekday)}.',
          ),
        );
      } else {
        insights.add(
          PatternInsight(
            kind: PatternInsightKind.flexibleRhythm,
            title: 'Steady Flexible balance',
            subtitle:
                'You average ${formatDurationLower(minMin)} Flexible per day '
                'in this period.',
          ),
        );
      }
    }

    // 2. Best open window (prefer daytime windows 6a..6p over 9p on ties).
    const windows = PatternTimeWindow.standard;
    var bestWindow = windows.first;
    var lowestBusy = double.infinity;
    for (final window in windows) {
      final row = rows[window.index];
      var sum = 0.0;
      var count = 0;
      for (final cell in row) {
        if (cell.sampleDays > 0) {
          sum += cell.averageBusyFraction;
          count += 1;
        }
      }
      if (count == 0) continue;
      final avgBusy = sum / count;
      final isLateNight = window.index == windows.length - 1;
      final epsilon = isLateNight ? 0.05 : 0.0;
      if (avgBusy + epsilon < lowestBusy) {
        lowestBusy = avgBusy + epsilon;
        bestWindow = window;
      }
    }
    insights.add(
      PatternInsight(
        kind: PatternInsightKind.freeWindow,
        title: 'Most free time: ${bestWindow.rangeLabel}',
        subtitle: 'Good window for dump tasks.',
      ),
    );

    // 3. Dump tasks cleared insight.
    final isMonth = range.kind == ChartsRangeKind.month;
    final period = periodLabel ?? (isMonth ? 'this month' : 'this week');
    final prevLabel =
        previousPeriodLabel ?? (isMonth ? 'last month' : 'last week');
    final delta = clearedDumpCount - prevClearedDumpCount;
    final String dumpSubtitle;
    if (clearedDumpCount == 0 && prevClearedDumpCount == 0) {
      dumpSubtitle = 'Convert dump tasks to schedule them.';
    } else if (delta > 0) {
      dumpSubtitle = '$delta more than $prevLabel.';
    } else if (delta < 0) {
      dumpSubtitle = '${-delta} fewer than $prevLabel.';
    } else {
      dumpSubtitle = 'Same as $prevLabel.';
    }
    insights.add(
      PatternInsight(
        kind: PatternInsightKind.dumpCleared,
        title: 'Dump tasks cleared: $clearedDumpCount $period',
        subtitle: dumpSubtitle,
      ),
    );

    return insights;
  }
}

class _MutableLabelBucket {
  _MutableLabelBucket({
    required this.labelId,
    required this.name,
    required this.colourKey,
    required this.isNoLabel,
  });

  final String? labelId;
  final String name;
  final String? colourKey;
  final bool isNoLabel;
  int minutes = 0;
  int taskCount = 0;
}
