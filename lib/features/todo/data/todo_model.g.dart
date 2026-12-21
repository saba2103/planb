// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'todo_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TodoModel _$TodoModelFromJson(Map<String, dynamic> json) => _TodoModel(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  title: json['title'] as String,
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  updatedAt: const UtcDateTimeConverter().fromJson(
    json['updated_at'] as String,
  ),
  doneAt: const NullableUtcDateTimeConverter().fromJson(
    json['done_at'] as String?,
  ),
  sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
  whenSlot: $enumDecodeNullable(_$TodoWhenSlotEnumMap, json['when_slot']),
  deletedAt: const NullableUtcDateTimeConverter().fromJson(
    json['deleted_at'] as String?,
  ),
);

Map<String, dynamic> _$TodoModelToJson(
  _TodoModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'title': instance.title,
  'date': const DateOnlyConverter().toJson(instance.date),
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'done_at': const NullableUtcDateTimeConverter().toJson(instance.doneAt),
  'sort_order': instance.sortOrder,
  'when_slot': _$TodoWhenSlotEnumMap[instance.whenSlot],
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$TodoWhenSlotEnumMap = {
  TodoWhenSlot.morning: 'morning',
  TodoWhenSlot.afternoon: 'afternoon',
  TodoWhenSlot.evening: 'evening',
  TodoWhenSlot.any: 'any',
};
