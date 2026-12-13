import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

const List<String> _calendarMonthNames = <String>[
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

/// Parses an ISO date path parameter (`YYYY-MM-DD`) into a UTC date-only
/// [DateTime], or returns `null` when missing or invalid (e.g. `2026-02-30`).
DateTime? parseIsoDateOrNull(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final candidate = DateTime.utc(year, month, day);
  if (candidate.year != year ||
      candidate.month != month ||
      candidate.day != day) {
    return null;
  }
  return candidate;
}

/// Number of calendar days in ([year], [month]).
int daysInMonth(int year, int month) {
  return DateTime.utc(year, month + 1, 0).day;
}

/// All calendar dates in the month of [date], in ascending order.
List<DateTime> calendarDatesInMonth(DateTime date) {
  final normalized = dateOnly(date);
  final total = daysInMonth(normalized.year, normalized.month);
  return List<DateTime>.generate(
    total,
    (index) => DateTime.utc(normalized.year, normalized.month, index + 1),
    growable: false,
  );
}

/// Shifts [date] by [monthDelta] months, clamping the day of month when the
/// target month has fewer days (e.g. Jan 31 + 1 month -> Feb 28).
DateTime shiftMonthClampingDay(DateTime date, int monthDelta) {
  final normalized = dateOnly(date);
  final zeroBasedMonth = (normalized.month - 1) + monthDelta;
  final targetYear = normalized.year + (zeroBasedMonth ~/ 12);
  final modMonth = zeroBasedMonth % 12;
  // Dart's `%` is Euclidean (always 0..11), adjust year if zeroBasedMonth < 0
  // and remainder is non-zero.
  final adjustedYear = zeroBasedMonth < 0 && modMonth != 0
      ? targetYear - 1
      : targetYear;
  final targetMonth = modMonth + 1;
  final maxDay = daysInMonth(adjustedYear, targetMonth);
  final clampedDay = math.min(normalized.day, maxDay);
  return DateTime.utc(adjustedYear, targetMonth, clampedDay);
}

/// Formats e.g. `"March, 2024"` matching Figma Month Swap.
String formatCalendarMonthYear(DateTime date) {
  final d = dateOnly(date);
  return '${_calendarMonthNames[d.month - 1]}, ${d.year}';
}

/// Positioned timed block inside the 24-hour Calendar hour grid.
@immutable
class CalendarGridBlock {
  const CalendarGridBlock({
    required this.task,
    required this.startMinute,
    required this.endMinute,
    required this.isCountsTomorrow,
    required this.columnIndex,
    required this.columnCount,
    this.columnSpan = 1,
  }) : assert(
         startMinute >= 0 && startMinute < minutesPerDay,
         'startMinute must be in 0..1439',
       ),
       assert(
         endMinute > startMinute && endMinute <= minutesPerDay,
         'endMinute must be in (startMinute..1440]',
       ),
       assert(
         columnIndex >= 0 && columnIndex < columnCount,
         'columnIndex must be in 0..columnCount-1',
       ),
       assert(
         columnSpan >= 1 && columnIndex + columnSpan <= columnCount,
         'columnSpan must fit within columnCount',
       );

  final DayTask task;

  /// Visual start minute within `0..1439` on the displayed day.
  final int startMinute;

  /// Visual end minute within `1..1440` on the displayed day.
  final int endMinute;

  /// `true` when this block is the evening-before spillover of tomorrow's
  /// midnight-crossing task (drawn faded/dashed; does not count in this day).
  final bool isCountsTomorrow;

  /// Zero-based horizontal column index for side-by-side overlapping blocks.
  final int columnIndex;

  /// Total columns in this overlapping cluster (`>= 1`).
  final int columnCount;

  /// How many adjacent columns this block spans without colliding.
  final int columnSpan;

  int get spanMinutes => endMinute - startMinute;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarGridBlock &&
          task == other.task &&
          startMinute == other.startMinute &&
          endMinute == other.endMinute &&
          isCountsTomorrow == other.isCountsTomorrow &&
          columnIndex == other.columnIndex &&
          columnCount == other.columnCount &&
          columnSpan == other.columnSpan;

  @override
  int get hashCode => Object.hash(
    task,
    startMinute,
    endMinute,
    isCountsTomorrow,
    columnIndex,
    columnCount,
    columnSpan,
  );
}

class _RawBlock {
  const _RawBlock({
    required this.task,
    required this.startMinute,
    required this.endMinute,
    required this.isCountsTomorrow,
  });

  final DayTask task;
  final int startMinute;
  final int endMinute;
  final bool isCountsTomorrow;

  int get span => endMinute - startMinute;
}

/// Computes side-by-side column layouts for timed blocks on a day, including
/// faded evening-before `countsTomorrow` blocks.
///
/// Adjacent blocks (`a.endMinute == b.startMinute`) do not overlap and stay
/// full width. Truly overlapping blocks (e.g. overlapping Flexible tasks or a
/// Flexible task overlapping a Fixed task) are grouped into connected overlap
/// clusters and packed greedily into side-by-side columns, expanding across
/// free neighbour columns where possible.
List<CalendarGridBlock> computeCalendarGridBlocks({
  required List<DayTask> timedTasks,
  required List<DayTask> countsTomorrow,
}) {
  final raw = <_RawBlock>[];

  for (final task in timedTasks) {
    if (!task.isTimed) continue;
    final start = task.startMinute!.clamp(0, minutesPerDay);
    final end = task.endMinute!.clamp(0, minutesPerDay);
    if (end > start) {
      raw.add(
        _RawBlock(
          task: task,
          startMinute: start,
          endMinute: end,
          isCountsTomorrow: false,
        ),
      );
    }
  }

  for (final task in countsTomorrow) {
    if (!task.isTimed || task.startMinute! >= 0) continue;
    final start = (minutesPerDay + task.startMinute!).clamp(0, minutesPerDay);
    if (minutesPerDay > start) {
      raw.add(
        _RawBlock(
          task: task,
          startMinute: start,
          endMinute: minutesPerDay,
          isCountsTomorrow: true,
        ),
      );
    }
  }

  if (raw.isEmpty) return const <CalendarGridBlock>[];

  raw.sort((a, b) {
    final startCmp = a.startMinute.compareTo(b.startMinute);
    if (startCmp != 0) return startCmp;
    final spanCmp = b.span.compareTo(a.span);
    if (spanCmp != 0) return spanCmp;
    if (a.isCountsTomorrow != b.isCountsTomorrow) {
      return a.isCountsTomorrow ? 1 : -1;
    }
    return DayTask.compare(a.task, b.task);
  });

  // Partition into connected overlapping clusters.
  final clusters = <List<_RawBlock>>[];
  var currentCluster = <_RawBlock>[raw.first];
  var clusterMaxEnd = raw.first.endMinute;

  for (var i = 1; i < raw.length; i++) {
    final block = raw[i];
    if (block.startMinute < clusterMaxEnd) {
      currentCluster.add(block);
      if (block.endMinute > clusterMaxEnd) {
        clusterMaxEnd = block.endMinute;
      }
    } else {
      clusters.add(currentCluster);
      currentCluster = <_RawBlock>[block];
      clusterMaxEnd = block.endMinute;
    }
  }
  clusters.add(currentCluster);

  final positioned = <CalendarGridBlock>[];

  for (final cluster in clusters) {
    // Greedy interval coloring within each cluster.
    final columns = <List<_RawBlock>>[];
    final assignedCol = <int>[];

    for (final block in cluster) {
      var targetCol = -1;
      for (var c = 0; c < columns.length; c++) {
        if (columns[c].last.endMinute <= block.startMinute) {
          targetCol = c;
          break;
        }
      }
      if (targetCol == -1) {
        targetCol = columns.length;
        columns.add(<_RawBlock>[block]);
      } else {
        columns[targetCol].add(block);
      }
      assignedCol.add(targetCol);
    }

    final totalCols = columns.length;
    for (var i = 0; i < cluster.length; i++) {
      final block = cluster[i];
      final col = assignedCol[i];
      var span = 1;
      for (var nextCol = col + 1; nextCol < totalCols; nextCol++) {
        final collides = columns[nextCol].any(
          (other) =>
              other.startMinute < block.endMinute &&
              block.startMinute < other.endMinute,
        );
        if (collides) break;
        span += 1;
      }
      positioned.add(
        CalendarGridBlock(
          task: block.task,
          startMinute: block.startMinute,
          endMinute: block.endMinute,
          isCountsTomorrow: block.isCountsTomorrow,
          columnIndex: col,
          columnCount: totalCols,
          columnSpan: span,
        ),
      );
    }
  }

  return List<CalendarGridBlock>.unmodifiable(positioned);
}

/// Complete, pure-Dart Calendar day view model.
///
/// Wraps [HomeDaySnapshot] so Home, Calendar, and Task Detail share the exact
/// same [DayBudget], timed/untimed task lists, `countsTomorrow` list, and 24h
/// mini timeline segments.
@immutable
class CalendarDaySnapshot {
  const CalendarDaySnapshot._({
    required this.daySnapshot,
    required this.gridBlocks,
  });

  factory CalendarDaySnapshot.build({
    required DateTime date,
    required Iterable<DayTask> tasks,
    DayPolicy policy = const DayPolicy(),
  }) {
    final daySnapshot = HomeDaySnapshot.build(
      date: date,
      tasks: tasks,
      policy: policy,
    );
    final gridBlocks = computeCalendarGridBlocks(
      timedTasks: daySnapshot.timedTasks,
      countsTomorrow: daySnapshot.countsTomorrow,
    );
    return CalendarDaySnapshot._(
      daySnapshot: daySnapshot,
      gridBlocks: gridBlocks,
    );
  }

  final HomeDaySnapshot daySnapshot;
  final List<CalendarGridBlock> gridBlocks;

  DateTime get date => daySnapshot.date;
  DayBudget get budget => daySnapshot.budget;
  List<DayTask> get timedTasks => daySnapshot.timedTasks;
  List<DayTask> get untimedTasks => daySnapshot.untimedTasks;
  List<DayTask> get countsTomorrow => daySnapshot.countsTomorrow;
  List<HomeTimelineSegment> get timelineSegments =>
      daySnapshot.timelineSegments;

  bool get isEmpty => daySnapshot.isEmpty;
  bool get hasUntimedTasks => daySnapshot.hasUntimedTasks;
  bool get hasCountsTomorrow => daySnapshot.hasCountsTomorrow;

  /// Recommended initial scroll target minute when opening [date]:
  /// - If [isToday] and [nowMinuteOfDay] is provided, 2 hours before `now`
  ///   (clamped to `0..1440`) so the red now line sits comfortably in view.
  /// - Otherwise, 1 hour before the first timed block (or 7 AM on empty days).
  int initialScrollMinute({required bool isToday, int? nowMinuteOfDay}) {
    if (isToday && nowMinuteOfDay != null) {
      return (nowMinuteOfDay - 120).clamp(0, minutesPerDay - 180);
    }
    if (gridBlocks.isNotEmpty) {
      final firstNonZero = gridBlocks.firstWhere(
        (b) => b.startMinute >= 6 * minutesPerHour && !b.isCountsTomorrow,
        orElse: () => gridBlocks.first,
      );
      return (firstNonZero.startMinute - 60).clamp(0, minutesPerDay - 180);
    }
    return 7 * minutesPerHour;
  }
}
