// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'label_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LabelModel {

 String get id;@JsonKey(name: 'user_id') String get userId; String get name;@JsonKey(name: 'colour_key') String get colourKey;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt;@JsonKey(name: 'sort_order') int get sortOrder;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of LabelModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LabelModelCopyWith<LabelModel> get copyWith => _$LabelModelCopyWithImpl<LabelModel>(this as LabelModel, _$identity);

  /// Serializes this LabelModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as LabelModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LabelModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.colourKey, _this.colourKey) || other.colourKey == _this.colourKey)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as LabelModel;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.name,_this.colourKey,_this.createdAt,_this.updatedAt,_this.sortOrder,_this.deletedAt);
}

@override
String toString() {
  final _this = this as LabelModel;
  return 'LabelModel(id: ${_this.id}, userId: ${_this.userId}, name: ${_this.name}, colourKey: ${_this.colourKey}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, sortOrder: ${_this.sortOrder}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $LabelModelCopyWith<$Res>  {
  factory $LabelModelCopyWith(LabelModel value, $Res Function(LabelModel) _then) = _$LabelModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String name,@JsonKey(name: 'colour_key') String colourKey,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'sort_order') int sortOrder,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$LabelModelCopyWithImpl<$Res>
    implements $LabelModelCopyWith<$Res> {
  _$LabelModelCopyWithImpl(this._self, this._then);

  final LabelModel _self;
  final $Res Function(LabelModel) _then;

/// Create a copy of LabelModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? colourKey = null,Object? createdAt = null,Object? updatedAt = null,Object? sortOrder = null,Object? deletedAt = freezed,}) {
  return _then(LabelModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,colourKey: null == colourKey ? _self.colourKey : colourKey // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [LabelModel].
extension LabelModelPatterns on LabelModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LabelModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LabelModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LabelModel value)  $default,){
final _that = this;
switch (_that) {
case _LabelModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LabelModel value)?  $default,){
final _that = this;
switch (_that) {
case _LabelModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'colour_key')  String colourKey, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LabelModel() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.colourKey,_that.createdAt,_that.updatedAt,_that.sortOrder,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'colour_key')  String colourKey, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _LabelModel():
return $default(_that.id,_that.userId,_that.name,_that.colourKey,_that.createdAt,_that.updatedAt,_that.sortOrder,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId,  String name, @JsonKey(name: 'colour_key')  String colourKey, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'sort_order')  int sortOrder, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _LabelModel() when $default != null:
return $default(_that.id,_that.userId,_that.name,_that.colourKey,_that.createdAt,_that.updatedAt,_that.sortOrder,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LabelModel extends LabelModel {
  const _LabelModel({required this.id, @JsonKey(name: 'user_id') required this.userId, required this.name, @JsonKey(name: 'colour_key') required this.colourKey, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, @JsonKey(name: 'sort_order') this.sortOrder = 0, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _LabelModel.fromJson(Map<String, dynamic> json) => _$LabelModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override final  String name;
@override@JsonKey(name: 'colour_key') final  String colourKey;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey(name: 'sort_order') final  int sortOrder;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of LabelModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LabelModelCopyWith<_LabelModel> get copyWith => __$LabelModelCopyWithImpl<_LabelModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LabelModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LabelModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.name, name) || other.name == name)&&(identical(other.colourKey, colourKey) || other.colourKey == colourKey)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,name,colourKey,createdAt,updatedAt,sortOrder,deletedAt);
}

@override
String toString() {
    return 'LabelModel(id: $id, userId: $userId, name: $name, colourKey: $colourKey, createdAt: $createdAt, updatedAt: $updatedAt, sortOrder: $sortOrder, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$LabelModelCopyWith<$Res> implements $LabelModelCopyWith<$Res> {
  factory _$LabelModelCopyWith(_LabelModel value, $Res Function(_LabelModel) _then) = __$LabelModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId, String name,@JsonKey(name: 'colour_key') String colourKey,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'sort_order') int sortOrder,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$LabelModelCopyWithImpl<$Res>
    implements _$LabelModelCopyWith<$Res> {
  __$LabelModelCopyWithImpl(this._self, this._then);

  final _LabelModel _self;
  final $Res Function(_LabelModel) _then;

/// Create a copy of LabelModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? name = null,Object? colourKey = null,Object? createdAt = null,Object? updatedAt = null,Object? sortOrder = null,Object? deletedAt = freezed,}) {
  return _then(_LabelModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,colourKey: null == colourKey ? _self.colourKey : colourKey // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
