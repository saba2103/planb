// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_series_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TaskSeriesModel _$TaskSeriesModelFromJson(Map<String, dynamic> json) =>
    _TaskSeriesModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      kind: $enumDecode(_$TaskKindEnumMap, json['kind']),
      durationMin: (json['duration_min'] as num).toInt(),
      rrule: json['rrule'] as String,
      startsOn: const DateOnlyConverter().fromJson(json['starts_on'] as String),
      createdAt: const UtcDateTimeConverter().fromJson(
        json['created_at'] as String,
      ),
      updatedAt: const UtcDateTimeConverter().fromJson(
        json['updated_at'] as String,
      ),
      labelId: json['label_id'] as String?,
      startMinute: (json['start_minute'] as num?)?.toInt(),
      endsOn: const NullableDateOnlyConverter().fromJson(
        json['ends_on'] as String?,
      ),
      remindOffsetMin: (json['remind_offset_min'] as num?)?.toInt(),
      isSleep: json['is_sleep'] == null
          ? false
          : const SqlBoolConverter().fromJson(json['is_sleep']),
      deletedAt: const NullableUtcDateTimeConverter().fromJson(
        json['deleted_at'] as String?,
      ),
    );

Map<String, dynamic> _$TaskSeriesModelToJson(
  _TaskSeriesModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'title': instance.title,
  'kind': _$TaskKindEnumMap[instance.kind]!,
  'duration_min': instance.durationMin,
  'rrule': instance.rrule,
  'starts_on': const DateOnlyConverter().toJson(instance.startsOn),
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'label_id': instance.labelId,
  'start_minute': instance.startMinute,
  'ends_on': const NullableDateOnlyConverter().toJson(instance.endsOn),
  'remind_offset_min': instance.remindOffsetMin,
  'is_sleep': const SqlBoolConverter().toJson(instance.isSleep),
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$TaskKindEnumMap = {
  TaskKind.fixed: 'fixed',
  TaskKind.flexible: 'flexible',
};
