import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:rrule/rrule.dart';

/// [RecurrenceEngine] implementation backed by `package:rrule`.
///
/// This is the **only** file in the codebase allowed to import `package:rrule`.
class RruleRecurrenceEngine implements RecurrenceEngine {
  const RruleRecurrenceEngine();

  static const String _rrulePrefix = 'RRULE:';

  @override
  List<DateTime> expandOccurrenceDates(
    TaskSeriesModel series, {
    required DateTime from,
    required DateTime to,
  }) {
    if (series.isDeleted) return const <DateTime>[];

    final rangeStart = dateOnly(from);
    final rangeEnd = dateOnly(to);
    if (rangeEnd.isBefore(rangeStart)) return const <DateTime>[];

    final startsOn = dateOnly(series.startsOn);
    final endsOn = series.endsOn == null ? null : dateOnly(series.endsOn!);
    final effectiveEnd = (endsOn != null && endsOn.isBefore(rangeEnd))
        ? endsOn
        : rangeEnd;

    if (effectiveEnd.isBefore(startsOn) || effectiveEnd.isBefore(rangeStart)) {
      return const <DateTime>[];
    }

    final effectiveAfter = rangeStart.isBefore(startsOn)
        ? startsOn
        : rangeStart;

    final rule = _parseRule(series.rrule);
    final instances = rule.getInstances(
      start: startsOn,
      after: effectiveAfter,
      includeAfter: true,
      before: effectiveEnd,
      includeBefore: true,
    );

    return List<DateTime>.unmodifiable(instances.map(dateOnly));
  }

  @override
  List<DayTask> expandSeries(
    TaskSeriesModel series, {
    required DateTime from,
    required DateTime to,
    Iterable<TaskModel> exceptions = const <TaskModel>[],
    Map<String, LabelModel> labelsById = const <String, LabelModel>{},
  }) {
    if (series.isDeleted) return const <DayTask>[];

    final rangeStart = dateOnly(from);
    final rangeEnd = dateOnly(to);
    if (rangeEnd.isBefore(rangeStart)) return const <DayTask>[];

    final exceptionsByOccKey = <String, TaskModel>{};
    for (final exception in exceptions) {
      if (exception.isDeleted) continue;
      if (exception.seriesId != series.id || exception.occurrenceDate == null) {
        continue;
      }
      exceptionsByOccKey[formatIsoDate(dateOnly(exception.occurrenceDate!))] =
          exception;
    }

    final resolved = <DayTask>[];
    final seriesLabel = series.labelId == null
        ? null
        : labelsById[series.labelId!];

    final occurrenceDates = expandOccurrenceDates(
      series,
      from: rangeStart,
      to: rangeEnd,
    );
    for (final occDate in occurrenceDates) {
      final key = formatIsoDate(occDate);
      if (exceptionsByOccKey.containsKey(key)) {
        // Handled below: either cancelled or replaced by the edited exception.
        continue;
      }
      resolved.add(
        DayTask.fromSeriesOccurrence(series, occDate, label: seriesLabel),
      );
    }

    // Emit non-cancelled exceptions whose effective `date` falls within
    // `[rangeStart, rangeEnd]` (handles both in-place edits and occurrences
    // moved to a different date).
    for (final exception in exceptionsByOccKey.values) {
      if (exception.isCancelled) continue;
      final excDate = dateOnly(exception.date);
      if (excDate.isBefore(rangeStart) || excDate.isAfter(rangeEnd)) continue;
      final excLabel = exception.labelId == null
          ? null
          : labelsById[exception.labelId!];
      // An edited occurrence of the sleep series is still the sleep task.
      resolved.add(
        DayTask.fromTaskModel(
          exception,
          label: excLabel,
        ).copyWith(isSleep: exception.isSleep || series.isSleep),
      );
    }

    resolved.sort(DayTask.compare);
    return List<DayTask>.unmodifiable(resolved);
  }

  @override
  List<DayTask> resolveRange({
    required DateTime from,
    required DateTime to,
    required Iterable<TaskSeriesModel> seriesList,
    required Iterable<TaskModel> tasks,
    Map<String, LabelModel> labelsById = const <String, LabelModel>{},
  }) {
    final rangeStart = dateOnly(from);
    final rangeEnd = dateOnly(to);
    if (rangeEnd.isBefore(rangeStart)) return const <DayTask>[];

    final resolved = <DayTask>[];
    final exceptionsBySeriesId = <String, List<TaskModel>>{};

    for (final task in tasks) {
      if (task.isDeleted) continue;
      if (task.isSeriesException) {
        exceptionsBySeriesId
            .putIfAbsent(task.seriesId!, () => <TaskModel>[])
            .add(task);
        continue;
      }
      if (task.isCancelled) continue;
      final taskDate = dateOnly(task.date);
      if (taskDate.isBefore(rangeStart) || taskDate.isAfter(rangeEnd)) {
        continue;
      }
      final label = task.labelId == null ? null : labelsById[task.labelId!];
      resolved.add(DayTask.fromTaskModel(task, label: label));
    }

    for (final series in seriesList) {
      if (series.isDeleted) continue;
      resolved.addAll(
        expandSeries(
          series,
          from: rangeStart,
          to: rangeEnd,
          exceptions: exceptionsBySeriesId[series.id] ?? const <TaskModel>[],
          labelsById: labelsById,
        ),
      );
    }

    resolved.sort(DayTask.compare);
    return List<DayTask>.unmodifiable(resolved);
  }

  @override
  String buildRrule(RecurrenceSpec spec) {
    final sortedDays = spec.byWeekdays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));

    final rule = RecurrenceRule(
      frequency: _toPackageFrequency(spec.frequency),
      interval: spec.interval > 1 ? spec.interval : null,
      byWeekDays: sortedDays
          .map((day) => ByWeekDayEntry(day.dateTimeWeekday))
          .toList(growable: false),
      byMonthDays: spec.byMonthDay == null
          ? const <int>[]
          : <int>[spec.byMonthDay!],
      until: spec.until == null
          ? null
          : DateTime.utc(
              spec.until!.year,
              spec.until!.month,
              spec.until!.day,
              23,
              59,
              59,
            ),
      count: spec.count,
    );

    final encoded = rule.toString(
      options: const RecurrenceRuleToStringOptions(isTimeUtc: true),
    );
    return encoded.startsWith(_rrulePrefix)
        ? encoded.substring(_rrulePrefix.length)
        : encoded;
  }

  @override
  RecurrenceSpec parseRrule(String rrule) {
    final rule = _parseRule(rrule);
    final frequency = _fromPackageFrequency(rule.frequency);
    final byWeekdays = rule.byWeekDays
        .map((entry) => RecurrenceWeekday.fromDateTimeWeekday(entry.day))
        .toSet();
    final byMonthDay = rule.byMonthDays.isEmpty ? null : rule.byMonthDays.first;

    return RecurrenceSpec(
      frequency: frequency,
      interval: rule.actualInterval,
      byWeekdays: byWeekdays,
      byMonthDay: byMonthDay,
      until: rule.until == null ? null : dateOnly(rule.until!),
      count: rule.count,
    );
  }

  @override
  bool isValidRrule(String rrule) {
    try {
      parseRrule(rrule);
      return true;
    } on Object {
      return false;
    }
  }

  RecurrenceRule _parseRule(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('RRULE string cannot be empty.');
    }
    final normalized = trimmed.toUpperCase().startsWith(_rrulePrefix)
        ? trimmed
        : '$_rrulePrefix$trimmed';
    return RecurrenceRule.fromString(normalized);
  }

  Frequency _toPackageFrequency(RecurrenceFrequency frequency) {
    return switch (frequency) {
      RecurrenceFrequency.daily => Frequency.daily,
      RecurrenceFrequency.weekly => Frequency.weekly,
      RecurrenceFrequency.monthly => Frequency.monthly,
    };
  }

  RecurrenceFrequency _fromPackageFrequency(Frequency frequency) {
    if (frequency == Frequency.daily) return RecurrenceFrequency.daily;
    if (frequency == Frequency.weekly) return RecurrenceFrequency.weekly;
    if (frequency == Frequency.monthly) return RecurrenceFrequency.monthly;
    throw FormatException('Unsupported RRULE frequency: $frequency');
  }
}
