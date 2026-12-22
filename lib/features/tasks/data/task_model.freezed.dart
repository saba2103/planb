// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'task_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TaskModel {

 String get id;@JsonKey(name: 'user_id') String get userId; String get title; TaskKind get kind;@DateOnlyConverter() DateTime get date;@JsonKey(name: 'duration_min') int get durationMin;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt;@JsonKey(name: 'label_id') String? get labelId;@JsonKey(name: 'start_minute') int? get startMinute;@JsonKey(name: 'remind_offset_min') int? get remindOffsetMin;@JsonKey(name: 'series_id') String? get seriesId;@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? get occurrenceDate;@JsonKey(name: 'is_cancelled')@SqlBoolConverter() bool get isCancelled;/// Marks the sleep task (P15, Q37), e.g. after turning the onboarding
/// sleep repeat off. `null` in the database reads as `false`.
@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool get isSleep;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of TaskModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TaskModelCopyWith<TaskModel> get copyWith => _$TaskModelCopyWithImpl<TaskModel>(this as TaskModel, _$identity);

  /// Serializes this TaskModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as TaskModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TaskModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.durationMin, _this.durationMin) || other.durationMin == _this.durationMin)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.labelId, _this.labelId) || other.labelId == _this.labelId)&&(identical(other.startMinute, _this.startMinute) || other.startMinute == _this.startMinute)&&(identical(other.remindOffsetMin, _this.remindOffsetMin) || other.remindOffsetMin == _this.remindOffsetMin)&&(identical(other.seriesId, _this.seriesId) || other.seriesId == _this.seriesId)&&(identical(other.occurrenceDate, _this.occurrenceDate) || other.occurrenceDate == _this.occurrenceDate)&&(identical(other.isCancelled, _this.isCancelled) || other.isCancelled == _this.isCancelled)&&(identical(other.isSleep, _this.isSleep) || other.isSleep == _this.isSleep)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as TaskModel;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.title,_this.kind,_this.date,_this.durationMin,_this.createdAt,_this.updatedAt,_this.labelId,_this.startMinute,_this.remindOffsetMin,_this.seriesId,_this.occurrenceDate,_this.isCancelled,_this.isSleep,_this.deletedAt);
}

@override
String toString() {
  final _this = this as TaskModel;
  return 'TaskModel(id: ${_this.id}, userId: ${_this.userId}, title: ${_this.title}, kind: ${_this.kind}, date: ${_this.date}, durationMin: ${_this.durationMin}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, labelId: ${_this.labelId}, startMinute: ${_this.startMinute}, remindOffsetMin: ${_this.remindOffsetMin}, seriesId: ${_this.seriesId}, occurrenceDate: ${_this.occurrenceDate}, isCancelled: ${_this.isCancelled}, isSleep: ${_this.isSleep}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $TaskModelCopyWith<$Res>  {
  factory $TaskModelCopyWith(TaskModel value, $Res Function(TaskModel) _then) = _$TaskModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title, TaskKind kind,@DateOnlyConverter() DateTime date,@JsonKey(name: 'duration_min') int durationMin,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'label_id') String? labelId,@JsonKey(name: 'start_minute') int? startMinute,@JsonKey(name: 'remind_offset_min') int? remindOffsetMin,@JsonKey(name: 'series_id') String? seriesId,@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? occurrenceDate,@JsonKey(name: 'is_cancelled')@SqlBoolConverter() bool isCancelled,@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool isSleep,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$TaskModelCopyWithImpl<$Res>
    implements $TaskModelCopyWith<$Res> {
  _$TaskModelCopyWithImpl(this._self, this._then);

  final TaskModel _self;
  final $Res Function(TaskModel) _then;

/// Create a copy of TaskModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? kind = null,Object? date = null,Object? durationMin = null,Object? createdAt = null,Object? updatedAt = null,Object? labelId = freezed,Object? startMinute = freezed,Object? remindOffsetMin = freezed,Object? seriesId = freezed,Object? occurrenceDate = freezed,Object? isCancelled = null,Object? isSleep = null,Object? deletedAt = freezed,}) {
  return _then(TaskModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaskKind,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,durationMin: null == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,labelId: freezed == labelId ? _self.labelId : labelId // ignore: cast_nullable_to_non_nullable
as String?,startMinute: freezed == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int?,remindOffsetMin: freezed == remindOffsetMin ? _self.remindOffsetMin : remindOffsetMin // ignore: cast_nullable_to_non_nullable
as int?,seriesId: freezed == seriesId ? _self.seriesId : seriesId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,isCancelled: null == isCancelled ? _self.isCancelled : isCancelled // ignore: cast_nullable_to_non_nullable
as bool,isSleep: null == isSleep ? _self.isSleep : isSleep // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [TaskModel].
extension TaskModelPatterns on TaskModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TaskModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TaskModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TaskModel value)  $default,){
final _that = this;
switch (_that) {
case _TaskModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TaskModel value)?  $default,){
final _that = this;
switch (_that) {
case _TaskModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @DateOnlyConverter()  DateTime date, @JsonKey(name: 'duration_min')  int durationMin, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'is_cancelled')@SqlBoolConverter()  bool isCancelled, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TaskModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.date,_that.durationMin,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.remindOffsetMin,_that.seriesId,_that.occurrenceDate,_that.isCancelled,_that.isSleep,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @DateOnlyConverter()  DateTime date, @JsonKey(name: 'duration_min')  int durationMin, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'is_cancelled')@SqlBoolConverter()  bool isCancelled, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _TaskModel():
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.date,_that.durationMin,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.remindOffsetMin,_that.seriesId,_that.occurrenceDate,_that.isCancelled,_that.isSleep,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  String title,  TaskKind kind, @DateOnlyConverter()  DateTime date, @JsonKey(name: 'duration_min')  int durationMin, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'label_id')  String? labelId, @JsonKey(name: 'start_minute')  int? startMinute, @JsonKey(name: 'remind_offset_min')  int? remindOffsetMin, @JsonKey(name: 'series_id')  String? seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter()  DateTime? occurrenceDate, @JsonKey(name: 'is_cancelled')@SqlBoolConverter()  bool isCancelled, @JsonKey(name: 'is_sleep')@SqlBoolConverter()  bool isSleep, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _TaskModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.kind,_that.date,_that.durationMin,_that.createdAt,_that.updatedAt,_that.labelId,_that.startMinute,_that.remindOffsetMin,_that.seriesId,_that.occurrenceDate,_that.isCancelled,_that.isSleep,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TaskModel extends TaskModel {
  const _TaskModel({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.title, required this.kind, @DateOnlyConverter() required this.date, @JsonKey(name: 'duration_min') required this.durationMin, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, @JsonKey(name: 'label_id') this.labelId, @JsonKey(name: 'start_minute') this.startMinute, @JsonKey(name: 'remind_offset_min') this.remindOffsetMin, @JsonKey(name: 'series_id') this.seriesId, @JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() this.occurrenceDate, @JsonKey(name: 'is_cancelled')@SqlBoolConverter() this.isCancelled = false, @JsonKey(name: 'is_sleep')@SqlBoolConverter() this.isSleep = false, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _TaskModel.fromJson(Map<String, dynamic> json) => _$TaskModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  String title;
@override final  TaskKind kind;
@override@DateOnlyConverter() final  DateTime date;
@override@JsonKey(name: 'duration_min') final  int durationMin;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey(name: 'label_id') final  String? labelId;
@override@JsonKey(name: 'start_minute') final  int? startMinute;
@override@JsonKey(name: 'remind_offset_min') final  int? remindOffsetMin;
@override@JsonKey(name: 'series_id') final  String? seriesId;
@override@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() final  DateTime? occurrenceDate;
@override@JsonKey(name: 'is_cancelled')@SqlBoolConverter() final  bool isCancelled;
/// Marks the sleep task (P15, Q37), e.g. after turning the onboarding
/// sleep repeat off. `null` in the database reads as `false`.
@override@JsonKey(name: 'is_sleep')@SqlBoolConverter() final  bool isSleep;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of TaskModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TaskModelCopyWith<_TaskModel> get copyWith => __$TaskModelCopyWithImpl<_TaskModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TaskModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _TaskModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.title, title) || other.title == title)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.date, date) || other.date == date)&&(identical(other.durationMin, durationMin) || other.durationMin == durationMin)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.labelId, labelId) || other.labelId == labelId)&&(identical(other.startMinute, startMinute) || other.startMinute == startMinute)&&(identical(other.remindOffsetMin, remindOffsetMin) || other.remindOffsetMin == remindOffsetMin)&&(identical(other.seriesId, seriesId) || other.seriesId == seriesId)&&(identical(other.occurrenceDate, occurrenceDate) || other.occurrenceDate == occurrenceDate)&&(identical(other.isCancelled, isCancelled) || other.isCancelled == isCancelled)&&(identical(other.isSleep, isSleep) || other.isSleep == isSleep)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,title,kind,date,durationMin,createdAt,updatedAt,labelId,startMinute,remindOffsetMin,seriesId,occurrenceDate,isCancelled,isSleep,deletedAt);
}

@override
String toString() {
    return 'TaskModel(id: $id, userId: $userId, title: $title, kind: $kind, date: $date, durationMin: $durationMin, createdAt: $createdAt, updatedAt: $updatedAt, labelId: $labelId, startMinute: $startMinute, remindOffsetMin: $remindOffsetMin, seriesId: $seriesId, occurrenceDate: $occurrenceDate, isCancelled: $isCancelled, isSleep: $isSleep, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$TaskModelCopyWith<$Res> implements $TaskModelCopyWith<$Res> {
  factory _$TaskModelCopyWith(_TaskModel value, $Res Function(_TaskModel) _then) = __$TaskModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title, TaskKind kind,@DateOnlyConverter() DateTime date,@JsonKey(name: 'duration_min') int durationMin,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'label_id') String? labelId,@JsonKey(name: 'start_minute') int? startMinute,@JsonKey(name: 'remind_offset_min') int? remindOffsetMin,@JsonKey(name: 'series_id') String? seriesId,@JsonKey(name: 'occurrence_date')@NullableDateOnlyConverter() DateTime? occurrenceDate,@JsonKey(name: 'is_cancelled')@SqlBoolConverter() bool isCancelled,@JsonKey(name: 'is_sleep')@SqlBoolConverter() bool isSleep,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$TaskModelCopyWithImpl<$Res>
    implements _$TaskModelCopyWith<$Res> {
  __$TaskModelCopyWithImpl(this._self, this._then);

  final _TaskModel _self;
  final $Res Function(_TaskModel) _then;

/// Create a copy of TaskModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? kind = null,Object? date = null,Object? durationMin = null,Object? createdAt = null,Object? updatedAt = null,Object? labelId = freezed,Object? startMinute = freezed,Object? remindOffsetMin = freezed,Object? seriesId = freezed,Object? occurrenceDate = freezed,Object? isCancelled = null,Object? isSleep = null,Object? deletedAt = freezed,}) {
  return _then(_TaskModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as TaskKind,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,durationMin: null == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,labelId: freezed == labelId ? _self.labelId : labelId // ignore: cast_nullable_to_non_nullable
as String?,startMinute: freezed == startMinute ? _self.startMinute : startMinute // ignore: cast_nullable_to_non_nullable
as int?,remindOffsetMin: freezed == remindOffsetMin ? _self.remindOffsetMin : remindOffsetMin // ignore: cast_nullable_to_non_nullable
as int?,seriesId: freezed == seriesId ? _self.seriesId : seriesId // ignore: cast_nullable_to_non_nullable
as String?,occurrenceDate: freezed == occurrenceDate ? _self.occurrenceDate : occurrenceDate // ignore: cast_nullable_to_non_nullable
as DateTime?,isCancelled: null == isCancelled ? _self.isCancelled : isCancelled // ignore: cast_nullable_to_non_nullable
as bool,isSleep: null == isSleep ? _self.isSleep : isSleep // ignore: cast_nullable_to_non_nullable
as bool,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
