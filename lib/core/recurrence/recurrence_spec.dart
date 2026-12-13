import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';

/// Supported repeat frequencies for PlanB recurring task series.
enum RecurrenceFrequency {
  daily('DAILY'),
  weekly('WEEKLY'),
  monthly('MONTHLY');

  RecurrenceFrequency(this.icalName);

  final String icalName;
}

/// Day of week for `BYDAY` repeat rules.
enum RecurrenceWeekday {
  monday(DateTime.monday, 'MO'),
  tuesday(DateTime.tuesday, 'TU'),
  wednesday(DateTime.wednesday, 'WE'),
  thursday(DateTime.thursday, 'TH'),
  friday(DateTime.friday, 'FR'),
  saturday(DateTime.saturday, 'SA'),
  sunday(DateTime.sunday, 'SU');

  RecurrenceWeekday(this.dateTimeWeekday, this.icalCode);

  /// Matches `DateTime.monday` (`1`) .. `DateTime.sunday` (`7`).
  final int dateTimeWeekday;

  /// Two-letter RFC 5545 weekday code (`MO`..`SU`).
  final String icalCode;

  static RecurrenceWeekday fromDateTimeWeekday(int weekday) {
    for (final value in RecurrenceWeekday.values) {
      if (value.dateTimeWeekday == weekday) return value;
    }
    throw ArgumentError.value(
      weekday,
      'weekday',
      'Expected DateTime weekday 1..7',
    );
  }
}

/// Pure-Dart specification for building or inspecting an RRULE string without
/// exposing the underlying `rrule` package to the rest of the codebase.
@immutable
class RecurrenceSpec {
  RecurrenceSpec({
    required this.frequency,
    this.interval = 1,
    Set<RecurrenceWeekday> byWeekdays = const <RecurrenceWeekday>{},
    this.byMonthDay,
    DateTime? until,
    this.count,
  }) : assert(interval >= 1, 'interval must be >= 1'),
       assert(
         until == null || count == null,
         'until and count are mutually exclusive',
       ),
       assert(count == null || count >= 1, 'count must be >= 1'),
       assert(
         byMonthDay == null ||
             (frequency == RecurrenceFrequency.monthly &&
                 ((byMonthDay >= 1 && byMonthDay <= 31) || byMonthDay == -1)),
         'byMonthDay is only valid for monthly rules (1..31 or -1)',
       ),
       byWeekdays = Set<RecurrenceWeekday>.unmodifiable(byWeekdays),
       until = until == null ? null : dateOnly(until);

  factory RecurrenceSpec.daily({
    int interval = 1,
    DateTime? until,
    int? count,
  }) => RecurrenceSpec(
    frequency: RecurrenceFrequency.daily,
    interval: interval,
    until: until,
    count: count,
  );

  factory RecurrenceSpec.weekly({
    int interval = 1,
    Set<RecurrenceWeekday> byWeekdays = const <RecurrenceWeekday>{},
    DateTime? until,
    int? count,
  }) => RecurrenceSpec(
    frequency: RecurrenceFrequency.weekly,
    interval: interval,
    byWeekdays: byWeekdays,
    until: until,
    count: count,
  );

  factory RecurrenceSpec.weekdays(
    Set<RecurrenceWeekday> weekdays, {
    int interval = 1,
    DateTime? until,
    int? count,
  }) {
    if (weekdays.isEmpty) {
      throw ArgumentError.value(
        weekdays,
        'weekdays',
        'Chosen weekdays cannot be empty',
      );
    }
    return RecurrenceSpec(
      frequency: RecurrenceFrequency.weekly,
      interval: interval,
      byWeekdays: weekdays,
      until: until,
      count: count,
    );
  }

  factory RecurrenceSpec.monthly({
    required int dayOfMonth,
    int interval = 1,
    DateTime? until,
    int? count,
  }) => RecurrenceSpec(
    frequency: RecurrenceFrequency.monthly,
    interval: interval,
    byMonthDay: dayOfMonth,
    until: until,
    count: count,
  );

  final RecurrenceFrequency frequency;
  final int interval;
  final Set<RecurrenceWeekday> byWeekdays;
  final int? byMonthDay;
  final DateTime? until;
  final int? count;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! RecurrenceSpec) return false;
    return frequency == other.frequency &&
        interval == other.interval &&
        byWeekdays.length == other.byWeekdays.length &&
        byWeekdays.containsAll(other.byWeekdays) &&
        byMonthDay == other.byMonthDay &&
        until == other.until &&
        count == other.count;
  }

  @override
  int get hashCode {
    final sortedDays = byWeekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    return Object.hash(
      frequency,
      interval,
      Object.hashAll(sortedDays),
      byMonthDay,
      until,
      count,
    );
  }

  @override
  String toString() =>
      'RecurrenceSpec(frequency: ${frequency.name}, interval: $interval, '
      'byWeekdays: $byWeekdays, byMonthDay: $byMonthDay, '
      'until: ${until == null ? null : formatIsoDate(until!)}, count: $count)';
}
