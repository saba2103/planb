import 'package:json_annotation/json_annotation.dart';
import 'package:planb/core/time/date_math.dart';

/// First day of the user's planning week stored on
/// `public.profiles.week_start`.
///
/// Pure Dart domain enum (no Flutter imports).
@JsonEnum(valueField: 'key')
enum WeekStart {
  monday('monday', 'Monday', DateTime.monday),
  sunday('sunday', 'Sunday', DateTime.sunday);

  WeekStart(this.key, this.label, this.isoWeekday);

  /// Stable database / serialization key.
  final String key;

  /// Human-readable label.
  final String label;

  /// Matching `DateTime.weekday` constant (`DateTime.monday == 1`,
  /// `DateTime.sunday == 7`).
  final int isoWeekday;

  /// Returns the UTC date-only first day of the week containing [date].
  DateTime startOfWeek(DateTime date) {
    final normalized = dateOnly(date);
    final offset = switch (this) {
      WeekStart.monday => normalized.weekday - DateTime.monday,
      WeekStart.sunday => normalized.weekday % 7,
    };
    return addDays(normalized, -offset);
  }

  /// Returns the UTC date-only last day of the week containing [date].
  ///
  /// Used by Task Dump's `"This week"` by-when shortcut
  /// (`dump_tasks.due_date`).
  DateTime endOfWeek(DateTime date) => addDays(startOfWeek(date), 6);

  /// Whether [date] falls on this configured start-of-week weekday.
  bool isStartDay(DateTime date) => dateOnly(date).weekday == isoWeekday;

  static WeekStart fromKey(String? key) {
    return WeekStart.values.firstWhere(
      (value) => value.key == key,
      orElse: () => WeekStart.monday,
    );
  }
}
