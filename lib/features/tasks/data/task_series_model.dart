import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

part 'task_series_model.freezed.dart';
part 'task_series_model.g.dart';

/// Database record for `public.task_series`.
///
/// Represents a repeating task rule expanded on-device via `RecurrenceEngine`.
/// [startMinute] is minutes after local midnight (`-1439..1439`), negative
/// when a task starts the evening before and crosses midnight.
@freezed
abstract class TaskSeriesModel with _$TaskSeriesModel {
  const factory TaskSeriesModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String title,
    required TaskKind kind,
    @JsonKey(name: 'duration_min') required int durationMin,
    required String rrule,
    @JsonKey(name: 'starts_on') @DateOnlyConverter() required DateTime startsOn,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'label_id') String? labelId,
    @JsonKey(name: 'start_minute') int? startMinute,
    @JsonKey(name: 'ends_on') @NullableDateOnlyConverter() DateTime? endsOn,
    @JsonKey(name: 'remind_offset_min') int? remindOffsetMin,

    /// Marks the sleep task onboarding created (P15, Q37). Survives renames,
    /// retimes and splits; `null` in the database reads as `false`.
    @JsonKey(name: 'is_sleep') @SqlBoolConverter() @Default(false) bool isSleep,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _TaskSeriesModel;

  const TaskSeriesModel._();

  factory TaskSeriesModel.fromJson(Map<String, Object?> json) =>
      _$TaskSeriesModelFromJson(json);

  bool get isUntimed => startMinute == null;

  bool get crossesMidnight => startMinute != null && startMinute! < 0;

  bool get isDeleted => deletedAt != null;
}
