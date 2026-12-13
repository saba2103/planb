import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';

/// En-dash separator with surrounding spaces used in Figma time ranges
/// (e.g. `"11 AM – 2 PM"`).
const String timeRangeSeparator = ' \u2013 ';

/// Formats a duration in minutes using uppercase chip copy matching Figma
/// task rows and free slots (e.g. `"4H"`, `"5H 30M"`, `"45M"`, `"24H"`).
String formatDurationUpper(int minutes) {
  if (minutes <= 0) return '0M';
  final hours = minutes ~/ minutesPerHour;
  final mins = minutes % minutesPerHour;
  if (hours == 0) return '${mins}M';
  if (mins == 0) return '${hours}H';
  return '${hours}H ${mins}M';
}

/// Formats a duration in minutes using lowercase summary copy matching Figma
/// donut, duration strip, and over-budget banners (e.g. `"19h 20m"`, `"8h"`,
/// `"45m"`, `"0h"`).
String formatDurationLower(int minutes) {
  if (minutes <= 0) return '0h';
  final hours = minutes ~/ minutesPerHour;
  final mins = minutes % minutesPerHour;
  if (hours == 0) return '${mins}m';
  if (mins == 0) return '${hours}h';
  return '${hours}h ${mins}m';
}

/// Formats a duration in minutes for Task Detail pills (e.g. `"3 hours"`,
/// `"1 hour"`, `"45 mins"`, `"1 min"`, `"1h 30m"`).
String formatDurationLong(int minutes) {
  if (minutes <= 0) return '0 mins';
  final hours = minutes ~/ minutesPerHour;
  final mins = minutes % minutesPerHour;
  if (hours == 0) {
    return mins == 1 ? '1 min' : '$mins mins';
  }
  if (mins == 0) {
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  return '${hours}h ${mins}m';
}

/// Formats a minute-of-day offset as 12-hour clock copy matching Figma
/// (e.g. `"12 AM"`, `"7 AM"`, `"11 AM"`, `"2 PM"`, `"8:30 PM"`, `"11 PM"`).
///
/// Negative offsets (midnight-crossing start times like `-60` for 11 PM) and
/// offsets `>= 1440` (like `1440` for 12 AM) wrap cleanly via Euclidean modulo.
String formatMinuteOfDay(int minute) {
  final normalized = minute % minutesPerDay;
  final hour24 = normalized ~/ minutesPerHour;
  final mins = normalized % minutesPerHour;
  final period = hour24 < 12 ? 'AM' : 'PM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  if (mins == 0) {
    return '$hour12 $period';
  }
  final paddedMins = mins.toString().padLeft(2, '0');
  return '$hour12:$paddedMins $period';
}

/// Formats a timed range using Figma copy (e.g. `"11 AM – 2 PM"`,
/// `"3 PM – 8:30 PM"`, `"12 AM – 12 AM"`, `"11 PM – 7 AM"`).
String formatTimeRange(int startMinute, int endMinute) =>
    '${formatMinuteOfDay(startMinute)}$timeRangeSeparator'
    '${formatMinuteOfDay(endMinute)}';

/// Formats [task]'s clock range, or returns `null` when [task] is untimed.
String? formatTaskTimeRange(DayTask task) {
  if (!task.isTimed) return null;
  return formatTimeRange(task.startMinute!, task.endMinute!);
}
