/// Number of minutes in a standard 24-hour PlanB day budget.
const int minutesPerDay = 1440;

/// Number of minutes in one hour.
const int minutesPerHour = 60;

/// Normalizes [dateTime] to its wall-clock calendar date at UTC midnight
/// (`DateTime.utc(year, month, day)`), avoiding local DST drift during calendar
/// arithmetic.
DateTime dateOnly(DateTime dateTime) =>
    DateTime.utc(dateTime.year, dateTime.month, dateTime.day);

/// Adds [days] calendar days to [date], returning a UTC date-only [DateTime].
DateTime addDays(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

/// Returns the signed calendar day difference (`to - from`).
int daysBetween(DateTime from, DateTime to) =>
    dateOnly(to).difference(dateOnly(from)).inDays;

/// Returns `true` when [a] and [b] fall on the same wall-clock calendar date.
bool isSameCalendarDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Formats [date] as an ISO-8601 date-only string (`YYYY-MM-DD`).
String formatIsoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Computes the wall-clock local [DateTime] for [date] plus [minuteOffset].
///
/// [minuteOffset] is minutes after midnight on [date] and may be negative
/// (for midnight-crossing tasks starting the evening before, e.g. `-60` for
/// 11 PM the previous day) or `>= 1440` (crossing into the next day).
DateTime wallClockDateTime(DateTime date, int minuteOffset) {
  final dayOffset = (minuteOffset / minutesPerDay).floor();
  final minuteOfDay = minuteOffset - dayOffset * minutesPerDay;
  final hour = minuteOfDay ~/ minutesPerHour;
  final minute = minuteOfDay % minutesPerHour;
  final shiftedDate = DateTime.utc(date.year, date.month, date.day + dayOffset);
  return DateTime(
    shiftedDate.year,
    shiftedDate.month,
    shiftedDate.day,
    hour,
    minute,
  );
}

/// Converts [dateTime]'s wall-clock fields into a UTC [DateTime] suitable for
/// timezone-agnostic wall-clock comparisons (e.g. comparing a `TZDateTime` in
/// `America/New_York` against a wall-clock task end time on a host running in
/// IST or UTC).
DateTime wallClockInstantKey(DateTime dateTime) => DateTime.utc(
  dateTime.year,
  dateTime.month,
  dateTime.day,
  dateTime.hour,
  dateTime.minute,
  dateTime.second,
  dateTime.millisecond,
  dateTime.microsecond,
);

/// Computes a UTC wall-clock comparison key for [date] plus [minuteOffset].
DateTime wallClockMinuteKey(DateTime date, int minuteOffset) {
  final dayOffset = (minuteOffset / minutesPerDay).floor();
  final minuteOfDay = minuteOffset - dayOffset * minutesPerDay;
  final hour = minuteOfDay ~/ minutesPerHour;
  final minute = minuteOfDay % minutesPerHour;
  return DateTime.utc(
    date.year,
    date.month,
    date.day + dayOffset,
    hour,
    minute,
  );
}

/// Converts ([date], [minuteOffset]) to an absolute wall-clock minute index
/// relative to Unix epoch `1970-01-01 00:00`, enabling exact interval overlap
/// checks across midnight boundaries.
int wallClockEpochMinutes(DateTime date, int minuteOffset) {
  final days =
      dateOnly(date).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return days * minutesPerDay + minuteOffset;
}
