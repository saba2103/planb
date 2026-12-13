import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

/// Canonical PlanB display version matching `pubspec.yaml` (`1.0.0+1`).
const String kPlanBAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);

/// Pure-Dart summary of the signed-in user's profile shown in Settings and
/// TitleBars.
@immutable
class SettingsProfileSummary {
  const SettingsProfileSummary({
    required this.displayName,
    required this.providerLabel,
    required this.initial,
    this.email,
  });

  factory SettingsProfileSummary.fromSources({
    required ProfileModel? profile,
    required AuthUser? authUser,
  }) {
    final profileName = profile?.displayName?.trim();
    final authName = authUser?.displayName?.trim();
    final email = authUser?.email?.trim();

    final displayName = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (authName != null && authName.isNotEmpty)
        ? authName
        : (email != null && email.isNotEmpty)
        ? email.split('@').first
        : 'Plan B';

    final initialSource = displayName.trim().isNotEmpty
        ? displayName.trim()
        : (email != null && email.isNotEmpty)
        ? email
        : 'P';

    return SettingsProfileSummary(
      displayName: displayName,
      email: (email != null && email.isNotEmpty) ? email : null,
      providerLabel: authUser?.signInProviderLabel ?? 'Signed in',
      initial: initialSource.substring(0, 1).toUpperCase(),
    );
  }

  final String displayName;
  final String? email;
  final String providerLabel;
  final String initial;

  @override
  bool operator ==(Object other) {
    return other is SettingsProfileSummary &&
        other.displayName == displayName &&
        other.email == email &&
        other.providerLabel == providerLabel &&
        other.initial == initial;
  }

  @override
  int get hashCode => Object.hash(displayName, email, providerLabel, initial);
}

/// Active label paired with its live task/series usage count.
@immutable
class LabelWithCount {
  const LabelWithCount({required this.label, required this.taskCount});

  final LabelModel label;
  final int taskCount;

  String get usageSubtitle => taskCount == 1 ? '1 task' : '$taskCount tasks';

  @override
  bool operator ==(Object other) {
    return other is LabelWithCount &&
        other.label == label &&
        other.taskCount == taskCount;
  }

  @override
  int get hashCode => Object.hash(label, taskCount);
}

/// Validates a new or renamed label against empty values and case-insensitive
/// duplicates (matching Postgres `labels_user_name_active_uidx`).
String? validateLabelName(
  String rawName,
  List<LabelModel> existingLabels, {
  String? excludeLabelId,
}) {
  final trimmed = rawName.trim();
  if (trimmed.isEmpty) {
    return 'Give this label a name.';
  }
  final lower = trimmed.toLowerCase();
  final duplicate = existingLabels.any(
    (item) =>
        !item.isDeleted &&
        item.id != excludeLabelId &&
        item.name.trim().toLowerCase() == lower,
  );
  if (duplicate) {
    return 'You already have a label named "$trimmed".';
  }
  return null;
}

/// Pure-Dart presentation model for one repeating Fixed routine series in
/// Settings -> Daily Routine.
@immutable
class RoutineSeriesItem {
  const RoutineSeriesItem({
    required this.series,
    required this.timeAndRepeatSubtitle,
    required this.crossesMidnight,
    this.label,
  });

  final TaskSeriesModel series;
  final LabelModel? label;
  final String timeAndRepeatSubtitle;
  final bool crossesMidnight;

  @override
  bool operator ==(Object other) {
    return other is RoutineSeriesItem &&
        other.series == series &&
        other.label == label &&
        other.timeAndRepeatSubtitle == timeAndRepeatSubtitle &&
        other.crossesMidnight == crossesMidnight;
  }

  @override
  int get hashCode =>
      Object.hash(series, label, timeAndRepeatSubtitle, crossesMidnight);
}

/// Pure-Dart snapshot for Settings -> Daily Routine (and the routine summary
/// subtitle on the main Settings screen).
@immutable
class RoutineOverviewSnapshot {
  const RoutineOverviewSnapshot({
    required this.items,
    required this.weekdayFixedMin,
  });

  const RoutineOverviewSnapshot.empty()
    : items = const <RoutineSeriesItem>[],
      weekdayFixedMin = 0;

  final List<RoutineSeriesItem> items;
  final int weekdayFixedMin;

  bool get isEmpty => items.isEmpty;

  /// Formatted total for the `"Routine per weekday"` summary card, e.g.
  /// `"19h 30m Fixed"` or `"0h Fixed"`.
  String get formattedWeekdayFixed =>
      '${formatDurationLower(weekdayFixedMin)} Fixed';

  /// Compact subtitle for the `"Daily routine"` row in Settings.
  String get settingsSubtitle {
    if (items.isEmpty) {
      return 'No repeating Fixed tasks yet';
    }
    final titles = items.take(4).map((item) => item.series.title).toList();
    if (items.length > 4) {
      return '${titles.join(', ')} +${items.length - 4}';
    }
    return titles.join(', ');
  }

  @override
  bool operator ==(Object other) {
    return other is RoutineOverviewSnapshot &&
        other.weekdayFixedMin == weekdayFixedMin &&
        _listEquals(other.items, items);
  }

  @override
  int get hashCode => Object.hash(Object.hashAll(items), weekdayFixedMin);
}

/// Builds [RoutineOverviewSnapshot] from active `task_series` and `labels`.
///
/// Filters to active repeating [TaskKind.fixed] series whose `endsOn` is either
/// null or on/after [today], sorts chronologically (midnight-crossing sleep
/// first, then ascending start time, then untimed), and calculates total Fixed
/// routine minutes on a representative upcoming weekday via [recurrenceEngine]
/// and [DayBudget].
RoutineOverviewSnapshot buildRoutineOverviewSnapshot({
  required List<TaskSeriesModel> seriesList,
  required List<LabelModel> labels,
  required DateTime today,
  required RecurrenceEngine recurrenceEngine,
}) {
  final normalizedToday = dateOnly(today);
  final labelsById = <String, LabelModel>{
    for (final label in labels)
      if (!label.isDeleted) label.id: label,
  };

  final activeFixed =
      seriesList
          .where(
            (series) =>
                !series.isDeleted &&
                series.kind == TaskKind.fixed &&
                (series.endsOn == null ||
                    !series.endsOn!.isBefore(normalizedToday)),
          )
          .toList()
        ..sort((a, b) {
          final aStart = a.startMinute ?? 100000;
          final bStart = b.startMinute ?? 100000;
          final startCmp = aStart.compareTo(bStart);
          if (startCmp != 0) return startCmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });

  final items = activeFixed
      .map((series) {
        final label = series.labelId == null
            ? null
            : labelsById[series.labelId!];
        final crossesMidnight =
            series.startMinute != null && series.startMinute! < 0;
        final parts = <String>[];
        if (series.startMinute != null) {
          parts.add(
            formatTimeRange(
              series.startMinute!,
              series.startMinute! + series.durationMin,
            ),
          );
        } else {
          parts.add('Anytime');
        }
        parts.add(formatDurationLower(series.durationMin));
        final repeatConfig = TaskRepeatConfig.fromSeries(
          series,
          recurrenceEngine,
        );
        parts.add(repeatConfig.detailSummary(series.startsOn));
        return RoutineSeriesItem(
          series: series,
          label: label,
          timeAndRepeatSubtitle: parts.join(' \u00B7 '),
          crossesMidnight: crossesMidnight,
        );
      })
      .toList(growable: false);

  // Pick a representative weekday (Monday..Friday) on or after `today` to
  // compute "Routine per weekday" using P04's RecurrenceEngine + DayBudget.
  final sampleWeekday = _nextWeekdayOnOrAfter(normalizedToday);
  final weekdayTasks = <DayTask>[];
  for (final series in activeFixed) {
    final occurrences = recurrenceEngine.expandSeries(
      series,
      from: sampleWeekday,
      to: sampleWeekday,
      labelsById: labelsById,
    );
    weekdayTasks.addAll(occurrences);
  }
  final budget = DayBudget.compute(date: sampleWeekday, tasks: weekdayTasks);

  return RoutineOverviewSnapshot(
    items: items,
    weekdayFixedMin: budget.fixedMin,
  );
}

DateTime _nextWeekdayOnOrAfter(DateTime day) {
  var cursor = dateOnly(day);
  while (cursor.weekday == DateTime.saturday ||
      cursor.weekday == DateTime.sunday) {
    cursor = addDays(cursor, 1);
  }
  return cursor;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
