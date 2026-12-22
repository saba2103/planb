import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Encapsulates PlanB's day budget and profile timezone policy.
///
/// PlanB rule: every day is always a 24-hour (1,440-minute) budget, including
/// DST spring-forward (23h) and fall-back (25h) days. Real-clock calculations
/// such as the live countdown use the user's profile [timeZone].
@immutable
class DayPolicy {
  const DayPolicy({
    this.timeZone = defaultTimeZone,
    this.budgetMinutesPerDay = minutesPerDay,
  }) : assert(budgetMinutesPerDay > 0, 'budgetMinutesPerDay must be positive');

  /// Creates a [DayPolicy] from a user's [ProfileModel], falling back to
  /// [defaultTimeZone] when no profile is loaded yet.
  factory DayPolicy.fromProfile(ProfileModel? profile) {
    final tzName = profile?.timeZone.trim();
    return DayPolicy(
      timeZone: (tzName == null || tzName.isEmpty) ? defaultTimeZone : tzName,
    );
  }

  static const String defaultTimeZone = 'UTC';

  static bool _tzInitialized = false;

  /// Ensures the embedded IANA timezone database is loaded (idempotent).
  ///
  /// Uses the `latest_all` variant on purpose. Browsers and phones still report
  /// older or linked names (Chrome says `Asia/Calcutta` for India, and
  /// `Europe/Stockholm` is a link). The default variant leaves those out, which
  /// silently turned them into `UTC`.
  static void ensureTimeZonesInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }

  /// Validates [candidate] against the embedded IANA timezone database,
  /// returning its canonical identifier or [defaultTimeZone] (`'UTC'`) if
  /// missing or unrecognized.
  static String normalizeTimeZone(String? candidate) {
    final trimmed = candidate?.trim();
    if (trimmed == null || trimmed.isEmpty) return defaultTimeZone;
    ensureTimeZonesInitialized();
    try {
      return tz.getLocation(trimmed).name;
    } on tz.LocationNotFoundException {
      return defaultTimeZone;
    }
  }

  /// IANA timezone name from the user's profile (e.g. `'Asia/Kolkata'`,
  /// `'America/New_York'`, `'UTC'`).
  final String timeZone;

  /// Daily planning budget in minutes (always `1440` by default, even on DST
  /// transition days).
  final int budgetMinutesPerDay;

  /// Resolves [timeZone] to an IANA [tz.Location], falling back to `UTC` if
  /// the stored timezone identifier is unrecognized.
  tz.Location resolveLocation() {
    ensureTimeZonesInitialized();
    try {
      return tz.getLocation(timeZone);
    } on tz.LocationNotFoundException {
      return tz.UTC;
    }
  }

  /// Converts [instant] into the profile's [timeZone].
  tz.TZDateTime toZoned(DateTime instant) {
    final location = resolveLocation();
    return tz.TZDateTime.from(instant.toUtc(), location);
  }

  /// Returns today's calendar date (UTC date-only) in the profile's [timeZone].
  DateTime today(Clock clock) => dateOnly(toZoned(clock.now()));

  /// Returns the daily budget in minutes for [date].
  ///
  /// Always [budgetMinutesPerDay] (1,440 minutes / 24 hours), even on DST
  /// spring-forward or fall-back days.
  int budgetMinutesForDate(DateTime date) => budgetMinutesPerDay;

  /// Returns the real elapsed clock duration of calendar [date] in [timeZone]
  /// (e.g. 23 hours on spring-forward, 25 hours on fall-back, 24 hours on
  /// standard days).
  Duration realDayLength(DateTime date) {
    final location = resolveLocation();
    final d = dateOnly(date);
    final start = tz.TZDateTime(location, d.year, d.month, d.day);
    final end = tz.TZDateTime(location, d.year, d.month, d.day + 1);
    return end.difference(start);
  }

  /// Returns the real-clock [Duration] remaining until next local midnight in
  /// [timeZone] from [instant].
  Duration timeLeftToday(DateTime instant) {
    final zoned = toZoned(instant);
    final nextMidnight = tz.TZDateTime(
      zoned.location,
      zoned.year,
      zoned.month,
      zoned.day + 1,
    );
    final remaining = nextMidnight.difference(zoned);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayPolicy &&
          timeZone == other.timeZone &&
          budgetMinutesPerDay == other.budgetMinutesPerDay;

  @override
  int get hashCode => Object.hash(timeZone, budgetMinutesPerDay);

  @override
  String toString() =>
      'DayPolicy(timeZone: $timeZone, '
      'budgetMinutesPerDay: $budgetMinutesPerDay)';
}
