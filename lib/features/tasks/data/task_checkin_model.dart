import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';

part 'task_checkin_model.freezed.dart';
part 'task_checkin_model.g.dart';

/// Database record for `public.task_checkins`.
///
/// Stores an optional post-task check-in (`as_planned`, `skipped`, or
/// `ran_over` with `actual_duration_min > 0`) for either:
/// - a one-off task (`taskId != null`, `seriesId == null`), or
/// - a repeating series occurrence (`seriesId != null`,
///   `occurrenceDate != null`, `taskId == null`).
///
/// Tasks are still never marked done: absence of a check-in still counts as
/// completed once a task's end time passes.
@freezed
abstract class TaskCheckinModel with _$TaskCheckinModel {
  const factory TaskCheckinModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required CheckinOutcome outcome,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'task_id') String? taskId,
    @JsonKey(name: 'series_id') String? seriesId,
    @JsonKey(name: 'occurrence_date')
    @NullableDateOnlyConverter()
    DateTime? occurrenceDate,
    @JsonKey(name: 'actual_duration_min') int? actualDurationMin,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _TaskCheckinModel;

  const TaskCheckinModel._();

  factory TaskCheckinModel.fromJson(Map<String, Object?> json) =>
      _$TaskCheckinModelFromJson(json);

  bool get isDeleted => deletedAt != null;

  bool get isSeriesCheckin => seriesId != null;

  bool get isSkipped => outcome == CheckinOutcome.skipped;

  bool get countsAsCompleted => outcome.countsAsCompleted;

  /// Canonical key identifying the task occurrence this check-in belongs to.
  String get targetKey {
    if (seriesId != null && occurrenceDate != null) {
      return seriesOccurrenceKey(seriesId!, occurrenceDate!);
    }
    if (taskId != null) {
      return singleTaskKey(taskId!);
    }
    return 'checkin:$id';
  }

  /// Canonical key for a one-off task's check-in.
  static String singleTaskKey(String taskId) => 'task:$taskId';

  /// Canonical key for a repeating series occurrence's check-in.
  static String seriesOccurrenceKey(String seriesId, DateTime occurrenceDate) =>
      'series:$seriesId:${formatIsoDate(dateOnly(occurrenceDate))}';

  /// Canonical check-in lookup key for a resolved [DayTask].
  ///
  /// Both virtual series occurrences and single-occurrence exception rows key
  /// off `(seriesId, occurrenceDate ?? date)` so editing a repeating occurrence
  /// never orphans its check-in.
  static String targetKeyForDayTask(DayTask task) {
    if (task.seriesId != null) {
      return seriesOccurrenceKey(
        task.seriesId!,
        task.occurrenceDate ?? task.date,
      );
    }
    return singleTaskKey(task.id);
  }
}
