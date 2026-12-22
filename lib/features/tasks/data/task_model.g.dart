// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TaskModel _$TaskModelFromJson(Map<String, dynamic> json) => _TaskModel(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  title: json['title'] as String,
  kind: $enumDecode(_$TaskKindEnumMap, json['kind']),
  date: const DateOnlyConverter().fromJson(json['date'] as String),
  durationMin: (json['duration_min'] as num).toInt(),
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  updatedAt: const UtcDateTimeConverter().fromJson(
    json['updated_at'] as String,
  ),
  labelId: json['label_id'] as String?,
  startMinute: (json['start_minute'] as num?)?.toInt(),
  remindOffsetMin: (json['remind_offset_min'] as num?)?.toInt(),
  seriesId: json['series_id'] as String?,
  occurrenceDate: const NullableDateOnlyConverter().fromJson(
    json['occurrence_date'] as String?,
  ),
  isCancelled: json['is_cancelled'] == null
      ? false
      : const SqlBoolConverter().fromJson(json['is_cancelled']),
  isSleep: json['is_sleep'] == null
      ? false
      : const SqlBoolConverter().fromJson(json['is_sleep']),
  deletedAt: const NullableUtcDateTimeConverter().fromJson(
    json['deleted_at'] as String?,
  ),
);

Map<String, dynamic> _$TaskModelToJson(
  _TaskModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'title': instance.title,
  'kind': _$TaskKindEnumMap[instance.kind]!,
  'date': const DateOnlyConverter().toJson(instance.date),
  'duration_min': instance.durationMin,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'label_id': instance.labelId,
  'start_minute': instance.startMinute,
  'remind_offset_min': instance.remindOffsetMin,
  'series_id': instance.seriesId,
  'occurrence_date': const NullableDateOnlyConverter().toJson(
    instance.occurrenceDate,
  ),
  'is_cancelled': const SqlBoolConverter().toJson(instance.isCancelled),
  'is_sleep': const SqlBoolConverter().toJson(instance.isSleep),
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$TaskKindEnumMap = {
  TaskKind.fixed: 'fixed',
  TaskKind.flexible: 'flexible',
};
