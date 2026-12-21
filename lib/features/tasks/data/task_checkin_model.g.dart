// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_checkin_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TaskCheckinModel _$TaskCheckinModelFromJson(Map<String, dynamic> json) =>
    _TaskCheckinModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      outcome: $enumDecode(_$CheckinOutcomeEnumMap, json['outcome']),
      createdAt: const UtcDateTimeConverter().fromJson(
        json['created_at'] as String,
      ),
      updatedAt: const UtcDateTimeConverter().fromJson(
        json['updated_at'] as String,
      ),
      taskId: json['task_id'] as String?,
      seriesId: json['series_id'] as String?,
      occurrenceDate: const NullableDateOnlyConverter().fromJson(
        json['occurrence_date'] as String?,
      ),
      actualDurationMin: (json['actual_duration_min'] as num?)?.toInt(),
      deletedAt: const NullableUtcDateTimeConverter().fromJson(
        json['deleted_at'] as String?,
      ),
    );

Map<String, dynamic> _$TaskCheckinModelToJson(
  _TaskCheckinModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'outcome': _$CheckinOutcomeEnumMap[instance.outcome]!,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'task_id': instance.taskId,
  'series_id': instance.seriesId,
  'occurrence_date': const NullableDateOnlyConverter().toJson(
    instance.occurrenceDate,
  ),
  'actual_duration_min': instance.actualDurationMin,
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$CheckinOutcomeEnumMap = {
  CheckinOutcome.asPlanned: 'as_planned',
  CheckinOutcome.skipped: 'skipped',
  CheckinOutcome.ranOver: 'ran_over',
};
