// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppConfig {

 String get environment; String get supabaseUrl; String get supabaseAnonKey; String get powerSyncUrl; String get posthogKey; String get sentryDsn; String get googleWebClientId; String get googleIosClientId;
/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppConfigCopyWith<AppConfig> get copyWith => _$AppConfigCopyWithImpl<AppConfig>(this as AppConfig, _$identity);

  /// Serializes this AppConfig to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AppConfig;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppConfig&&(identical(other.environment, _this.environment) || other.environment == _this.environment)&&(identical(other.supabaseUrl, _this.supabaseUrl) || other.supabaseUrl == _this.supabaseUrl)&&(identical(other.supabaseAnonKey, _this.supabaseAnonKey) || other.supabaseAnonKey == _this.supabaseAnonKey)&&(identical(other.powerSyncUrl, _this.powerSyncUrl) || other.powerSyncUrl == _this.powerSyncUrl)&&(identical(other.posthogKey, _this.posthogKey) || other.posthogKey == _this.posthogKey)&&(identical(other.sentryDsn, _this.sentryDsn) || other.sentryDsn == _this.sentryDsn)&&(identical(other.googleWebClientId, _this.googleWebClientId) || other.googleWebClientId == _this.googleWebClientId)&&(identical(other.googleIosClientId, _this.googleIosClientId) || other.googleIosClientId == _this.googleIosClientId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AppConfig;
  return Object.hash(runtimeType,_this.environment,_this.supabaseUrl,_this.supabaseAnonKey,_this.powerSyncUrl,_this.posthogKey,_this.sentryDsn,_this.googleWebClientId,_this.googleIosClientId);
}

@override
String toString() {
  final _this = this as AppConfig;
  return 'AppConfig(environment: ${_this.environment}, supabaseUrl: ${_this.supabaseUrl}, supabaseAnonKey: ${_this.supabaseAnonKey}, powerSyncUrl: ${_this.powerSyncUrl}, posthogKey: ${_this.posthogKey}, sentryDsn: ${_this.sentryDsn}, googleWebClientId: ${_this.googleWebClientId}, googleIosClientId: ${_this.googleIosClientId})';
}


}

/// @nodoc
abstract mixin class $AppConfigCopyWith<$Res>  {
  factory $AppConfigCopyWith(AppConfig value, $Res Function(AppConfig) _then) = _$AppConfigCopyWithImpl;
@useResult
$Res call({
 String environment, String supabaseUrl, String supabaseAnonKey, String powerSyncUrl, String posthogKey, String sentryDsn, String googleWebClientId, String googleIosClientId
});




}
/// @nodoc
class _$AppConfigCopyWithImpl<$Res>
    implements $AppConfigCopyWith<$Res> {
  _$AppConfigCopyWithImpl(this._self, this._then);

  final AppConfig _self;
  final $Res Function(AppConfig) _then;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? environment = null,Object? supabaseUrl = null,Object? supabaseAnonKey = null,Object? powerSyncUrl = null,Object? posthogKey = null,Object? sentryDsn = null,Object? googleWebClientId = null,Object? googleIosClientId = null,}) {
  return _then(AppConfig(
environment: null == environment ? _self.environment : environment // ignore: cast_nullable_to_non_nullable
as String,supabaseUrl: null == supabaseUrl ? _self.supabaseUrl : supabaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseAnonKey: null == supabaseAnonKey ? _self.supabaseAnonKey : supabaseAnonKey // ignore: cast_nullable_to_non_nullable
as String,powerSyncUrl: null == powerSyncUrl ? _self.powerSyncUrl : powerSyncUrl // ignore: cast_nullable_to_non_nullable
as String,posthogKey: null == posthogKey ? _self.posthogKey : posthogKey // ignore: cast_nullable_to_non_nullable
as String,sentryDsn: null == sentryDsn ? _self.sentryDsn : sentryDsn // ignore: cast_nullable_to_non_nullable
as String,googleWebClientId: null == googleWebClientId ? _self.googleWebClientId : googleWebClientId // ignore: cast_nullable_to_non_nullable
as String,googleIosClientId: null == googleIosClientId ? _self.googleIosClientId : googleIosClientId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AppConfig].
extension AppConfigPatterns on AppConfig {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppConfig value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppConfig value)  $default,){
final _that = this;
switch (_that) {
case _AppConfig():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppConfig value)?  $default,){
final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String environment,  String supabaseUrl,  String supabaseAnonKey,  String powerSyncUrl,  String posthogKey,  String sentryDsn,  String googleWebClientId,  String googleIosClientId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
return $default(_that.environment,_that.supabaseUrl,_that.supabaseAnonKey,_that.powerSyncUrl,_that.posthogKey,_that.sentryDsn,_that.googleWebClientId,_that.googleIosClientId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String environment,  String supabaseUrl,  String supabaseAnonKey,  String powerSyncUrl,  String posthogKey,  String sentryDsn,  String googleWebClientId,  String googleIosClientId)  $default,) {final _that = this;
switch (_that) {
case _AppConfig():
return $default(_that.environment,_that.supabaseUrl,_that.supabaseAnonKey,_that.powerSyncUrl,_that.posthogKey,_that.sentryDsn,_that.googleWebClientId,_that.googleIosClientId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String environment,  String supabaseUrl,  String supabaseAnonKey,  String powerSyncUrl,  String posthogKey,  String sentryDsn,  String googleWebClientId,  String googleIosClientId)?  $default,) {final _that = this;
switch (_that) {
case _AppConfig() when $default != null:
return $default(_that.environment,_that.supabaseUrl,_that.supabaseAnonKey,_that.powerSyncUrl,_that.posthogKey,_that.sentryDsn,_that.googleWebClientId,_that.googleIosClientId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppConfig extends AppConfig {
  const _AppConfig({required this.environment, required this.supabaseUrl, required this.supabaseAnonKey, required this.powerSyncUrl, required this.posthogKey, required this.sentryDsn, required this.googleWebClientId, required this.googleIosClientId}): super._();
  factory _AppConfig.fromJson(Map<String, dynamic> json) => _$AppConfigFromJson(json);

@override final  String environment;
@override final  String supabaseUrl;
@override final  String supabaseAnonKey;
@override final  String powerSyncUrl;
@override final  String posthogKey;
@override final  String sentryDsn;
@override final  String googleWebClientId;
@override final  String googleIosClientId;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppConfigCopyWith<_AppConfig> get copyWith => __$AppConfigCopyWithImpl<_AppConfig>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppConfigToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppConfig&&(identical(other.environment, environment) || other.environment == environment)&&(identical(other.supabaseUrl, supabaseUrl) || other.supabaseUrl == supabaseUrl)&&(identical(other.supabaseAnonKey, supabaseAnonKey) || other.supabaseAnonKey == supabaseAnonKey)&&(identical(other.powerSyncUrl, powerSyncUrl) || other.powerSyncUrl == powerSyncUrl)&&(identical(other.posthogKey, posthogKey) || other.posthogKey == posthogKey)&&(identical(other.sentryDsn, sentryDsn) || other.sentryDsn == sentryDsn)&&(identical(other.googleWebClientId, googleWebClientId) || other.googleWebClientId == googleWebClientId)&&(identical(other.googleIosClientId, googleIosClientId) || other.googleIosClientId == googleIosClientId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,environment,supabaseUrl,supabaseAnonKey,powerSyncUrl,posthogKey,sentryDsn,googleWebClientId,googleIosClientId);
}

@override
String toString() {
    return 'AppConfig(environment: $environment, supabaseUrl: $supabaseUrl, supabaseAnonKey: $supabaseAnonKey, powerSyncUrl: $powerSyncUrl, posthogKey: $posthogKey, sentryDsn: $sentryDsn, googleWebClientId: $googleWebClientId, googleIosClientId: $googleIosClientId)';
}


}

/// @nodoc
abstract mixin class _$AppConfigCopyWith<$Res> implements $AppConfigCopyWith<$Res> {
  factory _$AppConfigCopyWith(_AppConfig value, $Res Function(_AppConfig) _then) = __$AppConfigCopyWithImpl;
@override @useResult
$Res call({
 String environment, String supabaseUrl, String supabaseAnonKey, String powerSyncUrl, String posthogKey, String sentryDsn, String googleWebClientId, String googleIosClientId
});




}
/// @nodoc
class __$AppConfigCopyWithImpl<$Res>
    implements _$AppConfigCopyWith<$Res> {
  __$AppConfigCopyWithImpl(this._self, this._then);

  final _AppConfig _self;
  final $Res Function(_AppConfig) _then;

/// Create a copy of AppConfig
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? environment = null,Object? supabaseUrl = null,Object? supabaseAnonKey = null,Object? powerSyncUrl = null,Object? posthogKey = null,Object? sentryDsn = null,Object? googleWebClientId = null,Object? googleIosClientId = null,}) {
  return _then(_AppConfig(
environment: null == environment ? _self.environment : environment // ignore: cast_nullable_to_non_nullable
as String,supabaseUrl: null == supabaseUrl ? _self.supabaseUrl : supabaseUrl // ignore: cast_nullable_to_non_nullable
as String,supabaseAnonKey: null == supabaseAnonKey ? _self.supabaseAnonKey : supabaseAnonKey // ignore: cast_nullable_to_non_nullable
as String,powerSyncUrl: null == powerSyncUrl ? _self.powerSyncUrl : powerSyncUrl // ignore: cast_nullable_to_non_nullable
as String,posthogKey: null == posthogKey ? _self.posthogKey : posthogKey // ignore: cast_nullable_to_non_nullable
as String,sentryDsn: null == sentryDsn ? _self.sentryDsn : sentryDsn // ignore: cast_nullable_to_non_nullable
as String,googleWebClientId: null == googleWebClientId ? _self.googleWebClientId : googleWebClientId // ignore: cast_nullable_to_non_nullable
as String,googleIosClientId: null == googleIosClientId ? _self.googleIosClientId : googleIosClientId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
