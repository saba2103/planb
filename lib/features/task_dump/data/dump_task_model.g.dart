// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dump_task_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DumpTaskModel _$DumpTaskModelFromJson(Map<String, dynamic> json) =>
    _DumpTaskModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      createdAt: const UtcDateTimeConverter().fromJson(
        json['created_at'] as String,
      ),
      updatedAt: const UtcDateTimeConverter().fromJson(
        json['updated_at'] as String,
      ),
      source:
          $enumDecodeNullable(_$DumpTaskSourceEnumMap, json['source']) ??
          DumpTaskSource.typed,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      whenSlot: $enumDecodeNullable(_$DumpWhenSlotEnumMap, json['when_slot']),
      dueDate: const NullableDateOnlyConverter().fromJson(
        json['due_date'] as String?,
      ),
      durationMin: (json['duration_min'] as num?)?.toInt(),
      clearedAt: const NullableUtcDateTimeConverter().fromJson(
        json['cleared_at'] as String?,
      ),
      clearedTaskId: json['cleared_task_id'] as String?,
      clearedSeriesId: json['cleared_series_id'] as String?,
      deletedAt: const NullableUtcDateTimeConverter().fromJson(
        json['deleted_at'] as String?,
      ),
    );

Map<String, dynamic> _$DumpTaskModelToJson(
  _DumpTaskModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'title': instance.title,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'source': _$DumpTaskSourceEnumMap[instance.source]!,
  'sort_order': instance.sortOrder,
  'when_slot': _$DumpWhenSlotEnumMap[instance.whenSlot],
  'due_date': const NullableDateOnlyConverter().toJson(instance.dueDate),
  'duration_min': instance.durationMin,
  'cleared_at': const NullableUtcDateTimeConverter().toJson(instance.clearedAt),
  'cleared_task_id': instance.clearedTaskId,
  'cleared_series_id': instance.clearedSeriesId,
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$DumpTaskSourceEnumMap = {
  DumpTaskSource.typed: 'typed',
  DumpTaskSource.voice: 'voice',
};

const _$DumpWhenSlotEnumMap = {
  DumpWhenSlot.morning: 'morning',
  DumpWhenSlot.afternoon: 'afternoon',
  DumpWhenSlot.evening: 'evening',
  DumpWhenSlot.later: 'later',
};
