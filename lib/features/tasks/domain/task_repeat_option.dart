import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';

/// User-facing repeat presets matching Figma's Repeat & Custom Repeat sheets.
enum TaskRepeatPreset {
  none('none'),
  daily('daily'),
  weekly('weekly'),
  weekdays('weekdays'),
  chosenWeekdays('chosen_weekdays'),
  custom('custom');

  TaskRepeatPreset(this.analyticsKey);

  /// Stable analytics value for `repeat_type`.
  final String analyticsKey;
}

/// End condition for custom repeating task rules.
enum CustomRepeatEndType { never, onDate, afterCount }

/// Standard Monday–Friday weekday set.
const Set<RecurrenceWeekday> kMondayToFriday = <RecurrenceWeekday>{
  RecurrenceWeekday.monday,
  RecurrenceWeekday.tuesday,
  RecurrenceWeekday.wednesday,
  RecurrenceWeekday.thursday,
  RecurrenceWeekday.friday,
};

/// Ordered Monday..Sunday weekday list for UI toggles and summaries.
const List<RecurrenceWeekday> kOrderedWeekdays = <RecurrenceWeekday>[
  RecurrenceWeekday.monday,
  RecurrenceWeekday.tuesday,
  RecurrenceWeekday.wednesday,
  RecurrenceWeekday.thursday,
  RecurrenceWeekday.friday,
  RecurrenceWeekday.saturday,
  RecurrenceWeekday.sunday,
];

/// Pure-Dart repeat configuration used by the Create/Edit Task form.
@immutable
class TaskRepeatConfig {
  TaskRepeatConfig({
    this.preset = TaskRepeatPreset.none,
    this.frequency = RecurrenceFrequency.weekly,
    this.interval = 1,
    Set<RecurrenceWeekday> weekdays = const <RecurrenceWeekday>{},
    this.monthlyDay = 1,
    this.endType = CustomRepeatEndType.never,
    DateTime? endDate,
    this.endCount = 10,
  }) : assert(interval >= 1, 'interval must be >= 1'),
       assert(monthlyDay >= 1 && monthlyDay <= 31, 'monthlyDay must be 1..31'),
       assert(endCount >= 1, 'endCount must be >= 1'),
       weekdays = Set<RecurrenceWeekday>.unmodifiable(weekdays),
       endDate = endDate == null ? null : dateOnly(endDate);

  const TaskRepeatConfig.none()
    : preset = TaskRepeatPreset.none,
      frequency = RecurrenceFrequency.weekly,
      interval = 1,
      weekdays = const <RecurrenceWeekday>{},
      monthlyDay = 1,
      endType = CustomRepeatEndType.never,
      endDate = null,
      endCount = 10;

  factory TaskRepeatConfig.daily() => TaskRepeatConfig(
    preset: TaskRepeatPreset.daily,
    frequency: RecurrenceFrequency.daily,
  );

  factory TaskRepeatConfig.weekly(DateTime anchorDate) => TaskRepeatConfig(
    preset: TaskRepeatPreset.weekly,
    weekdays: <RecurrenceWeekday>{
      RecurrenceWeekday.fromDateTimeWeekday(anchorDate.weekday),
    },
  );

  factory TaskRepeatConfig.weekdays() => TaskRepeatConfig(
    preset: TaskRepeatPreset.weekdays,
    weekdays: kMondayToFriday,
  );

  factory TaskRepeatConfig.chosenWeekdays(Set<RecurrenceWeekday> days) =>
      TaskRepeatConfig(preset: TaskRepeatPreset.chosenWeekdays, weekdays: days);

  factory TaskRepeatConfig.custom({
    required RecurrenceFrequency frequency,
    int interval = 1,
    Set<RecurrenceWeekday> weekdays = const <RecurrenceWeekday>{},
    int monthlyDay = 1,
    CustomRepeatEndType endType = CustomRepeatEndType.never,
    DateTime? endDate,
    int endCount = 10,
  }) => TaskRepeatConfig(
    preset: TaskRepeatPreset.custom,
    frequency: frequency,
    interval: interval,
    weekdays: weekdays,
    monthlyDay: monthlyDay,
    endType: endType,
    endDate: endDate,
    endCount: endCount,
  );

  /// Reconstructs a [TaskRepeatConfig] from a persisted [TaskSeriesModel].
  factory TaskRepeatConfig.fromSeries(
    TaskSeriesModel series,
    RecurrenceEngine engine,
  ) {
    final spec = engine.parseRrule(series.rrule);
    final effectiveUntil = spec.until ?? series.endsOn;
    final hasEndCondition = effectiveUntil != null || spec.count != null;

    if (!hasEndCondition && spec.interval == 1) {
      if (spec.frequency == RecurrenceFrequency.daily &&
          spec.byWeekdays.isEmpty &&
          spec.byMonthDay == null) {
        return TaskRepeatConfig.daily();
      }
      if (spec.frequency == RecurrenceFrequency.weekly &&
          spec.byMonthDay == null) {
        if (spec.byWeekdays.isEmpty) {
          return TaskRepeatConfig.weekly(series.startsOn);
        }
        if (spec.byWeekdays.length == kMondayToFriday.length &&
            spec.byWeekdays.containsAll(kMondayToFriday)) {
          return TaskRepeatConfig.weekdays();
        }
        final anchorDay = RecurrenceWeekday.fromDateTimeWeekday(
          series.startsOn.weekday,
        );
        if (spec.byWeekdays.length == 1 &&
            spec.byWeekdays.contains(anchorDay)) {
          return TaskRepeatConfig.weekly(series.startsOn);
        }
        return TaskRepeatConfig.chosenWeekdays(spec.byWeekdays);
      }
    }

    final endType = spec.count != null
        ? CustomRepeatEndType.afterCount
        : effectiveUntil != null
        ? CustomRepeatEndType.onDate
        : CustomRepeatEndType.never;

    final resolvedWeekdays =
        spec.frequency == RecurrenceFrequency.weekly && spec.byWeekdays.isEmpty
        ? <RecurrenceWeekday>{
            RecurrenceWeekday.fromDateTimeWeekday(series.startsOn.weekday),
          }
        : spec.byWeekdays;

    final resolvedMonthlyDay = spec.byMonthDay != null && spec.byMonthDay! >= 1
        ? spec.byMonthDay!
        : series.startsOn.day;

    return TaskRepeatConfig.custom(
      frequency: spec.frequency,
      interval: spec.interval,
      weekdays: resolvedWeekdays,
      monthlyDay: resolvedMonthlyDay.clamp(1, 31),
      endType: endType,
      endDate: effectiveUntil,
      endCount: spec.count ?? 10,
    );
  }

  final TaskRepeatPreset preset;
  final RecurrenceFrequency frequency;
  final int interval;
  final Set<RecurrenceWeekday> weekdays;
  final int monthlyDay;
  final CustomRepeatEndType endType;
  final DateTime? endDate;
  final int endCount;

  bool get isRepeating => preset != TaskRepeatPreset.none;

  String get analyticsType => preset.analyticsKey;

  /// Effective `ends_on` date to store on `task_series`, or `null` when
  /// unbounded or count-limited.
  DateTime? effectiveEndsOn() {
    if (preset == TaskRepeatPreset.custom &&
        endType == CustomRepeatEndType.onDate) {
      return endDate;
    }
    return null;
  }

  /// Converts this configuration into a [RecurrenceSpec] anchored at
  /// [anchorDate], or `null` when [isRepeating] is `false`.
  RecurrenceSpec? toRecurrenceSpec(DateTime anchorDate) {
    final anchor = dateOnly(anchorDate);
    switch (preset) {
      case TaskRepeatPreset.none:
        return null;
      case TaskRepeatPreset.daily:
        return RecurrenceSpec.daily();
      case TaskRepeatPreset.weekly:
        return RecurrenceSpec.weekly(
          byWeekdays: <RecurrenceWeekday>{
            RecurrenceWeekday.fromDateTimeWeekday(anchor.weekday),
          },
        );
      case TaskRepeatPreset.weekdays:
        return RecurrenceSpec.weekdays(kMondayToFriday);
      case TaskRepeatPreset.chosenWeekdays:
        final days = weekdays.isEmpty
            ? <RecurrenceWeekday>{
                RecurrenceWeekday.fromDateTimeWeekday(anchor.weekday),
              }
            : weekdays;
        return RecurrenceSpec.weekdays(days);
      case TaskRepeatPreset.custom:
        final until = endType == CustomRepeatEndType.onDate ? endDate : null;
        final count = endType == CustomRepeatEndType.afterCount
            ? endCount
            : null;
        switch (frequency) {
          case RecurrenceFrequency.daily:
            return RecurrenceSpec.daily(
              interval: interval,
              until: until,
              count: count,
            );
          case RecurrenceFrequency.weekly:
            final days = weekdays.isEmpty
                ? <RecurrenceWeekday>{
                    RecurrenceWeekday.fromDateTimeWeekday(anchor.weekday),
                  }
                : weekdays;
            return RecurrenceSpec.weekly(
              interval: interval,
              byWeekdays: days,
              until: until,
              count: count,
            );
          case RecurrenceFrequency.monthly:
            return RecurrenceSpec.monthly(
              dayOfMonth: monthlyDay,
              interval: interval,
              until: until,
              count: count,
            );
        }
    }
  }

  /// Calm, human-readable summary shown in the Create/Edit Task Repeat row,
  /// Custom Repeat preview pill, and Edit Scope subtitle.
  String summary(DateTime anchorDate) {
    switch (preset) {
      case TaskRepeatPreset.none:
        return 'Does not repeat';
      case TaskRepeatPreset.daily:
        return 'Daily';
      case TaskRepeatPreset.weekly:
        return 'Weekly · Every ${weekdayFullName(anchorDate.weekday)}';
      case TaskRepeatPreset.weekdays:
        return 'Mon \u2013 Fri';
      case TaskRepeatPreset.chosenWeekdays:
        final ordered = _sortedWeekdays(weekdays, anchorDate);
        if (_isMondayToFriday(ordered)) return 'Mon \u2013 Fri';
        return formatWeekdayList(ordered);
      case TaskRepeatPreset.custom:
        return _customSummary(anchorDate);
    }
  }

  /// Human-readable repeat badge copy shown in Task Detail
  /// (e.g. `"Daily"`, `"Mon – Fri"`, `"Every Mon, Wed, Fri"`,
  /// `"Every Monday"`).
  String detailSummary(DateTime anchorDate) {
    switch (preset) {
      case TaskRepeatPreset.none:
        return '';
      case TaskRepeatPreset.daily:
        return 'Daily';
      case TaskRepeatPreset.weekly:
        return 'Every ${weekdayFullName(anchorDate.weekday)}';
      case TaskRepeatPreset.weekdays:
        return 'Mon \u2013 Fri';
      case TaskRepeatPreset.chosenWeekdays:
        final ordered = _sortedWeekdays(weekdays, anchorDate);
        if (_isMondayToFriday(ordered)) return 'Mon \u2013 Fri';
        return 'Every ${formatWeekdayList(ordered)}';
      case TaskRepeatPreset.custom:
        return _customSummary(anchorDate);
    }
  }

  /// Shorter phrasing used inside sentences such as
  /// `"“Work” repeats Mon – Fri."`.
  String sentenceSummary(DateTime anchorDate) {
    switch (preset) {
      case TaskRepeatPreset.none:
        return 'does not repeat';
      case TaskRepeatPreset.daily:
        return 'daily';
      case TaskRepeatPreset.weekly:
        return 'every ${weekdayFullName(anchorDate.weekday)}';
      case TaskRepeatPreset.weekdays:
        return 'Mon \u2013 Fri';
      case TaskRepeatPreset.chosenWeekdays:
        final ordered = _sortedWeekdays(weekdays, anchorDate);
        if (_isMondayToFriday(ordered)) return 'Mon \u2013 Fri';
        return formatWeekdayList(ordered);
      case TaskRepeatPreset.custom:
        return _customSummary(anchorDate);
    }
  }

  String _customSummary(DateTime anchorDate) {
    final base = switch (frequency) {
      RecurrenceFrequency.daily =>
        interval == 1 ? 'Every day' : 'Every $interval days',
      RecurrenceFrequency.weekly => () {
        final unit = interval == 1 ? 'Every week' : 'Every $interval weeks';
        final ordered = _sortedWeekdays(weekdays, anchorDate);
        if (ordered.isEmpty) return unit;
        return '$unit on ${formatWeekdayList(ordered, joinLastWithAnd: true)}';
      }(),
      RecurrenceFrequency.monthly => () {
        final unit = interval == 1 ? 'Every month' : 'Every $interval months';
        return '$unit on day $monthlyDay';
      }(),
    };

    switch (endType) {
      case CustomRepeatEndType.never:
        return base;
      case CustomRepeatEndType.onDate:
        if (endDate == null) return base;
        return '$base \u00b7 until ${formatShortDate(endDate!)}';
      case CustomRepeatEndType.afterCount:
        final times = endCount == 1 ? '1 time' : '$endCount times';
        return '$base \u00b7 $times';
    }
  }

  TaskRepeatConfig copyWith({
    TaskRepeatPreset? preset,
    RecurrenceFrequency? frequency,
    int? interval,
    Set<RecurrenceWeekday>? weekdays,
    int? monthlyDay,
    CustomRepeatEndType? endType,
    DateTime? endDate,
    bool clearEndDate = false,
    int? endCount,
  }) {
    return TaskRepeatConfig(
      preset: preset ?? this.preset,
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      weekdays: weekdays ?? this.weekdays,
      monthlyDay: monthlyDay ?? this.monthlyDay,
      endType: endType ?? this.endType,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      endCount: endCount ?? this.endCount,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskRepeatConfig &&
          preset == other.preset &&
          frequency == other.frequency &&
          interval == other.interval &&
          weekdays.length == other.weekdays.length &&
          weekdays.containsAll(other.weekdays) &&
          monthlyDay == other.monthlyDay &&
          endType == other.endType &&
          endDate == other.endDate &&
          endCount == other.endCount;

  @override
  int get hashCode {
    final sorted = weekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    return Object.hash(
      preset,
      frequency,
      interval,
      Object.hashAll(sorted),
      monthlyDay,
      endType,
      endDate,
      endCount,
    );
  }
}

List<RecurrenceWeekday> _sortedWeekdays(
  Set<RecurrenceWeekday> days,
  DateTime anchorDate,
) {
  final effective = days.isEmpty
      ? <RecurrenceWeekday>{
          RecurrenceWeekday.fromDateTimeWeekday(anchorDate.weekday),
        }
      : days;
  return effective.toList()
    ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
}

bool _isMondayToFriday(List<RecurrenceWeekday> ordered) {
  return ordered.length == kMondayToFriday.length &&
      ordered.every(kMondayToFriday.contains);
}

/// Full English weekday name (`DateTime.monday`..`DateTime.sunday`).
String weekdayFullName(int weekday) {
  return switch (weekday) {
    DateTime.monday => 'Monday',
    DateTime.tuesday => 'Tuesday',
    DateTime.wednesday => 'Wednesday',
    DateTime.thursday => 'Thursday',
    DateTime.friday => 'Friday',
    DateTime.saturday => 'Saturday',
    DateTime.sunday => 'Sunday',
    _ => 'Monday',
  };
}

/// Three-letter English weekday name (`Mon`..`Sun`).
String weekdayShortName(int weekday) {
  return switch (weekday) {
    DateTime.monday => 'Mon',
    DateTime.tuesday => 'Tue',
    DateTime.wednesday => 'Wed',
    DateTime.thursday => 'Thu',
    DateTime.friday => 'Fri',
    DateTime.saturday => 'Sat',
    DateTime.sunday => 'Sun',
    _ => 'Mon',
  };
}

/// Single-letter weekday label (`M`, `T`, `W`, `T`, `F`, `S`, `S`).
String weekdayInitial(RecurrenceWeekday day) {
  return switch (day) {
    RecurrenceWeekday.monday => 'M',
    RecurrenceWeekday.tuesday => 'T',
    RecurrenceWeekday.wednesday => 'W',
    RecurrenceWeekday.thursday => 'T',
    RecurrenceWeekday.friday => 'F',
    RecurrenceWeekday.saturday => 'S',
    RecurrenceWeekday.sunday => 'S',
  };
}

/// Three-letter English month name (`Jan`..`Dec`).
String monthShortName(int month) {
  const names = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return names[(month - 1).clamp(0, 11)];
}

/// Formats e.g. `"Tue, 9 Dec 2026"` matching Figma's Date field.
String formatFormDate(DateTime date) {
  final d = dateOnly(date);
  return '${weekdayShortName(d.weekday)}, ${d.day} '
      '${monthShortName(d.month)} ${d.year}';
}

/// Formats e.g. `"Wed, 10 Dec"` matching Figma's Midnight & Scope subtitles.
String formatWeekdayDayMonth(DateTime date) {
  final d = dateOnly(date);
  return '${weekdayShortName(d.weekday)}, ${d.day} ${monthShortName(d.month)}';
}

/// Formats e.g. `"31 Mar 2027"` matching Figma's Custom Repeat "On a date"
/// value.
String formatShortDate(DateTime date) {
  final d = dateOnly(date);
  return '${d.day} ${monthShortName(d.month)} ${d.year}';
}

/// Formats a sorted list of weekdays (`"Mon, Wed, Fri"` or `"Tue and Thu"`).
String formatWeekdayList(
  List<RecurrenceWeekday> ordered, {
  bool joinLastWithAnd = false,
}) {
  final names = ordered
      .map((d) => weekdayShortName(d.dateTimeWeekday))
      .toList();
  if (names.isEmpty) return '';
  if (names.length == 1) return names.first;
  if (joinLastWithAnd && names.length == 2) {
    return '${names[0]} and ${names[1]}';
  }
  return names.join(', ');
}
