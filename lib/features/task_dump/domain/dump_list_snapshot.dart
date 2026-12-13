import 'package:meta/meta.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

const List<String> _shortMonths = <String>[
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

const List<String> _shortWeekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

/// Formats a calendar date as `"12 Mar"`.
String formatDumpDayMonth(DateTime date) {
  final d = dateOnly(date);
  return '${d.day} ${_shortMonths[d.month - 1]}';
}

/// Formats a calendar date as `"Thu, 11 Dec"`.
String formatDumpShortWeekdayDate(DateTime date) {
  final d = dateOnly(date);
  return '${_shortWeekdays[d.weekday - 1]}, '
      '${d.day} ${_shortMonths[d.month - 1]}';
}

/// Formats the calm metadata line under an active dump task.
///
/// - Newly captured voice items (< 90s old): `"Added just now · by voice"`.
/// - Older voice items: `"Added on 12 Mar · by voice"`.
/// - Typed items: `"Added on 12 Mar"`.
String formatDumpAddedSubtitle(
  DumpTaskModel item, {
  required DateTime nowUtc,
  String timeZone = DayPolicy.defaultTimeZone,
}) {
  final elapsed = nowUtc.toUtc().difference(item.createdAt.toUtc());
  if (item.source == DumpTaskSource.voice &&
      !elapsed.isNegative &&
      elapsed.inSeconds < 90) {
    return 'Added just now · by voice';
  }
  final localDate = dateOnly(
    DayPolicy(timeZone: timeZone).toZoned(item.createdAt),
  );
  final datePart = 'Added on ${formatDumpDayMonth(localDate)}';
  if (item.source == DumpTaskSource.voice) {
    return '$datePart · by voice';
  }
  return datePart;
}

/// A cleared dump task paired with the scheduled task or repeating series it
/// became (if that task/series still exists).
@immutable
class ClearedDumpEntry {
  const ClearedDumpEntry({
    required this.dumpTask,
    this.linkedTask,
    this.linkedSeries,
  });

  final DumpTaskModel dumpTask;
  final TaskModel? linkedTask;
  final TaskSeriesModel? linkedSeries;

  /// Target ID suitable for navigating to `/task/:id` when the linked task or
  /// series still exists.
  String? get linkedTargetId => linkedTask?.id ?? linkedSeries?.id;

  /// Target occurrence date query param for `/task/:id?date=YYYY-MM-DD`.
  DateTime? get linkedOccurrenceDate =>
      linkedTask?.date ?? linkedSeries?.startsOn;

  bool get hasLiveLink => linkedTargetId != null;

  /// Human-readable summary of what this dump task became (matching Figma
  /// `Cleared` frame `2182:73289`).
  String scheduleSummary({
    RecurrenceEngine? recurrenceEngine,
    String timeZone = DayPolicy.defaultTimeZone,
  }) {
    final task = linkedTask;
    if (task != null) {
      final dateLabel = formatDumpShortWeekdayDate(task.date);
      final startMin = task.startMinute;
      if (startMin != null) {
        final displayMin = startMin < 0 ? minutesPerDay + startMin : startMin;
        return 'Scheduled for $dateLabel · ${formatMinuteOfDay(displayMin)}';
      }
      return 'Scheduled for $dateLabel';
    }

    final series = linkedSeries;
    if (series != null) {
      String repeatLabel;
      if (recurrenceEngine != null) {
        final config = TaskRepeatConfig.fromSeries(series, recurrenceEngine);
        repeatLabel = config.detailSummary(series.startsOn);
      } else {
        repeatLabel = 'from ${formatDumpShortWeekdayDate(series.startsOn)}';
      }
      final startMin = series.startMinute;
      if (startMin != null) {
        final displayMin = startMin < 0 ? minutesPerDay + startMin : startMin;
        return 'Scheduled · $repeatLabel · ${formatMinuteOfDay(displayMin)}';
      }
      return 'Scheduled · $repeatLabel';
    }

    final clearedAt = dumpTask.clearedAt ?? dumpTask.updatedAt;
    final clearedLocal = dateOnly(
      DayPolicy(timeZone: timeZone).toZoned(clearedAt),
    );
    return 'Cleared on ${formatDumpDayMonth(clearedLocal)}';
  }
}

/// Pure-Dart view model for the Task Dump screen.
///
/// Separates active dump tasks (`cleared_at IS NULL`) from cleared dump tasks
/// (`cleared_at IS NOT NULL`) so cleared items are never deleted and always
/// remain linked and countable.
@immutable
class DumpListSnapshot {
  const DumpListSnapshot({
    required this.activeItems,
    required this.clearedItems,
  });

  factory DumpListSnapshot.fromModels({
    required List<DumpTaskModel> dumpTasks,
    Map<String, TaskModel> tasksById = const <String, TaskModel>{},
    Map<String, TaskSeriesModel> seriesById = const <String, TaskSeriesModel>{},
  }) {
    final active = <DumpTaskModel>[];
    final cleared = <DumpTaskModel>[];

    for (final item in dumpTasks) {
      if (item.isDeleted) continue;
      if (item.isCleared) {
        cleared.add(item);
      } else {
        active.add(item);
      }
    }

    active.sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      if (orderCmp != 0) return orderCmp;
      return b.createdAt.compareTo(a.createdAt);
    });

    cleared.sort((a, b) {
      final aCleared = a.clearedAt ?? a.updatedAt;
      final bCleared = b.clearedAt ?? b.updatedAt;
      final clearedCmp = bCleared.compareTo(aCleared);
      if (clearedCmp != 0) return clearedCmp;
      return b.createdAt.compareTo(a.createdAt);
    });

    final clearedEntries = cleared
        .map((item) {
          final linkedTask = item.clearedTaskId != null
              ? tasksById[item.clearedTaskId!]
              : null;
          final linkedSeries = item.clearedSeriesId != null
              ? seriesById[item.clearedSeriesId!]
              : null;
          return ClearedDumpEntry(
            dumpTask: item,
            linkedTask: (linkedTask != null && !linkedTask.isDeleted)
                ? linkedTask
                : null,
            linkedSeries: (linkedSeries != null && !linkedSeries.isDeleted)
                ? linkedSeries
                : null,
          );
        })
        .toList(growable: false);

    return DumpListSnapshot(
      activeItems: List<DumpTaskModel>.unmodifiable(active),
      clearedItems: List<ClearedDumpEntry>.unmodifiable(clearedEntries),
    );
  }

  static const DumpListSnapshot empty = DumpListSnapshot(
    activeItems: <DumpTaskModel>[],
    clearedItems: <ClearedDumpEntry>[],
  );

  final List<DumpTaskModel> activeItems;
  final List<ClearedDumpEntry> clearedItems;

  int get activeCount => activeItems.length;
  int get clearedCount => clearedItems.length;
  bool get isActiveEmpty => activeItems.isEmpty;
  bool get hasCleared => clearedItems.isNotEmpty;
  bool get isCompletelyEmpty => activeItems.isEmpty && clearedItems.isEmpty;
}
