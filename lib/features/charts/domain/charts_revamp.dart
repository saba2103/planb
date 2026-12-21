import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/duration_hint.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// R6 Charts revamp (D08) calculations: day radial, week intensity, plan
/// realism and the weekly review. All values are calculated on demand and
/// never stored.

/// Formats minutes as decimal hours for the radial centre (`"11.5h"`, `"8h"`).
String formatDecimalHours(int minutes) {
  final tenths = (math.max(0, minutes) / 6).round();
  if (tenths % 10 == 0) return '${tenths ~/ 10}h';
  return '${tenths ~/ 10}.${tenths % 10}h';
}

/// Merged `[start, end)` minute intervals (within `0..1440`) covered by timed
/// tasks on a day, including the evening part of [tomorrowTasks] that start the
/// evening before (negative `startMinute`). Optionally filtered by [kind].
List<(int, int)> mergedTimedIntervals({
  required Iterable<DayTask> dayTasks,
  Iterable<DayTask> tomorrowTasks = const <DayTask>[],
  TaskKind? kind,
}) {
  final raw = <(int, int)>[];
  void add(int start, int end) {
    final s = start.clamp(0, minutesPerDay);
    final e = end.clamp(0, minutesPerDay);
    if (e > s) raw.add((s, e));
  }

  for (final t in dayTasks) {
    if (!t.isTimed || (kind != null && t.kind != kind)) continue;
    add(t.startMinute!, t.endMinute!);
  }
  for (final t in tomorrowTasks) {
    if (!t.isTimed || t.startMinute! >= 0) continue;
    if (kind != null && t.kind != kind) continue;
    add(minutesPerDay + t.startMinute!, minutesPerDay);
  }
  if (raw.isEmpty) return const <(int, int)>[];
  raw.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  var cur = raw.first;
  for (var i = 1; i < raw.length; i++) {
    final next = raw[i];
    if (next.$1 <= cur.$2) {
      cur = (cur.$1, math.max(cur.$2, next.$2));
    } else {
      merged.add(cur);
      cur = next;
    }
  }
  merged.add(cur);
  return merged;
}

int _intersect(List<(int, int)> intervals, int from, int to) {
  var total = 0;
  for (final i in intervals) {
    final s = math.max(i.$1, from);
    final e = math.min(i.$2, to);
    if (e > s) total += e - s;
  }
  return total;
}

// ---------------------------------------------------------------------------
// Day radial
// ---------------------------------------------------------------------------

/// One arc on the 24h radial (`0..1440` minutes, midnight at the top).
@immutable
class RadialSlice {
  const RadialSlice({
    required this.task,
    required this.startMinute,
    required this.endMinute,
    this.countsTomorrow = false,
  });

  final DayTask task;
  final int startMinute;
  final int endMinute;

  /// `true` for the evening part of a task that crosses midnight and counts on
  /// the next day.
  final bool countsTomorrow;

  /// The task's full clock range (e.g. `"11 PM – 7 AM"`).
  String get timeRangeLabel =>
      formatTimeRange(task.startMinute!, task.endMinute!);
}

/// Computed data for the Day `"Your 24 hours"` radial.
@immutable
class DayRadialData {
  DayRadialData({
    required List<RadialSlice> slices,
    required this.untimedCount,
    required this.untimedMin,
    required this.plannedMin,
    this.nowMinute,
  }) : slices = List<RadialSlice>.unmodifiable(slices);

  final List<RadialSlice> slices;
  final int untimedCount;
  final int untimedMin;
  final int plannedMin;

  /// Minutes passed today, or `null` when the day isn't today.
  final int? nowMinute;

  bool get isToday => nowMinute != null;

  /// Rest of today (`1440 - nowMinute`) for today; planned time otherwise.
  int get centreMin => isToday ? minutesPerDay - nowMinute! : plannedMin;

  /// Free (not covered by any timed task) minutes on the clock.
  int get freeMin {
    final merged = mergedTimedIntervals(
      dayTasks: slices
          .where((s) => !s.countsTomorrow)
          .map((s) => s.task)
          .toList(),
      tomorrowTasks: slices
          .where((s) => s.countsTomorrow)
          .map((s) => s.task)
          .toList(),
    );
    return minutesPerDay - _intersect(merged, 0, minutesPerDay);
  }

  /// Top-most slice under [minute] (later slices draw on top), or `null`.
  RadialSlice? sliceAt(int minute) {
    for (var i = slices.length - 1; i >= 0; i--) {
      final s = slices[i];
      if (minute >= s.startMinute && minute < s.endMinute) return s;
    }
    return null;
  }
}

/// Builds the radial for a day from its tasks and the next day's tasks (for
/// midnight-crossing evenings). [now] is zoned wall-clock time.
DayRadialData computeDayRadial({
  required List<DayTask> dayTasks,
  required List<DayTask> tomorrowTasks,
  required bool isToday,
  required DateTime now,
}) {
  final slices = <RadialSlice>[];
  var untimedCount = 0;
  var untimedMin = 0;
  var plannedMin = 0;
  for (final t in dayTasks) {
    plannedMin += t.durationMin;
    if (!t.isTimed) {
      untimedCount += 1;
      untimedMin += t.durationMin;
      continue;
    }
    final s = t.startMinute!.clamp(0, minutesPerDay);
    final e = t.endMinute!.clamp(0, minutesPerDay);
    if (e > s) {
      slices.add(RadialSlice(task: t, startMinute: s, endMinute: e));
    }
  }
  for (final t in tomorrowTasks) {
    if (!t.isTimed || t.startMinute! >= 0) continue;
    slices.add(
      RadialSlice(
        task: t,
        startMinute: minutesPerDay + t.startMinute!,
        endMinute: minutesPerDay,
        countsTomorrow: true,
      ),
    );
  }
  slices.sort((a, b) {
    final c = a.startMinute.compareTo(b.startMinute);
    return c != 0 ? c : b.endMinute.compareTo(a.endMinute);
  });
  return DayRadialData(
    slices: slices,
    untimedCount: untimedCount,
    untimedMin: untimedMin,
    plannedMin: plannedMin,
    nowMinute: isToday ? now.hour * minutesPerHour + now.minute : null,
  );
}

// ---------------------------------------------------------------------------
// Week intensity
// ---------------------------------------------------------------------------

/// Heatmap layer shown one at a time.
enum IntensityLayer { fixed, flexible, free }

/// 8 three-hour rows (midnight at the top) × 7 day columns.
@immutable
class WeekIntensityData {
  WeekIntensityData({
    required List<DateTime> dates,
    required this.fractions,
    required this.dayTotals,
  }) : dates = List<DateTime>.unmodifiable(dates);

  static const int rowCount = 8;
  static const int blockMin = 180;

  final List<DateTime> dates;
  /// `layer -> [row][col]` shares in `0..1`.
  final Map<IntensityLayer, List<List<double>>> fractions;

  /// `layer -> [col]` timed minutes per day.
  final Map<IntensityLayer, List<int>> dayTotals;

  /// Share (`0..1`) of block [row] on day [col] covered by [layer].
  double value(IntensityLayer layer, int row, int col) =>
      fractions[layer]![row][col];

  /// Timed minutes of [layer] on day [col].
  int dayTotal(IntensityLayer layer, int col) => dayTotals[layer]![col];

  /// Row label (`"12 AM"`, `"3 AM"`, ...).
  static String rowLabel(int row) => formatMinuteOfDay(row * blockMin);

  /// One calm sentence about [layer] for this week.
  String insightFor(IntensityLayer layer) {
    final totals = dayTotals[layer]!;
    if (totals.every((m) => m == 0)) {
      return switch (layer) {
        IntensityLayer.fixed => 'No timed Fixed tasks this week.',
        IntensityLayer.flexible => 'No timed Flexible tasks this week.',
        IntensityLayer.free => 'No free time on the clock this week.',
      };
    }
    var minCol = 0;
    var maxCol = 0;
    for (var c = 1; c < totals.length; c++) {
      if (totals[c] < totals[minCol]) minCol = c;
      if (totals[c] > totals[maxCol]) maxCol = c;
    }
    String day(int col) => weekdayFullName(dates[col].weekday);
    return switch (layer) {
      IntensityLayer.fixed => '${day(maxCol)} has the most Fixed time.',
      IntensityLayer.flexible =>
        totals[minCol] < 60
            ? '${day(minCol)} has almost no Flexible time.'
            : '${day(minCol)} has the least Flexible time.',
      IntensityLayer.free => '${day(maxCol)} has the most free time.',
    };
  }
}

/// Computes [WeekIntensityData] for the 7 [dates] from tasks bucketed by date.
WeekIntensityData computeWeekIntensity({
  required List<DateTime> dates,
  required Map<DateTime, List<DayTask>> tasksByDate,
}) {
  const rows = WeekIntensityData.rowCount;
  const block = WeekIntensityData.blockMin;
  List<List<double>> grid() => List<List<double>>.generate(
    rows,
    (_) => List<double>.filled(dates.length, 0),
  );
  final fractions = <IntensityLayer, List<List<double>>>{
    IntensityLayer.fixed: grid(),
    IntensityLayer.flexible: grid(),
    IntensityLayer.free: grid(),
  };
  final totals = <IntensityLayer, List<int>>{
    for (final l in IntensityLayer.values)
      l: List<int>.filled(dates.length, 0),
  };

  for (var col = 0; col < dates.length; col++) {
    final date = dateOnly(dates[col]);
    final day = tasksByDate[date] ?? const <DayTask>[];
    final next = tasksByDate[addDays(date, 1)] ?? const <DayTask>[];
    final fixed = mergedTimedIntervals(
      dayTasks: day,
      tomorrowTasks: next,
      kind: TaskKind.fixed,
    );
    final flexible = mergedTimedIntervals(
      dayTasks: day,
      tomorrowTasks: next,
      kind: TaskKind.flexible,
    );
    final all = mergedTimedIntervals(dayTasks: day, tomorrowTasks: next);
    for (var row = 0; row < rows; row++) {
      final from = row * block;
      final to = from + block;
      final fixedMin = _intersect(fixed, from, to);
      final flexMin = _intersect(flexible, from, to);
      final freeMin = block - _intersect(all, from, to);
      fractions[IntensityLayer.fixed]![row][col] = fixedMin / block;
      fractions[IntensityLayer.flexible]![row][col] = flexMin / block;
      fractions[IntensityLayer.free]![row][col] = freeMin / block;
      totals[IntensityLayer.fixed]![col] += fixedMin;
      totals[IntensityLayer.flexible]![col] += flexMin;
      totals[IntensityLayer.free]![col] += freeMin;
    }
  }
  return WeekIntensityData(
    dates: dates,
    fractions: fractions,
    dayTotals: totals,
  );
}

// ---------------------------------------------------------------------------
// Plan realism
// ---------------------------------------------------------------------------

/// The repeat that ran over most often this week.
@immutable
class OverrunRepeat {
  const OverrunRepeat({
    required this.seriesId,
    required this.title,
    required this.ranOverCount,
    required this.checkedCount,
    required this.plannedMin,
    this.typicalMin,
  });

  final String seriesId;
  final String title;
  final int ranOverCount;
  final int checkedCount;
  final int plannedMin;

  /// Typical actual length from check-in history, only when it runs longer
  /// than [plannedMin] (see [DurationHintCalculator]).
  final int? typicalMin;

  String get headline =>
      '$title ran over $ranOverCount of $checkedCount '
      '${checkedCount == 1 ? 'time' : 'times'}';

  String get detail => typicalMin == null
      ? 'Not enough check-ins yet to suggest a new length.'
      : 'Usually ${formatDurationLower(typicalMin!)}, planned as '
            '${formatDurationLower(plannedMin)}';
}

/// `"How realistic were your plans?"` data for one week.
@immutable
class PlanRealismData {
  const PlanRealismData({
    required this.checkedCount,
    required this.asPlannedCount,
    this.overrunRepeat,
  });

  /// Ended tasks with a check-in (as planned + ran over + skipped).
  final int checkedCount;
  final int asPlannedCount;
  final OverrunRepeat? overrunRepeat;

  /// Share of checked tasks that ran as planned, or `null` with no check-ins.
  int? get asPlannedPercent => checkedCount == 0
      ? null
      : (asPlannedCount * 100 / checkedCount).round();
}

/// Computes [PlanRealismData] from the week's ended tasks and check-ins, using
/// [historyTasks] (tasks up to the end of the week) for the typical length.
PlanRealismData computePlanRealism({
  required CheckinCompletionStats weekStats,
  required List<DayTask> weekTasks,
  required List<DayTask> historyTasks,
  required List<TaskCheckinModel> checkins,
  required CheckinIndex checkinIndex,
  required DateTime now,
}) {
  final checked = <String, int>{};
  final ranOver = <String, int>{};
  final latest = <String, DayTask>{};
  for (final t in weekTasks) {
    final seriesId = t.seriesId;
    if (seriesId == null || !hasTaskEnded(t, now)) continue;
    final checkin = checkinIndex.forTask(t);
    if (checkin == null) continue;
    checked[seriesId] = (checked[seriesId] ?? 0) + 1;
    if (checkin.outcome == CheckinOutcome.ranOver) {
      ranOver[seriesId] = (ranOver[seriesId] ?? 0) + 1;
    }
    final prev = latest[seriesId];
    if (prev == null || !t.date.isBefore(prev.date)) latest[seriesId] = t;
  }

  OverrunRepeat? overrun;
  String? bestId;
  for (final id in ranOver.keys) {
    if (bestId == null) {
      bestId = id;
      continue;
    }
    final byCount = ranOver[id]!.compareTo(ranOver[bestId]!);
    final better =
        byCount > 0 ||
        (byCount == 0 &&
            latest[id]!.title.toLowerCase().compareTo(
                  latest[bestId]!.title.toLowerCase(),
                ) <
                0);
    if (better) bestId = id;
  }
  if (bestId != null) {
    final task = latest[bestId]!;
    final hint = DurationHintCalculator.computeFromTasks(
      title: task.title,
      seriesId: bestId,
      plannedDurationMin: task.durationMin,
      tasks: historyTasks.where((t) => hasTaskEnded(t, now)),
      checkins: checkins,
    );
    overrun = OverrunRepeat(
      seriesId: bestId,
      title: task.title,
      ranOverCount: ranOver[bestId]!,
      checkedCount: checked[bestId]!,
      plannedMin: task.durationMin,
      typicalMin: hint != null && hint.runsLonger ? hint.typicalMin : null,
    );
  }

  return PlanRealismData(
    checkedCount: weekStats.checkedInCount,
    asPlannedCount: weekStats.asPlannedCount,
    overrunRepeat: overrun,
  );
}

// ---------------------------------------------------------------------------
// Weekly review
// ---------------------------------------------------------------------------

/// One `"Repeats you kept"` row: a Flexible repeat's occurrences last week.
@immutable
class RepeatKeptRow {
  RepeatKeptRow({
    required this.seriesId,
    required this.title,
    required List<bool> kept,
    this.colourKey,
  }) : kept = List<bool>.unmodifiable(kept);

  final String seriesId;
  final String title;
  final String? colourKey;

  /// One entry per ended occurrence in date order: `true` kept, `false`
  /// skipped.
  final List<bool> kept;

  int get keptCount => kept.where((k) => k).length;
  int get skippedCount => kept.length - keptCount;
  int get total => kept.length;

  /// Forgiving copy (no streaks are stored).
  String get subtitle {
    final base = '$keptCount of $total';
    if (skippedCount == 0) return '$base · all kept';
    return '$base · $skippedCount '
        '${skippedCount == 1 ? 'miss' : 'misses'} forgiven';
  }
}

/// Monday `"Week in review"` data for the week before the viewed week.
@immutable
class WeeklyReviewData {
  WeeklyReviewData({
    required this.range,
    required this.plannedMin,
    required this.dumpPlacedCount,
    required this.realism,
    required List<RepeatKeptRow> repeats,
    required List<PatternInsight> insights,
  }) : repeats = List<RepeatKeptRow>.unmodifiable(repeats),
       insights = List<PatternInsight>.unmodifiable(insights);

  /// The reviewed (previous) week.
  final ChartsDateRange range;
  final int plannedMin;
  final int dumpPlacedCount;
  final PlanRealismData realism;
  final List<RepeatKeptRow> repeats;
  final List<PatternInsight> insights;

  int? get asPlannedPercent => realism.asPlannedPercent;
}

/// Max rows on the `"Repeats you kept"` card.
const int maxRepeatKeptRows = 4;

/// Groups ended Flexible repeat occurrences in [weekTasks] into kept/skipped
/// rows. Fixed repeats are left out (they have no check-in).
List<RepeatKeptRow> computeRepeatsKept({
  required List<DayTask> weekTasks,
  required CheckinIndex checkinIndex,
  required DateTime now,
}) {
  final bySeries = <String, List<DayTask>>{};
  for (final t in weekTasks) {
    if (t.seriesId == null || t.kind != TaskKind.flexible) continue;
    if (!hasTaskEnded(t, now)) continue;
    bySeries.putIfAbsent(t.seriesId!, () => <DayTask>[]).add(t);
  }
  final rows = <RepeatKeptRow>[];
  bySeries.forEach((id, tasks) {
    tasks.sort((a, b) => a.date.compareTo(b.date));
    rows.add(
      RepeatKeptRow(
        seriesId: id,
        title: tasks.last.title,
        colourKey: tasks.last.label?.colourKey,
        kept: [
          for (final t in tasks)
            checkinIndex.forTask(t)?.outcome != CheckinOutcome.skipped,
        ],
      ),
    );
  });
  rows.sort((a, b) {
    final c = b.total.compareTo(a.total);
    return c != 0 ? c : a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return rows.length > maxRepeatKeptRows
      ? rows.sublist(0, maxRepeatKeptRows)
      : rows;
}
