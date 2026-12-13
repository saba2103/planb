// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'label_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LabelModel _$LabelModelFromJson(Map<String, dynamic> json) => _LabelModel(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  name: json['name'] as String,
  colourKey: json['colour_key'] as String,
  createdAt: const UtcDateTimeConverter().fromJson(
    json['created_at'] as String,
  ),
  updatedAt: const UtcDateTimeConverter().fromJson(
    json['updated_at'] as String,
  ),
  sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
  deletedAt: const NullableUtcDateTimeConverter().fromJson(
    json['deleted_at'] as String?,
  ),
);

Map<String, dynamic> _$LabelModelToJson(
  _LabelModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'name': instance.name,
  'colour_key': instance.colourKey,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'sort_order': instance.sortOrder,
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};
