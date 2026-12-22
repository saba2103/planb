import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Resolved occurrence of a one-off or repeating task for UI and domain maths.
///
/// Wall-clock storage rules:
/// - [date] is normalized to a UTC date-only value (`DateTime.utc(y, m, d)`).
/// - [startMinute] is nullable minutes after local midnight on [date]
///   (`-1439..1439`). A negative value means the task starts the evening before
///   and crosses midnight onto [date], where its entire duration counts.
/// - [durationMin] is always positive (`> 0`).
@immutable
class DayTask {
  DayTask({
    required this.id,
    required this.title,
    required this.kind,
    required DateTime date,
    required this.durationMin,
    this.label,
    this.startMinute,
    this.seriesId,
    DateTime? occurrenceDate,
    this.remindOffsetMin,
    this.isException = false,
    this.isSleep = false,
  }) : assert(durationMin > 0, 'durationMin must be positive'),
       assert(
         startMinute == null || (startMinute >= -1439 && startMinute <= 1439),
         'startMinute must be in -1439..1439 when set',
       ),
       date = dateOnly(date),
       occurrenceDate = occurrenceDate == null
           ? null
           : dateOnly(occurrenceDate);

  /// Creates a [DayTask] from a persisted one-off or exception [TaskModel].
  factory DayTask.fromTaskModel(TaskModel task, {LabelModel? label}) {
    return DayTask(
      id: task.id,
      title: task.title,
      label: label,
      kind: task.kind,
      date: task.date,
      startMinute: task.startMinute,
      durationMin: task.durationMin,
      seriesId: task.seriesId,
      occurrenceDate: task.occurrenceDate,
      remindOffsetMin: task.remindOffsetMin,
      isException: task.isSeriesException,
      isSleep: task.isSleep,
    );
  }

  /// Creates a virtual [DayTask] occurrence expanded from a [TaskSeriesModel]
  /// on [occurrenceDate].
  factory DayTask.fromSeriesOccurrence(
    TaskSeriesModel series,
    DateTime occurrenceDate, {
    LabelModel? label,
  }) {
    final normalizedDate = dateOnly(occurrenceDate);
    return DayTask(
      id: virtualOccurrenceId(series.id, normalizedDate),
      title: series.title,
      label: label,
      kind: series.kind,
      date: normalizedDate,
      startMinute: series.startMinute,
      durationMin: series.durationMin,
      seriesId: series.id,
      occurrenceDate: normalizedDate,
      remindOffsetMin: series.remindOffsetMin,
      isSleep: series.isSleep,
    );
  }

  /// Deterministic synthetic ID for an unedited virtual occurrence of
  /// [seriesId] on [occurrenceDate].
  static String virtualOccurrenceId(String seriesId, DateTime occurrenceDate) =>
      '${seriesId}_${formatIsoDate(dateOnly(occurrenceDate))}';

  /// Normalizes a candidate ([date], [startMinute], [durationMin]) according to
  /// PlanB's midnight-crossing rule: if a timed task starting on [date]
  /// (`startMinute >= 0`) extends past midnight
  /// (`startMinute + durationMin > 1440`), shifts [date] forward by one day
  /// and stores a negative [startMinute] (`startMinute - 1440`) so the whole
  /// task counts on the day it ends.
  static ({DateTime date, int? startMinute}) normalizeMidnightCrossing({
    required DateTime date,
    required int? startMinute,
    required int durationMin,
  }) {
    final baseDate = dateOnly(date);
    if (startMinute == null) {
      return (date: baseDate, startMinute: null);
    }
    if (startMinute >= 0 && startMinute + durationMin > minutesPerDay) {
      return (
        date: addDays(baseDate, 1),
        startMinute: startMinute - minutesPerDay,
      );
    }
    return (date: baseDate, startMinute: startMinute);
  }

  final String id;
  final String title;
  final LabelModel? label;
  final TaskKind kind;
  final DateTime date;
  final int? startMinute;
  final int durationMin;
  final String? seriesId;
  final DateTime? occurrenceDate;
  final int? remindOffsetMin;
  final bool isException;

  /// Whether this is the user's sleep task, flagged by onboarding (P15, Q37).
  /// Use `sleepTasks` for detection: it also covers users onboarded earlier.
  final bool isSleep;

  /// Whether this task has a scheduled start time.
  bool get isTimed => startMinute != null;

  /// Whether this task has no start time ("Anytime today").
  bool get isUntimed => startMinute == null;

  /// Whether this task belongs to a repeating series.
  bool get isRepeating => seriesId != null;

  /// End offset in minutes relative to [date]'s local midnight, or `null` when
  /// untimed.
  int? get endMinute => startMinute == null ? null : startMinute! + durationMin;

  /// Whether this task crosses midnight (either stored on its end day with a
  /// negative [startMinute], or extending past `1440` minutes on [date]).
  bool get crossesMidnight =>
      startMinute != null &&
      (startMinute! < 0 || startMinute! + durationMin > minutesPerDay);

  /// Wall-clock start [DateTime], or `null` when untimed.
  ///
  /// For a midnight-crossing task stored on its end day (e.g. `2026-12-14`,
  /// `startMinute: -60`), returns `DateTime(2026, 12, 13, 23, 0)`.
  DateTime? get startDateTime =>
      startMinute == null ? null : wallClockDateTime(date, startMinute!);

  /// Wall-clock end [DateTime], or `null` when untimed.
  DateTime? get endDateTime =>
      startMinute == null ? null : wallClockDateTime(date, endMinute!);

  DayTask copyWith({
    String? id,
    String? title,
    LabelModel? label,
    bool clearLabel = false,
    TaskKind? kind,
    DateTime? date,
    int? startMinute,
    bool clearStartMinute = false,
    int? durationMin,
    String? seriesId,
    bool clearSeriesId = false,
    DateTime? occurrenceDate,
    bool clearOccurrenceDate = false,
    int? remindOffsetMin,
    bool clearRemindOffsetMin = false,
    bool? isException,
    bool? isSleep,
  }) {
    return DayTask(
      id: id ?? this.id,
      title: title ?? this.title,
      label: clearLabel ? null : (label ?? this.label),
      kind: kind ?? this.kind,
      date: date ?? this.date,
      startMinute: clearStartMinute ? null : (startMinute ?? this.startMinute),
      durationMin: durationMin ?? this.durationMin,
      seriesId: clearSeriesId ? null : (seriesId ?? this.seriesId),
      occurrenceDate: clearOccurrenceDate
          ? null
          : (occurrenceDate ?? this.occurrenceDate),
      remindOffsetMin: clearRemindOffsetMin
          ? null
          : (remindOffsetMin ?? this.remindOffsetMin),
      isException: isException ?? this.isException,
      isSleep: isSleep ?? this.isSleep,
    );
  }

  /// Deterministic ordering for lists of [DayTask]:
  /// date ascending, timed before untimed, startMinute ascending,
  /// durationMin ascending, title ascending, id ascending.
  static int compare(DayTask a, DayTask b) {
    final dateCmp = a.date.compareTo(b.date);
    if (dateCmp != 0) return dateCmp;
    if (a.isTimed != b.isTimed) return a.isTimed ? -1 : 1;
    if (a.startMinute != null && b.startMinute != null) {
      final startCmp = a.startMinute!.compareTo(b.startMinute!);
      if (startCmp != 0) return startCmp;
    }
    final durCmp = a.durationMin.compareTo(b.durationMin);
    if (durCmp != 0) return durCmp;
    final titleCmp = a.title.compareTo(b.title);
    if (titleCmp != 0) return titleCmp;
    return a.id.compareTo(b.id);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayTask &&
          id == other.id &&
          title == other.title &&
          label == other.label &&
          kind == other.kind &&
          date == other.date &&
          startMinute == other.startMinute &&
          durationMin == other.durationMin &&
          seriesId == other.seriesId &&
          occurrenceDate == other.occurrenceDate &&
          remindOffsetMin == other.remindOffsetMin &&
          isException == other.isException &&
          isSleep == other.isSleep;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    label,
    kind,
    date,
    startMinute,
    durationMin,
    seriesId,
    occurrenceDate,
    remindOffsetMin,
    isException,
    isSleep,
  );

  @override
  String toString() =>
      'DayTask(id: $id, title: $title, kind: ${kind.name}, '
      'date: ${formatIsoDate(date)}, startMinute: $startMinute, '
      'durationMin: $durationMin, seriesId: $seriesId)';
}
