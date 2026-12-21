// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_checkin_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TaskCheckinModel {

 String get id;@JsonKey(name: 'user_id') String get userId; CheckinOutcome get outcome;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt;@JsonKey(name: 'task_id') String? get taskId;@JsonKey(name: 'series_id') String? get seriesId;@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? get occurrenceDate;@JsonKey(name: 'actual_duration_min') int? get actualDurationMin;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of TaskCheckinModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskCheckinModelCopyWith<TaskCheckinModel> get copyWith => _$TaskCheckinModelCopyWithImpl<TaskCheckinModel>(this as TaskCheckinModel, _$identity);

  /// Serializes this TaskCheckinModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TaskCheckinModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskCheckinModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.seriesId, _this.seriesId) || other.seriesId == _this.seriesId)&&(identical(other.occurrenceDate, _this.occurrenceDate) || other.occurrenceDate == _this.occurrenceDate)&&(identical(other.actualDurationMin, _this.actualDurationMin) || other.actualDurationMin == _this.actualDurationMin)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TaskCheckinModel;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.outcome,_this.createdAt,_this.updatedAt,_this.taskId,_this.seriesId,_this.occurrenceDate,_this.actualDurationMin,_this.deletedAt);
}

@override
String toString() {
  final _this = this as TaskCheckinModel;
  return 'TaskCheckinModel(id: ${_this.id}, userId: ${_this.userId}, outcome: ${_this.outcome}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, taskId: ${_this.taskId}, seriesId: ${_this.seriesId}, occurrenceDate: ${_this.occurrenceDate}, actualDurationMin: ${_this.actualDurationMin}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $TaskCheckinModelCopyWith<$Res>  {
  factory $TaskCheckinModelCopyWith(TaskCheckinModel value, $Res Function(TaskCheckinModel) _then) = _$TaskCheckinModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, CheckinOutcome outcome,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'task_id') String? taskId,@JsonKey(name: 'series_id') String? seriesId,@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? occurrenceDate,@JsonKey(name: 'actual_duration_min') int? actualDurationMin,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$TaskCheckinModelCopyWithImpl<$Res>
    implements $TaskCheckinModelCopyWith<$Res> {
  _$TaskCheckinModelCopyWithImpl(this._self, this._then);

  final TaskCheckinModel _self;
  final $Res Function(TaskCheckinModel) _then;

/// Create a copy of TaskCheckinModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? outcome = null,Object? createdAt = null,Object? updatedAt = null,Object? taskId = freezed,Object? seriesId = freezed,Object? occurrenceDate = freezed,Object? actualDurationMin = freezed,Object? deletedAt = freezed,}) {
  return _then(TaskCheckinModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as CheckinOutcome,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,taskId: freezed == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String?,seriesId: freezed == seriesId ? _self.seriesId : seriesId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,actualDurationMin: freezed == actualDurationMin ? _self.actualDurationMin : actualDurationMin // ignore: cast_nullable_to_non_nullable
as int?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskCheckinModel].
extension TaskCheckinModelPatterns on TaskCheckinModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaskCheckinModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaskCheckinModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaskCheckinModel value)  $default,){
final _that = this;
switch (_that) {
case _TaskCheckinModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaskCheckinModel value)?  $default,){
final _that = this;
switch (_that) {
case _TaskCheckinModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  CheckinOutcome outcome, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'task_id')  String? taskId, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'actual_duration_min')  int? actualDurationMin, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaskCheckinModel() when $default != null:
return $default(_that.id,_that.userId,_that.outcome,_that.createdAt,_that.updatedAt,_that.taskId,_that.seriesId,_that.occurrenceDate,_that.actualDurationMin,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  CheckinOutcome outcome, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'task_id')  String? taskId, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'actual_duration_min')  int? actualDurationMin, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _TaskCheckinModel():
return $default(_that.id,_that.userId,_that.outcome,_that.createdAt,_that.updatedAt,_that.taskId,_that.seriesId,_that.occurrenceDate,_that.actualDurationMin,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  CheckinOutcome outcome, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'task_id')  String? taskId, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'actual_duration_min')  int? actualDurationMin, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _TaskCheckinModel() when $default != null:
return $default(_that.id,_that.userId,_that.outcome,_that.createdAt,_that.updatedAt,_that.taskId,_that.seriesId,_that.occurrenceDate,_that.actualDurationMin,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TaskCheckinModel extends TaskCheckinModel {
  const _TaskCheckinModel({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.outcome, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, @JsonKey(name: 'task_id') this.taskId, @JsonKey(name: 'series_id') this.seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() this.occurrenceDate, @JsonKey(name: 'actual_duration_min') this.actualDurationMin, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _TaskCheckinModel.fromJson(Map<String, dynamic> json) => _$TaskCheckinModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  CheckinOutcome outcome;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey(name: 'task_id') final  String? taskId;
@override@JsonKey(name: 'series_id') final  String? seriesId;
@override@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() final  DateTime? occurrenceDate;
@override@JsonKey(name: 'actual_duration_min') final  int? actualDurationMin;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of TaskCheckinModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaskCheckinModelCopyWith<_TaskCheckinModel> get copyWith => __$TaskCheckinModelCopyWithImpl<_TaskCheckinModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TaskCheckinModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaskCheckinModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.taskId, taskId) || other.taskId == taskId)&&(identical(other.seriesId, seriesId) || other.seriesId == seriesId)&&(identical(other.occurrenceDate, occurrenceDate) || other.occurrenceDate == occurrenceDate)&&(identical(other.actualDurationMin, actualDurationMin) || other.actualDurationMin == actualDurationMin)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,outcome,createdAt,updatedAt,taskId,seriesId,occurrenceDate,actualDurationMin,deletedAt);
}

@override
String toString() {
    return 'TaskCheckinModel(id: $id, userId: $userId, outcome: $outcome, createdAt: $createdAt, updatedAt: $updatedAt, taskId: $taskId, seriesId: $seriesId, occurrenceDate: $occurrenceDate, actualDurationMin: $actualDurationMin, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$TaskCheckinModelCopyWith<$Res> implements $TaskCheckinModelCopyWith<$Res> {
  factory _$TaskCheckinModelCopyWith(_TaskCheckinModel value, $Res Function(_TaskCheckinModel) _then) = __$TaskCheckinModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, CheckinOutcome outcome,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'task_id') String? taskId,@JsonKey(name: 'series_id') String? seriesId,@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? occurrenceDate,@JsonKey(name: 'actual_duration_min') int? actualDurationMin,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$TaskCheckinModelCopyWithImpl<$Res>
    implements _$TaskCheckinModelCopyWith<$Res> {
  __$TaskCheckinModelCopyWithImpl(this._self, this._then);

  final _TaskCheckinModel _self;
  final $Res Function(_TaskCheckinModel) _then;

/// Create a copy of TaskCheckinModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? outcome = null,Object? createdAt = null,Object? updatedAt = null,Object? taskId = freezed,Object? seriesId = freezed,Object? occurrenceDate = freezed,Object? actualDurationMin = freezed,Object? deletedAt = freezed,}) {
  return _then(_TaskCheckinModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as CheckinOutcome,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,taskId: freezed == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String?,seriesId: freezed == seriesId ? _self.seriesId : seriesId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,actualDurationMin: freezed == actualDurationMin ? _self.actualDurationMin : actualDurationMin // ignore: cast_nullable_to_non_nullable
as int?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
