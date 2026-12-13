import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';

/// Pure-Dart recurrence abstraction shielding the rest of PlanB from the
/// underlying `rrule` package.
abstract interface class RecurrenceEngine {
  /// Expands raw calendar occurrence dates (UTC date-only) for [series] within
  /// the inclusive `[from, to]` date range, honouring `series.startsOn`,
  /// `series.endsOn`, and `series.rrule`.
  List<DateTime> expandOccurrenceDates(
    TaskSeriesModel series, {
    required DateTime from,
    required DateTime to,
  });

  /// Expands [series] into resolved [DayTask] occurrences for the inclusive
  /// `[from, to]` date range, applying single-occurrence edits and
  /// cancellations from [exceptions].
  List<DayTask> expandSeries(
    TaskSeriesModel series, {
    required DateTime from,
    required DateTime to,
    Iterable<TaskModel> exceptions = const <TaskModel>[],
    Map<String, LabelModel> labelsById = const <String, LabelModel>{},
  });

  /// Resolves all one-off [tasks] and repeating [seriesList] (with their
  /// exception rows in [tasks]) for the inclusive `[from, to]` date range,
  /// returning a deterministically sorted list of [DayTask]s.
  List<DayTask> resolveRange({
    required DateTime from,
    required DateTime to,
    required Iterable<TaskSeriesModel> seriesList,
    required Iterable<TaskModel> tasks,
    Map<String, LabelModel> labelsById = const <String, LabelModel>{},
  });

  /// Builds a canonical RRULE string (without the `RRULE:` prefix, e.g.
  /// `'FREQ=WEEKLY;BYDAY=MO,WE,FR'`) from [spec].
  String buildRrule(RecurrenceSpec spec);

  /// Parses an RRULE string (with or without a leading `RRULE:` prefix) into a
  /// [RecurrenceSpec].
  RecurrenceSpec parseRrule(String rrule);

  /// Returns `true` when [rrule] parses as a supported PlanB recurrence rule.
  bool isValidRrule(String rrule);
}
