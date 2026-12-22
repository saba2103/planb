// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_series_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TaskSeriesModel {

 String get id;@JsonKey(name: 'user_id') String get userId; String get title; TaskKind get kind;@JsonKey(name: 'duration_min') int get durationMin; String get rrule;@JsonKey(name: 'starts_on')@DateOnlyConverter() DateTime get startsOn;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt;@JsonKey(name: 'label_id') String? get labelId;@JsonKey(name: 'start_minute') int? get startMinute;@JsonKey(name: 'ends_on')@NullableDateOnlyConverter() DateTime? get endsOn;@JsonKey(name: 'remind_offset_min') int? get remindOffsetMin;/// Marks the sleep task onboarding created (P15, Q37). Survives renames,
/// retimes and splits; `null` in the database reads as `false`.
@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool get isSleep;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of TaskSeriesModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskSeriesModelCopyWith<TaskSeriesModel> get copyWith => _$TaskSeriesModelCopyWithImpl<TaskSeriesModel>(this as TaskSeriesModel, _$identity);

  /// Serializes this TaskSeriesModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TaskSeriesModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskSeriesModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.durationMin, _this.durationMin) || other.durationMin == _this.durationMin)&&(identical(other.rrule, _this.rrule) || other.rrule == _this.rrule)&&(identical(other.startsOn, _this.startsOn) || other.startsOn == _this.startsOn)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.labelId, _this.labelId) || other.labelId == _this.labelId)&&(identical(other.startMinute, _this.startMinute) || other.startMinute == _this.startMinute)&&(identical(other.endsOn, _this.endsOn) || other.endsOn == _this.endsOn)&&(identical(other.remindOffsetMin, _this.remindOffsetMin) || other.remindOffsetMin == _this.remindOffsetMin)&&(identical(other.isSleep, _this.isSleep) || other.isSleep == _this.isSleep)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TaskSeriesModel;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.title,_this.kind,_this.durationMin,_this.rrule,_this.startsOn,_this.createdAt,_this.updatedAt,_this.labelId,_this.startMinute,_this.endsOn,_this.remindOffsetMin,_this.isSleep,_this.deletedAt);
}

@override
String toString() {
  final _this = this as TaskSeriesModel;
  return 'TaskSeriesModel(id: ${_this.id}, userId: ${_this.userId}, title: ${_this.title}, kind: ${_this.kind}, durationMin: ${_this.durationMin}, rrule: ${_this.rrule}, startsOn: ${_this.startsOn}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, labelId: ${_this.labelId}, startMinute: ${_this.startMinute}, endsOn: ${_this.endsOn}, remindOffsetMin: ${_this.remindOffsetMin}, isSleep: ${_this.isSleep}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $TaskSeriesModelCopyWith<$Res>  {
  factory $TaskSeriesModelCopyWith(TaskSeriesModel value, $Res Function(TaskSeriesModel) _then) = _$TaskSeriesModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title, TaskKind kind,@JsonKey(name: 'duration_min') int durationMin, String rrule,@JsonKey(name: 'starts_on')@DateOnlyConverter() DateTime startsOn,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'label_id') String? labelId,@JsonKey(name: 'start_minute') int? startMinute,@JsonKey(name: 'ends_on')@NullableDateOnlyConverter() DateTime? endsOn,@JsonKey(name: 'remind_offset_min') int? remindOffsetMin,@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool isSleep,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$TaskSeriesModelCopyWithImpl<$Res>
    implements $TaskSeriesModelCopyWith<$Res> {
  _$TaskSeriesModelCopyWithImpl(this._self, this._then);

  final TaskSeriesModel _self;
  final $Res Function(TaskSeriesModel) _then;

/// Create a copy of TaskSeriesModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? kind = null,Object? durationMin = null,Object? rrule = null,Object? startsOn = null,Object? createdAt = null,Object? updatedAt = null,Object? labelId = freezed,Object? startMinute = freezed,Object? endsOn = freezed,Object? remindOffsetMin = freezed,Object? isSleep = null,Object? deletedAt = freezed,}) {
  return _then(TaskSeriesModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaskKind,durationMin: null == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int,rrule: null == rrule ? _self.rrule : rrule // ignore: cast_nullable_to_non_nullable
as String,startsOn: null == startsOn ? _self.startsOn : startsOn // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,labelId: freezed == labelId ? _self.labelId : labelId // ignore: cast_nullable_to_non_nullable
as String?,startMinute: freezed == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int?,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as DateTime?,remindOffsetMin: freezed == remindOffsetMin ? _self.remindOffsetMin : remindOffsetMin // ignore: cast_nullable_to_non_nullable
as int?,isSleep: null == isSleep ? _self.isSleep : isSleep // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskSeriesModel].
extension TaskSeriesModelPatterns on TaskSeriesModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaskSeriesModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaskSeriesModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaskSeriesModel value)  $default,){
final _that = this;
switch (_that) {
case _TaskSeriesModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaskSeriesModel value)?  $default,){
final _that = this;
switch (_that) {
case _TaskSeriesModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @JsonKey(name: 'duration_min')  int durationMin,  String rrule, @JsonKey(name: 'starts_on')@DateOnlyConverter()  DateTime startsOn, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'ends_on')@NullableDateOnlyConverter()  DateTime? endsOn, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaskSeriesModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.durationMin,_that.rrule,_that.startsOn,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.endsOn,_that.remindOffsetMin,_that.isSleep,_that.deletedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @JsonKey(name: 'duration_min')  int durationMin,  String rrule, @JsonKey(name: 'starts_on')@DateOnlyConverter()  DateTime startsOn, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'ends_on')@NullableDateOnlyConverter()  DateTime? endsOn, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _TaskSeriesModel():
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.durationMin,_that.rrule,_that.startsOn,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.endsOn,_that.remindOffsetMin,_that.isSleep,_that.deletedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @JsonKey(name: 'duration_min')  int durationMin,  String rrule, @JsonKey(name: 'starts_on')@DateOnlyConverter()  DateTime startsOn, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'ends_on')@NullableDateOnlyConverter()  DateTime? endsOn, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _TaskSeriesModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.durationMin,_that.rrule,_that.startsOn,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.endsOn,_that.remindOffsetMin,_that.isSleep,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TaskSeriesModel extends TaskSeriesModel {
  const _TaskSeriesModel({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.title, required this.kind, @JsonKey(name: 'duration_min') required this.durationMin, required this.rrule, @JsonKey(name: 'starts_on')@DateOnlyConverter() required this.startsOn, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, @JsonKey(name: 'label_id') this.labelId, @JsonKey(name: 'start_minute') this.startMinute, @JsonKey(name: 'ends_on')@NullableDateOnlyConverter() this.endsOn, @JsonKey(name: 'remind_offset_min') this.remindOffsetMin, @JsonKey(name: 'is_sleep')@SqlBoolConverter() this.isSleep = false, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _TaskSeriesModel.fromJson(Map<String, dynamic> json) => _$TaskSeriesModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  String title;
@override final  TaskKind kind;
@override@JsonKey(name: 'duration_min') final  int durationMin;
@override final  String rrule;
@override@JsonKey(name: 'starts_on')@DateOnlyConverter() final  DateTime startsOn;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey(name: 'label_id') final  String? labelId;
@override@JsonKey(name: 'start_minute') final  int? startMinute;
@override@JsonKey(name: 'ends_on')@NullableDateOnlyConverter() final  DateTime? endsOn;
@override@JsonKey(name: 'remind_offset_min') final  int? remindOffsetMin;
/// Marks the sleep task onboarding created (P15, Q37). Survives renames,
/// retimes and splits; `null` in the database reads as `false`.
@override@JsonKey(name: 'is_sleep')@SqlBoolConverter() final  bool isSleep;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of TaskSeriesModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaskSeriesModelCopyWith<_TaskSeriesModel> get copyWith => __$TaskSeriesModelCopyWithImpl<_TaskSeriesModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TaskSeriesModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaskSeriesModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.title, title) || other.title == title)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.durationMin, durationMin) || other.durationMin == durationMin)&&(identical(other.rrule, rrule) || other.rrule == rrule)&&(identical(other.startsOn, startsOn) || other.startsOn == startsOn)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.labelId, labelId) || other.labelId == labelId)&&(identical(other.startMinute, startMinute) || other.startMinute == startMinute)&&(identical(other.endsOn, endsOn) || other.endsOn == endsOn)&&(identical(other.remindOffsetMin, remindOffsetMin) || other.remindOffsetMin == remindOffsetMin)&&(identical(other.isSleep, isSleep) || other.isSleep == isSleep)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,title,kind,durationMin,rrule,startsOn,createdAt,updatedAt,labelId,startMinute,endsOn,remindOffsetMin,isSleep,deletedAt);
}

@override
String toString() {
    return 'TaskSeriesModel(id: $id, userId: $userId, title: $title, kind: $kind, durationMin: $durationMin, rrule: $rrule, startsOn: $startsOn, createdAt: $createdAt, updatedAt: $updatedAt, labelId: $labelId, startMinute: $startMinute, endsOn: $endsOn, remindOffsetMin: $remindOffsetMin, isSleep: $isSleep, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$TaskSeriesModelCopyWith<$Res> implements $TaskSeriesModelCopyWith<$Res> {
  factory _$TaskSeriesModelCopyWith(_TaskSeriesModel value, $Res Function(_TaskSeriesModel) _then) = __$TaskSeriesModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title, TaskKind kind,@JsonKey(name: 'duration_min') int durationMin, String rrule,@JsonKey(name: 'starts_on')@DateOnlyConverter() DateTime startsOn,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'label_id') String? labelId,@JsonKey(name: 'start_minute') int? startMinute,@JsonKey(name: 'ends_on')@NullableDateOnlyConverter() DateTime? endsOn,@JsonKey(name: 'remind_offset_min') int? remindOffsetMin,@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool isSleep,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$TaskSeriesModelCopyWithImpl<$Res>
    implements _$TaskSeriesModelCopyWith<$Res> {
  __$TaskSeriesModelCopyWithImpl(this._self, this._then);

  final _TaskSeriesModel _self;
  final $Res Function(_TaskSeriesModel) _then;

/// Create a copy of TaskSeriesModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? kind = null,Object? durationMin = null,Object? rrule = null,Object? startsOn = null,Object? createdAt = null,Object? updatedAt = null,Object? labelId = freezed,Object? startMinute = freezed,Object? endsOn = freezed,Object? remindOffsetMin = freezed,Object? isSleep = null,Object? deletedAt = freezed,}) {
  return _then(_TaskSeriesModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaskKind,durationMin: null == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int,rrule: null == rrule ? _self.rrule : rrule // ignore: cast_nullable_to_non_nullable
as String,startsOn: null == startsOn ? _self.startsOn : startsOn // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,labelId: freezed == labelId ? _self.labelId : labelId // ignore: cast_nullable_to_non_nullable
as String?,startMinute: freezed == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int?,endsOn: freezed == endsOn ? _self.endsOn : endsOn // ignore: cast_nullable_to_non_nullable
as DateTime?,remindOffsetMin: freezed == remindOffsetMin ? _self.remindOffsetMin : remindOffsetMin // ignore: cast_nullable_to_non_nullable
as int?,isSleep: null == isSleep ? _self.isSleep : isSleep // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
