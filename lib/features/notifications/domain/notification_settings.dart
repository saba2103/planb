import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';

/// Default morning plan reminder time (8:00 AM -> 480 minutes after midnight).
const int kDefaultMorningNotificationMinute = 8 * minutesPerHour;

/// Default evening todo nudge time (8:00 PM -> 1200 minutes after midnight).
const int kDefaultEveningNotificationMinute = 20 * minutesPerHour;

/// Parses a Postgres/SQL `TIME` string (`'HH:MM:SS'` or `'HH:MM'`) into minutes
/// after midnight (`0..1439`), returning [fallback] if malformed.
int parseSqlTimeToMinuteOfDay(String? raw, {required int fallback}) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return fallback;
  final parts = trimmed.split(':');
  if (parts.length < 2) return fallback;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return fallback;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return fallback;
  return hour * minutesPerHour + minute;
}

/// Formats minutes after midnight (`0..1439`) as a SQL `TIME` string
/// (`'HH:MM:00'`).
String formatMinuteOfDayToSqlTime(int minuteOfDay) {
  final normalized = minuteOfDay % minutesPerDay;
  final hour = normalized ~/ minutesPerHour;
  final minute = normalized % minutesPerHour;
  final hh = hour.toString().padLeft(2, '0');
  final mm = minute.toString().padLeft(2, '0');
  return '$hh:$mm:00';
}

/// Effective notification preferences resolved from `public.profiles`.
///
/// Pure Dart value object shared by the offline scheduler and Settings
/// providers (P09b).
@immutable
class NotificationSettings {
  const NotificationSettings({
    this.notifyTaskDefaultMin = kDefaultFixedReminderMin,
    this.morningEnabled = true,
    this.morningMinuteOfDay = kDefaultMorningNotificationMinute,
    this.eveningEnabled = true,
    this.eveningMinuteOfDay = kDefaultEveningNotificationMinute,
    this.eveningDumpEnabled = true,
    this.timeZone = DayPolicy.defaultTimeZone,
  });

  /// Builds [NotificationSettings] from a user's [ProfileModel], falling back
  /// to PlanB defaults when [profile] is `null`.
  factory NotificationSettings.fromProfile(ProfileModel? profile) {
    if (profile == null) {
      return const NotificationSettings();
    }
    return NotificationSettings(
      notifyTaskDefaultMin: profile.notifyTaskDefaultMin,
      morningEnabled: profile.notifyMorningEnabled,
      morningMinuteOfDay: parseSqlTimeToMinuteOfDay(
        profile.notifyMorningTime,
        fallback: kDefaultMorningNotificationMinute,
      ),
      eveningEnabled: profile.notifyEveningEnabled,
      eveningMinuteOfDay: parseSqlTimeToMinuteOfDay(
        profile.notifyEveningTime,
        fallback: kDefaultEveningNotificationMinute,
      ),
      eveningDumpEnabled: profile.eveningDumpEnabled,
      timeZone: DayPolicy.normalizeTimeZone(profile.timeZone),
    );
  }

  /// Default reminder offset in minutes for new timed Fixed tasks, or `null`
  /// when task reminders are globally switched off.
  // PRODUCT-QUESTION: Confirm whether global task reminders off in Settings
  // should stay represented by nullable
  // `profiles.notify_task_default_min = null` (current schema-aligned default)
  // or get a separate `notify_task_enabled` boolean column in a future
  // migration.
  final int? notifyTaskDefaultMin;

  final bool morningEnabled;
  final int morningMinuteOfDay;
  final bool eveningEnabled;
  final int eveningMinuteOfDay;

  /// Evening voice dump prompt before the Sleep task
  /// (`profiles.evening_dump_enabled`).
  final bool eveningDumpEnabled;
  final String timeZone;

  /// Whether timed task reminders are enabled globally.
  bool get taskRemindersEnabled => notifyTaskDefaultMin != null;

  int get morningHour => (morningMinuteOfDay % minutesPerDay) ~/ minutesPerHour;
  int get morningMinute =>
      (morningMinuteOfDay % minutesPerDay) % minutesPerHour;

  int get eveningHour => (eveningMinuteOfDay % minutesPerDay) ~/ minutesPerHour;
  int get eveningMinute =>
      (eveningMinuteOfDay % minutesPerDay) % minutesPerHour;

  String get morningSqlTime => formatMinuteOfDayToSqlTime(morningMinuteOfDay);
  String get eveningSqlTime => formatMinuteOfDayToSqlTime(eveningMinuteOfDay);

  NotificationSettings copyWith({
    int? notifyTaskDefaultMin,
    bool clearNotifyTaskDefaultMin = false,
    bool? morningEnabled,
    int? morningMinuteOfDay,
    bool? eveningEnabled,
    int? eveningMinuteOfDay,
    bool? eveningDumpEnabled,
    String? timeZone,
  }) {
    return NotificationSettings(
      notifyTaskDefaultMin: clearNotifyTaskDefaultMin
          ? null
          : (notifyTaskDefaultMin ?? this.notifyTaskDefaultMin),
      morningEnabled: morningEnabled ?? this.morningEnabled,
      morningMinuteOfDay: morningMinuteOfDay ?? this.morningMinuteOfDay,
      eveningEnabled: eveningEnabled ?? this.eveningEnabled,
      eveningMinuteOfDay: eveningMinuteOfDay ?? this.eveningMinuteOfDay,
      eveningDumpEnabled: eveningDumpEnabled ?? this.eveningDumpEnabled,
      timeZone: timeZone ?? this.timeZone,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationSettings &&
          notifyTaskDefaultMin == other.notifyTaskDefaultMin &&
          morningEnabled == other.morningEnabled &&
          morningMinuteOfDay == other.morningMinuteOfDay &&
          eveningEnabled == other.eveningEnabled &&
          eveningMinuteOfDay == other.eveningMinuteOfDay &&
          eveningDumpEnabled == other.eveningDumpEnabled &&
          timeZone == other.timeZone;

  @override
  int get hashCode => Object.hash(
    notifyTaskDefaultMin,
    morningEnabled,
    morningMinuteOfDay,
    eveningEnabled,
    eveningMinuteOfDay,
    eveningDumpEnabled,
    timeZone,
  );
}
