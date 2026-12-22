import 'package:meta/meta.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/settings/domain/week_start.dart';

/// Time-range selector for the Charts tab.
enum ChartsRangeKind { day, week, month }

/// Sub-view selector shown on Week and Month ranges (`Overview`, `By label`,
/// `Patterns`).
enum ChartsSubView { overview, byLabel, patterns }

/// Inclusive calendar date range for a Charts query.
@immutable
class ChartsDateRange {
  ChartsDateRange({
    required this.kind,
    required DateTime start,
    required DateTime end,
  }) : start = dateOnly(start),
       end = dateOnly(end);

  /// Computes the canonical [ChartsDateRange] containing [anchorDate] for
  /// [kind]:
  /// - [ChartsRangeKind.day]: `[anchorDate, anchorDate]`
  /// - [ChartsRangeKind.week]: the 7-day week containing [anchorDate] that
  ///   starts on [weekStart] (Monday by default)
  /// - [ChartsRangeKind.month]: 1st..last day of [anchorDate]'s month
  factory ChartsDateRange.forAnchor(
    ChartsRangeKind kind,
    DateTime anchorDate, {
    WeekStart weekStart = WeekStart.monday,
  }) {
    final anchor = dateOnly(anchorDate);
    switch (kind) {
      case ChartsRangeKind.day:
        return ChartsDateRange(kind: kind, start: anchor, end: anchor);
      case ChartsRangeKind.week:
        final first = weekStart.startOfWeek(anchor);
        return ChartsDateRange(
          kind: kind,
          start: first,
          end: addDays(first, 6),
        );
      case ChartsRangeKind.month:
        final first = DateTime.utc(anchor.year, anchor.month);
        final last = DateTime.utc(anchor.year, anchor.month + 1, 0);
        return ChartsDateRange(kind: kind, start: first, end: last);
    }
  }

  final ChartsRangeKind kind;
  final DateTime start;
  final DateTime end;

  /// Number of inclusive calendar days in this range.
  int get dayCount => daysBetween(start, end) + 1;

  /// Exclusive upper-bound query date (`end + 1 day`) needed so the final day's
  /// `countsTomorrow` midnight-crossing tasks are included.
  DateTime get fetchEndDate => addDays(end, 1);

  /// Days of history loaded before a Week range so plan realism and the
  /// weekly review (previous week) can be calculated.
  static const int weekHistoryDays = 84;

  /// Inclusive first query date. Week ranges also load [weekHistoryDays] of
  /// history.
  DateTime get fetchStartDate =>
      kind == ChartsRangeKind.week ? addDays(start, -weekHistoryDays) : start;

  /// Previous range of the same [kind].
  ChartsDateRange previous() {
    switch (kind) {
      case ChartsRangeKind.day:
        return ChartsDateRange.forAnchor(kind, addDays(start, -1));
      case ChartsRangeKind.week:
        return ChartsDateRange(
          kind: kind,
          start: addDays(start, -7),
          end: addDays(end, -7),
        );
      case ChartsRangeKind.month:
        return ChartsDateRange.forAnchor(
          kind,
          DateTime.utc(start.year, start.month - 1),
        );
    }
  }

  /// Next range of the same [kind].
  ChartsDateRange next() {
    switch (kind) {
      case ChartsRangeKind.day:
        return ChartsDateRange.forAnchor(kind, addDays(start, 1));
      case ChartsRangeKind.week:
        return ChartsDateRange(
          kind: kind,
          start: addDays(start, 7),
          end: addDays(end, 7),
        );
      case ChartsRangeKind.month:
        return ChartsDateRange.forAnchor(
          kind,
          DateTime.utc(start.year, start.month + 1),
        );
    }
  }

  /// Whether [date] falls inside `[start, end]` inclusive.
  bool contains(DateTime date) {
    final d = dateOnly(date);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// Formats the header range copy matching Figma (`"Today · Tue, 9 Dec"`,
  /// `"8 – 14 Dec"`, `"December 2026"`).
  String formatHeaderLabel({required DateTime today}) {
    final todayDate = dateOnly(today);
    switch (kind) {
      case ChartsRangeKind.day:
        final dateStr =
            '${weekdayShortName(start.weekday)}, ${start.day} '
            '${monthShortName(start.month)}'
            '${start.year == todayDate.year ? '' : ' ${start.year}'}';
        if (isSameCalendarDate(start, todayDate)) {
          return 'Today · $dateStr';
        }
        return dateStr;
      case ChartsRangeKind.week:
        if (start.year == end.year && start.month == end.month) {
          final yearSuffix = start.year == todayDate.year
              ? ''
              : ' ${start.year}';
          return '${start.day} \u2013 ${end.day} '
              '${monthShortName(end.month)}$yearSuffix';
        }
        if (start.year == end.year) {
          final yearSuffix = start.year == todayDate.year
              ? ''
              : ' ${start.year}';
          return '${start.day} ${monthShortName(start.month)} \u2013 '
              '${end.day} ${monthShortName(end.month)}$yearSuffix';
        }
        return '${start.day} ${monthShortName(start.month)} ${start.year} '
            '\u2013 ${end.day} ${monthShortName(end.month)} ${end.year}';
      case ChartsRangeKind.month:
        return '${monthFullName(start.month)} ${start.year}';
    }
  }

  /// Compact range subtitle used inside cards (e.g. `"8 – 14 Dec"`,
  /// `"1 – 31 Dec"`).
  String formatCompactSubtitle() {
    switch (kind) {
      case ChartsRangeKind.day:
        return '${start.day} ${monthShortName(start.month)}';
      case ChartsRangeKind.week:
      case ChartsRangeKind.month:
        if (start.month == end.month) {
          return '${start.day} \u2013 ${end.day} ${monthShortName(end.month)}';
        }
        return '${start.day} ${monthShortName(start.month)} \u2013 '
            '${end.day} ${monthShortName(end.month)}';
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChartsDateRange &&
          kind == other.kind &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => Object.hash(kind, start, end);

  @override
  String toString() =>
      'ChartsDateRange($kind, ${formatIsoDate(start)}..${formatIsoDate(end)})';
}

/// Aggregated planned duration for one label (or `"No label"`).
@immutable
class LabelBreakdownEntry {
  const LabelBreakdownEntry({
    required this.labelId,
    required this.name,
    required this.colourKey,
    required this.minutes,
    required this.taskCount,
    required this.share,
    required this.isNoLabel,
  });

  final String? labelId;
  final String name;
  final String? colourKey;
  final int minutes;
  final int taskCount;

  /// Share of total planned minutes in `[0.0, 1.0]`.
  final double share;
  final bool isNoLabel;

  /// Rounded percentage (`0..100`) matching Figma breakdown rows.
  int get percent => (share * 100).round();

  /// Stable key suitable for selection tracking.
  String get selectionKey => labelId ?? '__no_label__';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabelBreakdownEntry &&
          labelId == other.labelId &&
          name == other.name &&
          colourKey == other.colourKey &&
          minutes == other.minutes &&
          taskCount == other.taskCount &&
          share == other.share &&
          isNoLabel == other.isNoLabel;

  @override
  int get hashCode => Object.hash(
    labelId,
    name,
    colourKey,
    minutes,
    taskCount,
    share,
    isNoLabel,
  );
}

/// One hour (`0..23`) of timed occupancy/availability for the Day view.
@immutable
class HourlyAvailabilityBin {
  const HourlyAvailabilityBin({
    required this.hour,
    required this.busyMin,
    required this.freeMin,
  });

  final int hour;
  final int busyMin;
  final int freeMin;

  double get busyFraction => (busyMin / minutesPerHour).clamp(0.0, 1.0);

  bool get isFullyFree => busyMin == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HourlyAvailabilityBin &&
          hour == other.hour &&
          busyMin == other.busyMin &&
          freeMin == other.freeMin;

  @override
  int get hashCode => Object.hash(hour, busyMin, freeMin);
}

/// Complete computed data for the Day charts view.
@immutable
class DayChartData {
  DayChartData({
    required this.range,
    required this.budget,
    required this.completion,
    required this.isToday,
    required this.isPast,
    required this.isFuture,
    required List<LabelBreakdownEntry> labelBreakdown,
    required List<HourlyAvailabilityBin> hourlyBins,
    required List<FreeSlot> freeSlots,
    required this.freeBlocksSummary,
    required this.clearedDumpCount,
    this.checkinStats = CheckinCompletionStats.empty,
    this.radial,
  }) : labelBreakdown = List<LabelBreakdownEntry>.unmodifiable(labelBreakdown),
       hourlyBins = List<HourlyAvailabilityBin>.unmodifiable(hourlyBins),
       freeSlots = List<FreeSlot>.unmodifiable(freeSlots);

  final ChartsDateRange range;
  final DayBudget budget;
  final CompletionSummary completion;
  final CheckinCompletionStats checkinStats;
  final bool isToday;
  final bool isPast;
  final bool isFuture;
  final List<LabelBreakdownEntry> labelBreakdown;
  final List<HourlyAvailabilityBin> hourlyBins;
  final List<FreeSlot> freeSlots;
  final String freeBlocksSummary;
  final int clearedDumpCount;

  /// R6 `"Your 24 hours"` radial.
  final DayRadialData? radial;

  bool get isEmpty => budget.isEmpty;

  /// Rounded percentage of tasks completed (`0..100`).
  int get completionPercent => completion.plannedCount == 0
      ? 0
      : (completion.completedCount * 100 / completion.plannedCount).round();
}

/// Per-day summary row shared across Week and Month views.
@immutable
class ChartDaySummary {
  ChartDaySummary({
    required DateTime date,
    required this.budget,
    required this.completion,
    required this.isToday,
    required this.isFuture,
  }) : date = dateOnly(date);

  final DateTime date;
  final DayBudget budget;
  final CompletionSummary completion;
  final bool isToday;
  final bool isFuture;

  int get weekday => date.weekday;

  /// Busyness ratio relative to the day's 24h budget, clamped to `[0.0, 1.0]`.
  double get plannedFraction => budget.budgetMin == 0
      ? 0.0
      : (budget.plannedMin / budget.budgetMin).clamp(0.0, 1.0);
}

/// 3-hour time-of-day bucket row used in the Patterns `hour × weekday` grid.
@immutable
class PatternTimeWindow {
  const PatternTimeWindow({
    required this.index,
    required this.shortLabel,
    required this.rangeLabel,
    required this.startMinute,
    required this.endMinute,
  });

  final int index;
  final String shortLabel;
  final String rangeLabel;
  final int startMinute;
  final int endMinute;

  int get durationMin => endMinute - startMinute;

  static const List<PatternTimeWindow> standard = <PatternTimeWindow>[
    PatternTimeWindow(
      index: 0,
      shortLabel: '6a',
      rangeLabel: '6 AM \u2013 9 AM',
      startMinute: 360,
      endMinute: 540,
    ),
    PatternTimeWindow(
      index: 1,
      shortLabel: '9a',
      rangeLabel: '9 AM \u2013 12 PM',
      startMinute: 540,
      endMinute: 720,
    ),
    PatternTimeWindow(
      index: 2,
      shortLabel: '12p',
      rangeLabel: '12 PM \u2013 3 PM',
      startMinute: 720,
      endMinute: 900,
    ),
    PatternTimeWindow(
      index: 3,
      shortLabel: '3p',
      rangeLabel: '3 PM \u2013 6 PM',
      startMinute: 900,
      endMinute: 1080,
    ),
    PatternTimeWindow(
      index: 4,
      shortLabel: '6p',
      rangeLabel: '6 PM \u2013 9 PM',
      startMinute: 1080,
      endMinute: 1260,
    ),
    PatternTimeWindow(
      index: 5,
      shortLabel: '9p',
      rangeLabel: '9 PM \u2013 12 AM',
      startMinute: 1260,
      endMinute: 1440,
    ),
  ];
}

/// Single cell in the 6×7 Patterns heatmap (`windowIndex` 0..5, `weekday`
/// 1..7 Mon..Sun).
@immutable
class PatternCell {
  const PatternCell({
    required this.windowIndex,
    required this.weekday,
    required this.averageBusyFraction,
    required this.sampleDays,
  });

  final int windowIndex;
  final int weekday;
  final double averageBusyFraction;
  final int sampleDays;

  int get busyPercent => (averageBusyFraction * 100).round();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PatternCell &&
          windowIndex == other.windowIndex &&
          weekday == other.weekday &&
          averageBusyFraction == other.averageBusyFraction &&
          sampleDays == other.sampleDays;

  @override
  int get hashCode =>
      Object.hash(windowIndex, weekday, averageBusyFraction, sampleDays);
}

/// Icon/category tag for deterministic Patterns insights.
enum PatternInsightKind { flexibleRhythm, freeWindow, dumpCleared }

/// One calm, data-computed insight row in the Patterns view.
@immutable
class PatternInsight {
  const PatternInsight({
    required this.kind,
    required this.title,
    required this.subtitle,
  });

  final PatternInsightKind kind;
  final String title;
  final String subtitle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PatternInsight &&
          kind == other.kind &&
          title == other.title &&
          subtitle == other.subtitle;

  @override
  int get hashCode => Object.hash(kind, title, subtitle);
}

/// Computed hour × weekday matrix and insights for Week or Month Patterns.
@immutable
class PatternsData {
  PatternsData({
    required List<List<PatternCell>> rows,
    required List<PatternInsight> insights,
  }) : rows = List<List<PatternCell>>.unmodifiable(
         rows.map(List<PatternCell>.unmodifiable),
       ),
       insights = List<PatternInsight>.unmodifiable(insights);

  /// 6 rows (`PatternTimeWindow.standard`) × 7 columns, starting on the
  /// user's week start (each cell carries its weekday).
  final List<List<PatternCell>> rows;
  final List<PatternInsight> insights;
}

/// Complete computed data for the Week charts view.
@immutable
class WeekChartData {
  WeekChartData({
    required this.range,
    required List<ChartDaySummary> days,
    required this.plannedMin,
    required this.fixedMin,
    required this.flexibleMin,
    required this.availableMin,
    required this.totalTaskCount,
    required this.totalCompletion,
    required List<LabelBreakdownEntry> labelBreakdown,
    required this.availableTrendInsight,
    required this.patterns,
    required this.clearedDumpCount,
    required this.prevClearedDumpCount,
    this.checkinStats = CheckinCompletionStats.empty,
    this.intensity,
    this.realism,
    this.weeklyReview,
  }) : days = List<ChartDaySummary>.unmodifiable(days),
       labelBreakdown = List<LabelBreakdownEntry>.unmodifiable(labelBreakdown);

  final ChartsDateRange range;
  final List<ChartDaySummary> days;

  /// R6 Week intensity heatmap.
  final WeekIntensityData? intensity;

  /// R6 `"How realistic were your plans?"`.
  final PlanRealismData? realism;

  /// R6 Monday review of the previous week.
  final WeeklyReviewData? weeklyReview;
  final int plannedMin;
  final int fixedMin;
  final int flexibleMin;
  final int availableMin;
  final int totalTaskCount;
  final CompletionSummary totalCompletion;
  final CheckinCompletionStats checkinStats;
  final List<LabelBreakdownEntry> labelBreakdown;
  final String availableTrendInsight;
  final PatternsData patterns;
  final int clearedDumpCount;
  final int prevClearedDumpCount;

  bool get isEmpty => totalTaskCount == 0;
}

/// One week bucket row in Month's `"Fixed vs Flexible by week"` card.
@immutable
class MonthWeekBucket {
  MonthWeekBucket({
    required this.weekNumber,
    required DateTime startDate,
    required DateTime endDate,
    required this.fixedMin,
    required this.flexibleMin,
    required this.availableMin,
    required this.budgetMin,
  }) : startDate = dateOnly(startDate),
       endDate = dateOnly(endDate);

  final int weekNumber;
  final DateTime startDate;
  final DateTime endDate;
  final int fixedMin;
  final int flexibleMin;
  final int availableMin;
  final int budgetMin;

  int get plannedMin => fixedMin + flexibleMin;

  String get label => 'Week $weekNumber';
}

/// Complete computed data for the Month charts view.
@immutable
class MonthChartData {
  MonthChartData({
    required this.range,
    required this.leadingEmptyCells,
    required List<ChartDaySummary> days,
    required this.totalPlannedMin,
    required this.totalFixedMin,
    required this.totalFlexibleMin,
    required this.totalAvailableMin,
    required this.totalTaskCount,
    required this.avgPlannedMin,
    required this.avgFreeMin,
    required this.fixedPercent,
    required this.flexiblePercent,
    required this.busiestDay,
    required this.clearedDumpCount,
    required this.prevClearedDumpCount,
    required List<MonthWeekBucket> weeklyBuckets,
    required List<LabelBreakdownEntry> labelBreakdown,
    required this.patterns,
    this.checkinStats = CheckinCompletionStats.empty,
    this.firstWeekday = DateTime.monday,
  }) : days = List<ChartDaySummary>.unmodifiable(days),
       weeklyBuckets = List<MonthWeekBucket>.unmodifiable(weeklyBuckets),
       labelBreakdown = List<LabelBreakdownEntry>.unmodifiable(labelBreakdown);

  final ChartsDateRange range;
  final CheckinCompletionStats checkinStats;

  /// Number of leading empty cells before day 1 in a grid whose first column
  /// is [firstWeekday] (`0..6`).
  final int leadingEmptyCells;

  /// `DateTime.weekday` of the grid's first column (the user's week start).
  final int firstWeekday;
  final List<ChartDaySummary> days;
  final int totalPlannedMin;
  final int totalFixedMin;
  final int totalFlexibleMin;
  final int totalAvailableMin;
  final int totalTaskCount;
  final int avgPlannedMin;
  final int avgFreeMin;
  final int fixedPercent;
  final int flexiblePercent;
  final ChartDaySummary? busiestDay;
  final int clearedDumpCount;
  final int prevClearedDumpCount;
  final List<MonthWeekBucket> weeklyBuckets;
  final List<LabelBreakdownEntry> labelBreakdown;
  final PatternsData patterns;

  bool get isEmpty => totalTaskCount == 0;
}

/// Unified snapshot exposed to the Charts UI for the active range.
@immutable
class ChartsViewSnapshot {
  const ChartsViewSnapshot.day(DayChartData this.day)
    : kind = ChartsRangeKind.day,
      week = null,
      month = null;

  const ChartsViewSnapshot.week(WeekChartData this.week)
    : kind = ChartsRangeKind.week,
      day = null,
      month = null;

  const ChartsViewSnapshot.month(MonthChartData this.month)
    : kind = ChartsRangeKind.month,
      day = null,
      week = null;

  final ChartsRangeKind kind;
  final DayChartData? day;
  final WeekChartData? week;
  final MonthChartData? month;

  ChartsDateRange get range => switch (kind) {
    ChartsRangeKind.day => day!.range,
    ChartsRangeKind.week => week!.range,
    ChartsRangeKind.month => month!.range,
  };

  bool get isEmpty => switch (kind) {
    ChartsRangeKind.day => day!.isEmpty,
    ChartsRangeKind.week => week!.isEmpty,
    ChartsRangeKind.month => month!.isEmpty,
  };

  int get totalPlannedMin => switch (kind) {
    ChartsRangeKind.day => day!.budget.plannedMin,
    ChartsRangeKind.week => week!.plannedMin,
    ChartsRangeKind.month => month!.totalPlannedMin,
  };

  List<LabelBreakdownEntry> get labelBreakdown => switch (kind) {
    ChartsRangeKind.day => day!.labelBreakdown,
    ChartsRangeKind.week => week!.labelBreakdown,
    ChartsRangeKind.month => month!.labelBreakdown,
  };

  PatternsData? get patterns => switch (kind) {
    ChartsRangeKind.day => null,
    ChartsRangeKind.week => week!.patterns,
    ChartsRangeKind.month => month!.patterns,
  };
}

/// Short weekday name (`Mon`..`Sun`) for ISO weekday `1..7`.
String weekdayShortName(int weekday) {
  const names = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return names[(weekday - 1).clamp(0, 6)];
}

/// Single-letter weekday header (`M T W T F S S`) for ISO weekday `1..7`.
String weekdayInitial(int weekday) {
  const letters = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return letters[(weekday - 1).clamp(0, 6)];
}

/// Full weekday name (`Monday`..`Sunday`) for ISO weekday `1..7`.
String weekdayFullName(int weekday) {
  const names = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[(weekday - 1).clamp(0, 6)];
}

/// Short month name (`Jan`..`Dec`) for month `1..12`.
String monthShortName(int month) {
  const names = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[(month - 1).clamp(0, 11)];
}

/// Full month name (`January`..`December`) for month `1..12`.
String monthFullName(int month) {
  const names = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return names[(month - 1).clamp(0, 11)];
}
