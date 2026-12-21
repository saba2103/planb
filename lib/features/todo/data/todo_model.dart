import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';

part 'todo_model.freezed.dart';
part 'todo_model.g.dart';

/// Database record for `public.todos`.
///
/// Todos are date-scoped checklist items with no duration and never count
/// against the 24-hour budget. Overdue status is calculated from [date] and
/// [doneAt] against the injected clock.
@freezed
abstract class TodoModel with _$TodoModel {
  const factory TodoModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String title,
    @DateOnlyConverter() required DateTime date,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'done_at') @NullableUtcDateTimeConverter() DateTime? doneAt,
    @JsonKey(name: 'sort_order') @Default(0) int sortOrder,
    @JsonKey(name: 'when_slot') TodoWhenSlot? whenSlot,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _TodoModel;

  const TodoModel._();

  factory TodoModel.fromJson(Map<String, Object?> json) =>
      _$TodoModelFromJson(json);

  bool get isDone => doneAt != null;

  bool get isDeleted => deletedAt != null;
}
