import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';

/// An unscheduled timed gap on a single day's 24-hour timeline (`0..1440`).
@immutable
class FreeSlot {
  const FreeSlot({required this.startMinute, required this.endMinute})
    : assert(
        startMinute >= 0 && startMinute < minutesPerDay,
        'startMinute must be in 0..1439',
      ),
      assert(
        endMinute > startMinute && endMinute <= minutesPerDay,
        'endMinute must be in (startMinute..1440]',
      );

  final int startMinute;
  final int endMinute;

  /// Start minute after midnight (`0..1439`).
  int get start => startMinute;

  /// End minute after midnight (`1..1440`).
  int get end => endMinute;

  /// Duration of this free slot in minutes.
  int get length => endMinute - startMinute;

  /// Alias for [length] matching PlanB's `*Min` naming convention.
  int get durationMin => length;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FreeSlot &&
          startMinute == other.startMinute &&
          endMinute == other.endMinute;

  @override
  int get hashCode => Object.hash(startMinute, endMinute);

  @override
  String toString() =>
      'FreeSlot(start: $startMinute, end: $endMinute, length: $length)';
}

/// Computes free timed gaps between timed tasks on a day.
///
/// Rules:
/// - Untimed tasks never create or fill free slots.
/// - Overlapping timed tasks (e.g. Flexible tasks) are merged before finding
///   gaps.
/// - Tasks from the next day that start before midnight (`countsTomorrow`,
///   `startMinute < 0`) occupy `[1440 + startMinute, 1440]` on the evening
///   before so late-night sleep hours are not offered as free slots.
/// - An empty day (or a day with only untimed tasks) has a single free slot
///   from `0` to `1440` (12 AM to 12 AM, 24H).
abstract final class FreeSlots {
  static List<FreeSlot> compute({
    required DateTime date,
    required Iterable<DayTask> tasks,
    Iterable<DayTask> countsTomorrow = const <DayTask>[],
  }) {
    final targetDate = dateOnly(date);
    final tomorrow = addDays(targetDate, 1);
    final intervals = <(int, int)>[];

    void addInterval(int start, int end) {
      final s = start.clamp(0, minutesPerDay);
      final e = end.clamp(0, minutesPerDay);
      if (e > s) {
        intervals.add((s, e));
      }
    }

    for (final task in tasks) {
      if (!task.isTimed) continue;
      if (isSameCalendarDate(task.date, targetDate)) {
        addInterval(task.startMinute!, task.endMinute!);
      } else if (isSameCalendarDate(task.date, tomorrow) &&
          task.startMinute! < 0) {
        addInterval(minutesPerDay + task.startMinute!, minutesPerDay);
      }
    }

    for (final task in countsTomorrow) {
      if (!task.isTimed || task.startMinute! >= 0) continue;
      addInterval(minutesPerDay + task.startMinute!, minutesPerDay);
    }

    if (intervals.isEmpty) {
      return const <FreeSlot>[
        FreeSlot(startMinute: 0, endMinute: minutesPerDay),
      ];
    }

    intervals.sort((a, b) {
      final cmp = a.$1.compareTo(b.$1);
      return cmp != 0 ? cmp : a.$2.compareTo(b.$2);
    });

    final merged = <(int, int)>[];
    var currentStart = intervals.first.$1;
    var currentEnd = intervals.first.$2;
    for (var i = 1; i < intervals.length; i++) {
      final next = intervals[i];
      if (next.$1 <= currentEnd) {
        currentEnd = math.max(currentEnd, next.$2);
      } else {
        merged.add((currentStart, currentEnd));
        currentStart = next.$1;
        currentEnd = next.$2;
      }
    }
    merged.add((currentStart, currentEnd));

    final slots = <FreeSlot>[];
    var cursor = 0;
    for (final block in merged) {
      if (block.$1 > cursor) {
        slots.add(FreeSlot(startMinute: cursor, endMinute: block.$1));
      }
      cursor = math.max(cursor, block.$2);
    }
    if (cursor < minutesPerDay) {
      slots.add(FreeSlot(startMinute: cursor, endMinute: minutesPerDay));
    }

    return List<FreeSlot>.unmodifiable(slots);
  }
}
