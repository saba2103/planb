// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dump_task_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DumpTaskModel {

 String get id;@JsonKey(name: 'user_id') String get userId; String get title;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt; DumpTaskSource get source;@JsonKey(name: 'sort_order') int get sortOrder;@JsonKey(name: 'when_slot') DumpWhenSlot? get whenSlot;@JsonKey(name: 'due_date')@NullableDateOnlyConverter() DateTime? get dueDate;/// Optional duration the user gave (P15, Q38). DumpFit uses it before the
/// history-based guess.
@JsonKey(name: 'duration_min') int? get durationMin;@JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter() DateTime? get clearedAt;@JsonKey(name: 'cleared_task_id') String? get clearedTaskId;@JsonKey(name: 'cleared_series_id') String? get clearedSeriesId;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of DumpTaskModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DumpTaskModelCopyWith<DumpTaskModel> get copyWith => _$DumpTaskModelCopyWithImpl<DumpTaskModel>(this as DumpTaskModel, _$identity);

  /// Serializes this DumpTaskModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DumpTaskModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DumpTaskModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.whenSlot, _this.whenSlot) || other.whenSlot == _this.whenSlot)&&(identical(other.dueDate, _this.dueDate) || other.dueDate == _this.dueDate)&&(identical(other.durationMin, _this.durationMin) || other.durationMin == _this.durationMin)&&(identical(other.clearedAt, _this.clearedAt) || other.clearedAt == _this.clearedAt)&&(identical(other.clearedTaskId, _this.clearedTaskId) || other.clearedTaskId == _this.clearedTaskId)&&(identical(other.clearedSeriesId, _this.clearedSeriesId) || other.clearedSeriesId == _this.clearedSeriesId)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DumpTaskModel;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.title,_this.createdAt,_this.updatedAt,_this.source,_this.sortOrder,_this.whenSlot,_this.dueDate,_this.durationMin,_this.clearedAt,_this.clearedTaskId,_this.clearedSeriesId,_this.deletedAt);
}

@override
String toString() {
  final _this = this as DumpTaskModel;
  return 'DumpTaskModel(id: ${_this.id}, userId: ${_this.userId}, title: ${_this.title}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, source: ${_this.source}, sortOrder: ${_this.sortOrder}, whenSlot: ${_this.whenSlot}, dueDate: ${_this.dueDate}, durationMin: ${_this.durationMin}, clearedAt: ${_this.clearedAt}, clearedTaskId: ${_this.clearedTaskId}, clearedSeriesId: ${_this.clearedSeriesId}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $DumpTaskModelCopyWith<$Res>  {
  factory $DumpTaskModelCopyWith(DumpTaskModel value, $Res Function(DumpTaskModel) _then) = _$DumpTaskModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt, DumpTaskSource source,@JsonKey(name: 'sort_order') int sortOrder,@JsonKey(name: 'when_slot') DumpWhenSlot? whenSlot,@JsonKey(name: 'due_date')@NullableDateOnlyConverter() DateTime? dueDate,@JsonKey(name: 'duration_min') int? durationMin,@JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter() DateTime? clearedAt,@JsonKey(name: 'cleared_task_id') String? clearedTaskId,@JsonKey(name: 'cleared_series_id') String? clearedSeriesId,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$DumpTaskModelCopyWithImpl<$Res>
    implements $DumpTaskModelCopyWith<$Res> {
  _$DumpTaskModelCopyWithImpl(this._self, this._then);

  final DumpTaskModel _self;
  final $Res Function(DumpTaskModel) _then;

/// Create a copy of DumpTaskModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? createdAt = null,Object? updatedAt = null,Object? source = null,Object? sortOrder = null,Object? whenSlot = freezed,Object? dueDate = freezed,Object? durationMin = freezed,Object? clearedAt = freezed,Object? clearedTaskId = freezed,Object? clearedSeriesId = freezed,Object? deletedAt = freezed,}) {
  return _then(DumpTaskModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DumpTaskSource,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,whenSlot: freezed == whenSlot ? _self.whenSlot : whenSlot // ignore: cast_nullable_to_non_nullable
as DumpWhenSlot?,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as DateTime?,durationMin: freezed == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int?,clearedAt: freezed == clearedAt ? _self.clearedAt : clearedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clearedTaskId: freezed == clearedTaskId ? _self.clearedTaskId : clearedTaskId // ignore: cast_nullable_to_non_nullable
as String?,clearedSeriesId: freezed == clearedSeriesId ? _self.clearedSeriesId : clearedSeriesId // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [DumpTaskModel].
extension DumpTaskModelPatterns on DumpTaskModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DumpTaskModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DumpTaskModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DumpTaskModel value)  $default,){
final _that = this;
switch (_that) {
case _DumpTaskModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DumpTaskModel value)?  $default,){
final _that = this;
switch (_that) {
case _DumpTaskModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt,  DumpTaskSource source, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'when_slot')  DumpWhenSlot? whenSlot, @JsonKey(name: 'due_date')@NullableDateOnlyConverter()  DateTime? dueDate, @JsonKey(name: 'duration_min')  int? durationMin, @JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter()  DateTime? clearedAt, @JsonKey(name: 'cleared_task_id')  String? clearedTaskId, @JsonKey(name: 'cleared_series_id')  String? clearedSeriesId, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DumpTaskModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.createdAt,_that.updatedAt,_that.source,_that.sortOrder,_that.whenSlot,_that.dueDate,_that.durationMin,_that.clearedAt,_that.clearedTaskId,_that.clearedSeriesId,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String title, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt,  DumpTaskSource source, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'when_slot')  DumpWhenSlot? whenSlot, @JsonKey(name: 'due_date')@NullableDateOnlyConverter()  DateTime? dueDate, @JsonKey(name: 'duration_min')  int? durationMin, @JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter()  DateTime? clearedAt, @JsonKey(name: 'cleared_task_id')  String? clearedTaskId, @JsonKey(name: 'cleared_series_id')  String? clearedSeriesId, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _DumpTaskModel():
return $default(_that.id,_that.userId,_that.title,_that.createdAt,_that.updatedAt,_that.source,_that.sortOrder,_that.whenSlot,_that.dueDate,_that.durationMin,_that.clearedAt,_that.clearedTaskId,_that.clearedSeriesId,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  String title, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt,  DumpTaskSource source, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'when_slot')  DumpWhenSlot? whenSlot, @JsonKey(name: 'due_date')@NullableDateOnlyConverter()  DateTime? dueDate, @JsonKey(name: 'duration_min')  int? durationMin, @JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter()  DateTime? clearedAt, @JsonKey(name: 'cleared_task_id')  String? clearedTaskId, @JsonKey(name: 'cleared_series_id')  String? clearedSeriesId, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _DumpTaskModel() when $default != null:
return $default(_that.id,_that.userId,_that.title,_that.createdAt,_that.updatedAt,_that.source,_that.sortOrder,_that.whenSlot,_that.dueDate,_that.durationMin,_that.clearedAt,_that.clearedTaskId,_that.clearedSeriesId,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DumpTaskModel extends DumpTaskModel {
  const _DumpTaskModel({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.title, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, this.source = DumpTaskSource.typed, @JsonKey(name: 'sort_order') this.sortOrder = 0, @JsonKey(name: 'when_slot') this.whenSlot, @JsonKey(name: 'due_date')@NullableDateOnlyConverter() this.dueDate, @JsonKey(name: 'duration_min') this.durationMin, @JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter() this.clearedAt, @JsonKey(name: 'cleared_task_id') this.clearedTaskId, @JsonKey(name: 'cleared_series_id') this.clearedSeriesId, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _DumpTaskModel.fromJson(Map<String, dynamic> json) => _$DumpTaskModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  String title;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey() final  DumpTaskSource source;
@override@JsonKey(name: 'sort_order') final  int sortOrder;
@override@JsonKey(name: 'when_slot') final  DumpWhenSlot? whenSlot;
@override@JsonKey(name: 'due_date')@NullableDateOnlyConverter() final  DateTime? dueDate;
/// Optional duration the user gave (P15, Q38). DumpFit uses it before the
/// history-based guess.
@override@JsonKey(name: 'duration_min') final  int? durationMin;
@override@JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter() final  DateTime? clearedAt;
@override@JsonKey(name: 'cleared_task_id') final  String? clearedTaskId;
@override@JsonKey(name: 'cleared_series_id') final  String? clearedSeriesId;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of DumpTaskModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DumpTaskModelCopyWith<_DumpTaskModel> get copyWith => __$DumpTaskModelCopyWithImpl<_DumpTaskModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DumpTaskModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DumpTaskModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.title, title) || other.title == title)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.source, source) || other.source == source)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.whenSlot, whenSlot) || other.whenSlot == whenSlot)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.durationMin, durationMin) || other.durationMin == durationMin)&&(identical(other.clearedAt, clearedAt) || other.clearedAt == clearedAt)&&(identical(other.clearedTaskId, clearedTaskId) || other.clearedTaskId == clearedTaskId)&&(identical(other.clearedSeriesId, clearedSeriesId) || other.clearedSeriesId == clearedSeriesId)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,title,createdAt,updatedAt,source,sortOrder,whenSlot,dueDate,durationMin,clearedAt,clearedTaskId,clearedSeriesId,deletedAt);
}

@override
String toString() {
    return 'DumpTaskModel(id: $id, userId: $userId, title: $title, createdAt: $createdAt, updatedAt: $updatedAt, source: $source, sortOrder: $sortOrder, whenSlot: $whenSlot, dueDate: $dueDate, durationMin: $durationMin, clearedAt: $clearedAt, clearedTaskId: $clearedTaskId, clearedSeriesId: $clearedSeriesId, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$DumpTaskModelCopyWith<$Res> implements $DumpTaskModelCopyWith<$Res> {
  factory _$DumpTaskModelCopyWith(_DumpTaskModel value, $Res Function(_DumpTaskModel) _then) = __$DumpTaskModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String title,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt, DumpTaskSource source,@JsonKey(name: 'sort_order') int sortOrder,@JsonKey(name: 'when_slot') DumpWhenSlot? whenSlot,@JsonKey(name: 'due_date')@NullableDateOnlyConverter() DateTime? dueDate,@JsonKey(name: 'duration_min') int? durationMin,@JsonKey(name: 'cleared_at')@NullableUtcDateTimeConverter() DateTime? clearedAt,@JsonKey(name: 'cleared_task_id') String? clearedTaskId,@JsonKey(name: 'cleared_series_id') String? clearedSeriesId,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$DumpTaskModelCopyWithImpl<$Res>
    implements _$DumpTaskModelCopyWith<$Res> {
  __$DumpTaskModelCopyWithImpl(this._self, this._then);

  final _DumpTaskModel _self;
  final $Res Function(_DumpTaskModel) _then;

/// Create a copy of DumpTaskModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? title = null,Object? createdAt = null,Object? updatedAt = null,Object? source = null,Object? sortOrder = null,Object? whenSlot = freezed,Object? dueDate = freezed,Object? durationMin = freezed,Object? clearedAt = freezed,Object? clearedTaskId = freezed,Object? clearedSeriesId = freezed,Object? deletedAt = freezed,}) {
  return _then(_DumpTaskModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DumpTaskSource,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,whenSlot: freezed == whenSlot ? _self.whenSlot : whenSlot // ignore: cast_nullable_to_non_nullable
as DumpWhenSlot?,dueDate: freezed == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as DateTime?,durationMin: freezed == durationMin ? _self.durationMin : durationMin // ignore: cast_nullable_to_non_nullable
as int?,clearedAt: freezed == clearedAt ? _self.clearedAt : clearedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,clearedTaskId: freezed == clearedTaskId ? _self.clearedTaskId : clearedTaskId // ignore: cast_nullable_to_non_nullable
as String?,clearedSeriesId: freezed == clearedSeriesId ? _self.clearedSeriesId : clearedSeriesId // ignore: cast_nullable_to_non_nullable
as String?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
