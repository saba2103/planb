import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

part 'task_model.freezed.dart';
part 'task_model.g.dart';

/// Database record for `public.tasks`.
///
/// Stores both one-off tasks ([seriesId] and [occurrenceDate] both `null`) and
/// single-occurrence edits or cancellations of a repeating `TaskSeriesModel`
/// ([seriesId] and [occurrenceDate] both non-null).
///
/// Completion is never stored; it is calculated from [date], [startMinute],
/// and [durationMin] against the injected clock.
@freezed
abstract class TaskModel with _$TaskModel {
  const factory TaskModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String title,
    required TaskKind kind,
    @DateOnlyConverter() required DateTime date,
    @JsonKey(name: 'duration_min') required int durationMin,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'label_id') String? labelId,
    @JsonKey(name: 'start_minute') int? startMinute,
    @JsonKey(name: 'remind_offset_min') int? remindOffsetMin,
    @JsonKey(name: 'series_id') String? seriesId,
    @JsonKey(name: 'occurrence_date')
    @NullableDateOnlyConverter()
    DateTime? occurrenceDate,
    @JsonKey(name: 'is_cancelled')
    @SqlBoolConverter()
    @Default(false)
    bool isCancelled,

    /// Marks the sleep task (P15, Q37), e.g. after turning the onboarding
    /// sleep repeat off. `null` in the database reads as `false`.
    @JsonKey(name: 'is_sleep') @SqlBoolConverter() @Default(false) bool isSleep,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _TaskModel;

  const TaskModel._();

  factory TaskModel.fromJson(Map<String, Object?> json) =>
      _$TaskModelFromJson(json);

  bool get isUntimed => startMinute == null;

  bool get crossesMidnight => startMinute != null && startMinute! < 0;

  bool get isSeriesException => seriesId != null && occurrenceDate != null;

  bool get isDeleted => deletedAt != null;
}
