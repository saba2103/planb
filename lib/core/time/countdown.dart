import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:timezone/timezone.dart' as tz;

/// Calculates remaining [Duration] until next local midnight (clamped to zero).
Duration durationLeftToday(DateTime now, {DayPolicy? policy}) {
  final Duration remaining;
  if (policy != null) {
    remaining = policy.timeLeftToday(now);
  } else if (now is tz.TZDateTime) {
    final nextMidnight = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
    );
    remaining = nextMidnight.difference(now);
  } else if (now.isUtc) {
    final nextMidnight = DateTime.utc(now.year, now.month, now.day + 1);
    remaining = nextMidnight.difference(now);
  } else {
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    remaining = nextMidnight.difference(now);
  }

  if (remaining.isNegative) return Duration.zero;
  return remaining;
}

/// Calculates real-clock hours remaining until next local midnight as a
/// `double` (remaining time / 3,600 seconds).
///
/// - When [policy] is provided, [now] is evaluated in [policy]'s IANA
///   timezone (so DST spring-forward days yield `23.0` hours at `00:00:00` and
///   fall-back days yield `25.0` hours).
/// - When [policy] is omitted, uses [now]'s own timezone (`tz.TZDateTime`,
///   UTC, or local `DateTime`).
double hoursLeftToday(DateTime now, {DayPolicy? policy}) {
  final remaining = durationLeftToday(now, policy: policy);
  return remaining.inMicroseconds / Duration.microsecondsPerHour;
}

/// Evaluates [hoursLeftToday] using an injected [Clock].
double hoursLeftTodayFromClock(Clock clock, {DayPolicy? policy}) =>
    hoursLeftToday(clock.now(), policy: policy);

/// Formats [hoursLeftToday] to 5 decimal places (e.g. `"16.78631"`,
/// `"24.00000"`, `"0.00028"`).
String formatHoursLeftToday(DateTime now, {DayPolicy? policy}) =>
    hoursLeftToday(now, policy: policy).toStringAsFixed(5);

/// Formats remaining time today in `h m` form for `CountdownFormat.hm`
/// (e.g. `"16h 47m"`, `"45m"`, `"0m"`).
String formatHoursMinutesLeftToday(DateTime now, {DayPolicy? policy}) {
  final remaining = durationLeftToday(now, policy: policy);
  final totalMin = remaining.inMinutes;
  if (totalMin <= 0) return '0m';
  return formatDurationLower(totalMin);
}

/// Formats the Home screen countdown copy (e.g. `"16.78631 hours left today"`).
String formatHoursLeftLabel(DateTime now, {DayPolicy? policy}) =>
    '${formatHoursLeftToday(now, policy: policy)} hours left today';
