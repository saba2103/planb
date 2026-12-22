import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';

part 'dump_task_model.freezed.dart';
part 'dump_task_model.g.dart';

/// Database record for `public.dump_tasks`.
///
/// Captures typed or voice dump tasks (text only, no audio stored). When
/// converted to a scheduled task or repeating series, the dump task is marked
/// cleared via [clearedAt] and linked via [clearedTaskId] or [clearedSeriesId]
/// rather than deleted.
@freezed
abstract class DumpTaskModel with _$DumpTaskModel {
  const factory DumpTaskModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String title,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @Default(DumpTaskSource.typed) DumpTaskSource source,
    @JsonKey(name: 'sort_order') @Default(0) int sortOrder,
    @JsonKey(name: 'when_slot') DumpWhenSlot? whenSlot,
    @JsonKey(name: 'due_date') @NullableDateOnlyConverter() DateTime? dueDate,

    /// Optional duration the user gave (P15, Q38). DumpFit uses it before the
    /// history-based guess.
    @JsonKey(name: 'duration_min') int? durationMin,
    @JsonKey(name: 'cleared_at')
    @NullableUtcDateTimeConverter()
    DateTime? clearedAt,
    @JsonKey(name: 'cleared_task_id') String? clearedTaskId,
    @JsonKey(name: 'cleared_series_id') String? clearedSeriesId,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _DumpTaskModel;

  const DumpTaskModel._();

  factory DumpTaskModel.fromJson(Map<String, Object?> json) =>
      _$DumpTaskModelFromJson(json);

  bool get isCleared => clearedAt != null;

  bool get isDeleted => deletedAt != null;
}
