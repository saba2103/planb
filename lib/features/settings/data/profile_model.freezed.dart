// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProfileModel {

 String get id;@JsonKey(name: 'user_id') String get userId;@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime get createdAt;@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime get updatedAt;@JsonKey(name: 'display_name') String? get displayName;@JsonKey(name: 'time_zone') String get timeZone;@JsonKey(name: 'onboarding_done')@SqlBoolConverter() bool get onboardingDone; ThemePreference get theme;@JsonKey(name: 'notify_task_default_min') int? get notifyTaskDefaultMin;@JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter() bool get notifyMorningEnabled;@JsonKey(name: 'notify_morning_time') String get notifyMorningTime;@JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter() bool get notifyEveningEnabled;@JsonKey(name: 'notify_evening_time') String get notifyEveningTime;@JsonKey(name: 'countdown_format') CountdownFormat get countdownFormat;@JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter() bool get eveningDumpEnabled;@JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter() bool get newWeekPromptEnabled;@JsonKey(name: 'checkin_enabled')@SqlBoolConverter() bool get checkinEnabled;@JsonKey(name: 'slack_note_enabled')@SqlBoolConverter() bool get slackNoteEnabled;@JsonKey(name: 'week_start') WeekStart get weekStart;@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? get deletedAt;
/// Create a copy of ProfileModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileModelCopyWith<ProfileModel> get copyWith => _$ProfileModelCopyWithImpl<ProfileModel>(this as ProfileModel, _$identity);

  /// Serializes this ProfileModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ProfileModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileModel&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.timeZone, _this.timeZone) || other.timeZone == _this.timeZone)&&(identical(other.onboardingDone, _this.onboardingDone) || other.onboardingDone == _this.onboardingDone)&&(identical(other.theme, _this.theme) || other.theme == _this.theme)&&(identical(other.notifyTaskDefaultMin, _this.notifyTaskDefaultMin) || other.notifyTaskDefaultMin == _this.notifyTaskDefaultMin)&&(identical(other.notifyMorningEnabled, _this.notifyMorningEnabled) || other.notifyMorningEnabled == _this.notifyMorningEnabled)&&(identical(other.notifyMorningTime, _this.notifyMorningTime) || other.notifyMorningTime == _this.notifyMorningTime)&&(identical(other.notifyEveningEnabled, _this.notifyEveningEnabled) || other.notifyEveningEnabled == _this.notifyEveningEnabled)&&(identical(other.notifyEveningTime, _this.notifyEveningTime) || other.notifyEveningTime == _this.notifyEveningTime)&&(identical(other.countdownFormat, _this.countdownFormat) || other.countdownFormat == _this.countdownFormat)&&(identical(other.eveningDumpEnabled, _this.eveningDumpEnabled) || other.eveningDumpEnabled == _this.eveningDumpEnabled)&&(identical(other.newWeekPromptEnabled, _this.newWeekPromptEnabled) || other.newWeekPromptEnabled == _this.newWeekPromptEnabled)&&(identical(other.checkinEnabled, _this.checkinEnabled) || other.checkinEnabled == _this.checkinEnabled)&&(identical(other.slackNoteEnabled, _this.slackNoteEnabled) || other.slackNoteEnabled == _this.slackNoteEnabled)&&(identical(other.weekStart, _this.weekStart) || other.weekStart == _this.weekStart)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProfileModel;
  return Object.hashAll([runtimeType,_this.id,_this.userId,_this.createdAt,_this.updatedAt,_this.displayName,_this.timeZone,_this.onboardingDone,_this.theme,_this.notifyTaskDefaultMin,_this.notifyMorningEnabled,_this.notifyMorningTime,_this.notifyEveningEnabled,_this.notifyEveningTime,_this.countdownFormat,_this.eveningDumpEnabled,_this.newWeekPromptEnabled,_this.checkinEnabled,_this.slackNoteEnabled,_this.weekStart,_this.deletedAt]);
}

@override
String toString() {
  final _this = this as ProfileModel;
  return 'ProfileModel(id: ${_this.id}, userId: ${_this.userId}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, displayName: ${_this.displayName}, timeZone: ${_this.timeZone}, onboardingDone: ${_this.onboardingDone}, theme: ${_this.theme}, notifyTaskDefaultMin: ${_this.notifyTaskDefaultMin}, notifyMorningEnabled: ${_this.notifyMorningEnabled}, notifyMorningTime: ${_this.notifyMorningTime}, notifyEveningEnabled: ${_this.notifyEveningEnabled}, notifyEveningTime: ${_this.notifyEveningTime}, countdownFormat: ${_this.countdownFormat}, eveningDumpEnabled: ${_this.eveningDumpEnabled}, newWeekPromptEnabled: ${_this.newWeekPromptEnabled}, checkinEnabled: ${_this.checkinEnabled}, slackNoteEnabled: ${_this.slackNoteEnabled}, weekStart: ${_this.weekStart}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $ProfileModelCopyWith<$Res>  {
  factory $ProfileModelCopyWith(ProfileModel value, $Res Function(ProfileModel) _then) = _$ProfileModelCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'display_name') String? displayName,@JsonKey(name: 'time_zone') String timeZone,@JsonKey(name: 'onboarding_done')@SqlBoolConverter() bool onboardingDone, ThemePreference theme,@JsonKey(name: 'notify_task_default_min') int? notifyTaskDefaultMin,@JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter() bool notifyMorningEnabled,@JsonKey(name: 'notify_morning_time') String notifyMorningTime,@JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter() bool notifyEveningEnabled,@JsonKey(name: 'notify_evening_time') String notifyEveningTime,@JsonKey(name: 'countdown_format') CountdownFormat countdownFormat,@JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter() bool eveningDumpEnabled,@JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter() bool newWeekPromptEnabled,@JsonKey(name: 'checkin_enabled')@SqlBoolConverter() bool checkinEnabled,@JsonKey(name: 'slack_note_enabled')@SqlBoolConverter() bool slackNoteEnabled,@JsonKey(name: 'week_start') WeekStart weekStart,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class _$ProfileModelCopyWithImpl<$Res>
    implements $ProfileModelCopyWith<$Res> {
  _$ProfileModelCopyWithImpl(this._self, this._then);

  final ProfileModel _self;
  final $Res Function(ProfileModel) _then;

/// Create a copy of ProfileModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? createdAt = null,Object? updatedAt = null,Object? displayName = freezed,Object? timeZone = null,Object? onboardingDone = null,Object? theme = null,Object? notifyTaskDefaultMin = freezed,Object? notifyMorningEnabled = null,Object? notifyMorningTime = null,Object? notifyEveningEnabled = null,Object? notifyEveningTime = null,Object? countdownFormat = null,Object? eveningDumpEnabled = null,Object? newWeekPromptEnabled = null,Object? checkinEnabled = null,Object? slackNoteEnabled = null,Object? weekStart = null,Object? deletedAt = freezed,}) {
  return _then(ProfileModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as String,onboardingDone: null == onboardingDone ? _self.onboardingDone : onboardingDone // ignore: cast_nullable_to_non_nullable
as bool,theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemePreference,notifyTaskDefaultMin: freezed == notifyTaskDefaultMin ? _self.notifyTaskDefaultMin : notifyTaskDefaultMin // ignore: cast_nullable_to_non_nullable
as int?,notifyMorningEnabled: null == notifyMorningEnabled ? _self.notifyMorningEnabled : notifyMorningEnabled // ignore: cast_nullable_to_non_nullable
as bool,notifyMorningTime: null == notifyMorningTime ? _self.notifyMorningTime : notifyMorningTime // ignore: cast_nullable_to_non_nullable
as String,notifyEveningEnabled: null == notifyEveningEnabled ? _self.notifyEveningEnabled : notifyEveningEnabled // ignore: cast_nullable_to_non_nullable
as bool,notifyEveningTime: null == notifyEveningTime ? _self.notifyEveningTime : notifyEveningTime // ignore: cast_nullable_to_non_nullable
as String,countdownFormat: null == countdownFormat ? _self.countdownFormat : countdownFormat // ignore: cast_nullable_to_non_nullable
as CountdownFormat,eveningDumpEnabled: null == eveningDumpEnabled ? _self.eveningDumpEnabled : eveningDumpEnabled // ignore: cast_nullable_to_non_nullable
as bool,newWeekPromptEnabled: null == newWeekPromptEnabled ? _self.newWeekPromptEnabled : newWeekPromptEnabled // ignore: cast_nullable_to_non_nullable
as bool,checkinEnabled: null == checkinEnabled ? _self.checkinEnabled : checkinEnabled // ignore: cast_nullable_to_non_nullable
as bool,slackNoteEnabled: null == slackNoteEnabled ? _self.slackNoteEnabled : slackNoteEnabled // ignore: cast_nullable_to_non_nullable
as bool,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as WeekStart,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProfileModel].
extension ProfileModelPatterns on ProfileModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProfileModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProfileModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProfileModel value)  $default,){
final _that = this;
switch (_that) {
case _ProfileModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProfileModel value)?  $default,){
final _that = this;
switch (_that) {
case _ProfileModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'time_zone')  String timeZone, @JsonKey(name: 'onboarding_done')@SqlBoolConverter()  bool onboardingDone,  ThemePreference theme, @JsonKey(name: 'notify_task_default_min')  int? notifyTaskDefaultMin, @JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter()  bool notifyMorningEnabled, @JsonKey(name: 'notify_morning_time')  String notifyMorningTime, @JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter()  bool notifyEveningEnabled, @JsonKey(name: 'notify_evening_time')  String notifyEveningTime, @JsonKey(name: 'countdown_format')  CountdownFormat countdownFormat, @JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter()  bool eveningDumpEnabled, @JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter()  bool newWeekPromptEnabled, @JsonKey(name: 'checkin_enabled')@SqlBoolConverter()  bool checkinEnabled, @JsonKey(name: 'slack_note_enabled')@SqlBoolConverter()  bool slackNoteEnabled, @JsonKey(name: 'week_start')  WeekStart weekStart, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProfileModel() when $default != null:
return $default(_that.id,_that.userId,_that.createdAt,_that.updatedAt,_that.displayName,_that.timeZone,_that.onboardingDone,_that.theme,_that.notifyTaskDefaultMin,_that.notifyMorningEnabled,_that.notifyMorningTime,_that.notifyEveningEnabled,_that.notifyEveningTime,_that.countdownFormat,_that.eveningDumpEnabled,_that.newWeekPromptEnabled,_that.checkinEnabled,_that.slackNoteEnabled,_that.weekStart,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'time_zone')  String timeZone, @JsonKey(name: 'onboarding_done')@SqlBoolConverter()  bool onboardingDone,  ThemePreference theme, @JsonKey(name: 'notify_task_default_min')  int? notifyTaskDefaultMin, @JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter()  bool notifyMorningEnabled, @JsonKey(name: 'notify_morning_time')  String notifyMorningTime, @JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter()  bool notifyEveningEnabled, @JsonKey(name: 'notify_evening_time')  String notifyEveningTime, @JsonKey(name: 'countdown_format')  CountdownFormat countdownFormat, @JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter()  bool eveningDumpEnabled, @JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter()  bool newWeekPromptEnabled, @JsonKey(name: 'checkin_enabled')@SqlBoolConverter()  bool checkinEnabled, @JsonKey(name: 'slack_note_enabled')@SqlBoolConverter()  bool slackNoteEnabled, @JsonKey(name: 'week_start')  WeekStart weekStart, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _ProfileModel():
return $default(_that.id,_that.userId,_that.createdAt,_that.updatedAt,_that.displayName,_that.timeZone,_that.onboardingDone,_that.theme,_that.notifyTaskDefaultMin,_that.notifyMorningEnabled,_that.notifyMorningTime,_that.notifyEveningEnabled,_that.notifyEveningTime,_that.countdownFormat,_that.eveningDumpEnabled,_that.newWeekPromptEnabled,_that.checkinEnabled,_that.slackNoteEnabled,_that.weekStart,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(name: 'user_id')  String userId, @JsonKey(name: 'created_at')@UtcDateTimeConverter()  DateTime createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter()  DateTime updatedAt, @JsonKey(name: 'display_name')  String? displayName, @JsonKey(name: 'time_zone')  String timeZone, @JsonKey(name: 'onboarding_done')@SqlBoolConverter()  bool onboardingDone,  ThemePreference theme, @JsonKey(name: 'notify_task_default_min')  int? notifyTaskDefaultMin, @JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter()  bool notifyMorningEnabled, @JsonKey(name: 'notify_morning_time')  String notifyMorningTime, @JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter()  bool notifyEveningEnabled, @JsonKey(name: 'notify_evening_time')  String notifyEveningTime, @JsonKey(name: 'countdown_format')  CountdownFormat countdownFormat, @JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter()  bool eveningDumpEnabled, @JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter()  bool newWeekPromptEnabled, @JsonKey(name: 'checkin_enabled')@SqlBoolConverter()  bool checkinEnabled, @JsonKey(name: 'slack_note_enabled')@SqlBoolConverter()  bool slackNoteEnabled, @JsonKey(name: 'week_start')  WeekStart weekStart, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter()  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _ProfileModel() when $default != null:
return $default(_that.id,_that.userId,_that.createdAt,_that.updatedAt,_that.displayName,_that.timeZone,_that.onboardingDone,_that.theme,_that.notifyTaskDefaultMin,_that.notifyMorningEnabled,_that.notifyMorningTime,_that.notifyEveningEnabled,_that.notifyEveningTime,_that.countdownFormat,_that.eveningDumpEnabled,_that.newWeekPromptEnabled,_that.checkinEnabled,_that.slackNoteEnabled,_that.weekStart,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProfileModel extends ProfileModel {
  const _ProfileModel({required this.id, @JsonKey(name: 'user_id') required this.userId, @JsonKey(name: 'created_at')@UtcDateTimeConverter() required this.createdAt, @JsonKey(name: 'updated_at')@UtcDateTimeConverter() required this.updatedAt, @JsonKey(name: 'display_name') this.displayName, @JsonKey(name: 'time_zone') this.timeZone = 'UTC', @JsonKey(name: 'onboarding_done')@SqlBoolConverter() this.onboardingDone = false, this.theme = ThemePreference.system, @JsonKey(name: 'notify_task_default_min') this.notifyTaskDefaultMin = 10, @JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter() this.notifyMorningEnabled = true, @JsonKey(name: 'notify_morning_time') this.notifyMorningTime = '08:00:00', @JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter() this.notifyEveningEnabled = true, @JsonKey(name: 'notify_evening_time') this.notifyEveningTime = '20:00:00', @JsonKey(name: 'countdown_format') this.countdownFormat = CountdownFormat.decimal, @JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter() this.eveningDumpEnabled = true, @JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter() this.newWeekPromptEnabled = true, @JsonKey(name: 'checkin_enabled')@SqlBoolConverter() this.checkinEnabled = true, @JsonKey(name: 'slack_note_enabled')@SqlBoolConverter() this.slackNoteEnabled = true, @JsonKey(name: 'week_start') this.weekStart = WeekStart.monday, @JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() this.deletedAt}): super._();
  factory _ProfileModel.fromJson(Map<String, dynamic> json) => _$ProfileModelFromJson(json);

@override final  String id;
@override@JsonKey(name: 'user_id') final  String userId;
@override@JsonKey(name: 'created_at')@UtcDateTimeConverter() final  DateTime createdAt;
@override@JsonKey(name: 'updated_at')@UtcDateTimeConverter() final  DateTime updatedAt;
@override@JsonKey(name: 'display_name') final  String? displayName;
@override@JsonKey(name: 'time_zone') final  String timeZone;
@override@JsonKey(name: 'onboarding_done')@SqlBoolConverter() final  bool onboardingDone;
@override@JsonKey() final  ThemePreference theme;
@override@JsonKey(name: 'notify_task_default_min') final  int? notifyTaskDefaultMin;
@override@JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter() final  bool notifyMorningEnabled;
@override@JsonKey(name: 'notify_morning_time') final  String notifyMorningTime;
@override@JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter() final  bool notifyEveningEnabled;
@override@JsonKey(name: 'notify_evening_time') final  String notifyEveningTime;
@override@JsonKey(name: 'countdown_format') final  CountdownFormat countdownFormat;
@override@JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter() final  bool eveningDumpEnabled;
@override@JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter() final  bool newWeekPromptEnabled;
@override@JsonKey(name: 'checkin_enabled')@SqlBoolConverter() final  bool checkinEnabled;
@override@JsonKey(name: 'slack_note_enabled')@SqlBoolConverter() final  bool slackNoteEnabled;
@override@JsonKey(name: 'week_start') final  WeekStart weekStart;
@override@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() final  DateTime? deletedAt;

/// Create a copy of ProfileModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileModelCopyWith<_ProfileModel> get copyWith => __$ProfileModelCopyWithImpl<_ProfileModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProfileModelToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProfileModel&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.timeZone, timeZone) || other.timeZone == timeZone)&&(identical(other.onboardingDone, onboardingDone) || other.onboardingDone == onboardingDone)&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.notifyTaskDefaultMin, notifyTaskDefaultMin) || other.notifyTaskDefaultMin == notifyTaskDefaultMin)&&(identical(other.notifyMorningEnabled, notifyMorningEnabled) || other.notifyMorningEnabled == notifyMorningEnabled)&&(identical(other.notifyMorningTime, notifyMorningTime) || other.notifyMorningTime == notifyMorningTime)&&(identical(other.notifyEveningEnabled, notifyEveningEnabled) || other.notifyEveningEnabled == notifyEveningEnabled)&&(identical(other.notifyEveningTime, notifyEveningTime) || other.notifyEveningTime == notifyEveningTime)&&(identical(other.countdownFormat, countdownFormat) || other.countdownFormat == countdownFormat)&&(identical(other.eveningDumpEnabled, eveningDumpEnabled) || other.eveningDumpEnabled == eveningDumpEnabled)&&(identical(other.newWeekPromptEnabled, newWeekPromptEnabled) || other.newWeekPromptEnabled == newWeekPromptEnabled)&&(identical(other.checkinEnabled, checkinEnabled) || other.checkinEnabled == checkinEnabled)&&(identical(other.slackNoteEnabled, slackNoteEnabled) || other.slackNoteEnabled == slackNoteEnabled)&&(identical(other.weekStart, weekStart) || other.weekStart == weekStart)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,userId,createdAt,updatedAt,displayName,timeZone,onboardingDone,theme,notifyTaskDefaultMin,notifyMorningEnabled,notifyMorningTime,notifyEveningEnabled,notifyEveningTime,countdownFormat,eveningDumpEnabled,newWeekPromptEnabled,checkinEnabled,slackNoteEnabled,weekStart,deletedAt]);
}

@override
String toString() {
    return 'ProfileModel(id: $id, userId: $userId, createdAt: $createdAt, updatedAt: $updatedAt, displayName: $displayName, timeZone: $timeZone, onboardingDone: $onboardingDone, theme: $theme, notifyTaskDefaultMin: $notifyTaskDefaultMin, notifyMorningEnabled: $notifyMorningEnabled, notifyMorningTime: $notifyMorningTime, notifyEveningEnabled: $notifyEveningEnabled, notifyEveningTime: $notifyEveningTime, countdownFormat: $countdownFormat, eveningDumpEnabled: $eveningDumpEnabled, newWeekPromptEnabled: $newWeekPromptEnabled, checkinEnabled: $checkinEnabled, slackNoteEnabled: $slackNoteEnabled, weekStart: $weekStart, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$ProfileModelCopyWith<$Res> implements $ProfileModelCopyWith<$Res> {
  factory _$ProfileModelCopyWith(_ProfileModel value, $Res Function(_ProfileModel) _then) = __$ProfileModelCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(name: 'user_id') String userId,@JsonKey(name: 'created_at')@UtcDateTimeConverter() DateTime createdAt,@JsonKey(name: 'updated_at')@UtcDateTimeConverter() DateTime updatedAt,@JsonKey(name: 'display_name') String? displayName,@JsonKey(name: 'time_zone') String timeZone,@JsonKey(name: 'onboarding_done')@SqlBoolConverter() bool onboardingDone, ThemePreference theme,@JsonKey(name: 'notify_task_default_min') int? notifyTaskDefaultMin,@JsonKey(name: 'notify_morning_enabled')@SqlBoolConverter() bool notifyMorningEnabled,@JsonKey(name: 'notify_morning_time') String notifyMorningTime,@JsonKey(name: 'notify_evening_enabled')@SqlBoolConverter() bool notifyEveningEnabled,@JsonKey(name: 'notify_evening_time') String notifyEveningTime,@JsonKey(name: 'countdown_format') CountdownFormat countdownFormat,@JsonKey(name: 'evening_dump_enabled')@SqlBoolConverter() bool eveningDumpEnabled,@JsonKey(name: 'new_week_prompt_enabled')@SqlBoolConverter() bool newWeekPromptEnabled,@JsonKey(name: 'checkin_enabled')@SqlBoolConverter() bool checkinEnabled,@JsonKey(name: 'slack_note_enabled')@SqlBoolConverter() bool slackNoteEnabled,@JsonKey(name: 'week_start') WeekStart weekStart,@JsonKey(name: 'deleted_at')@NullableUtcDateTimeConverter() DateTime? deletedAt
});




}
/// @nodoc
class __$ProfileModelCopyWithImpl<$Res>
    implements _$ProfileModelCopyWith<$Res> {
  __$ProfileModelCopyWithImpl(this._self, this._then);

  final _ProfileModel _self;
  final $Res Function(_ProfileModel) _then;

/// Create a copy of ProfileModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? createdAt = null,Object? updatedAt = null,Object? displayName = freezed,Object? timeZone = null,Object? onboardingDone = null,Object? theme = null,Object? notifyTaskDefaultMin = freezed,Object? notifyMorningEnabled = null,Object? notifyMorningTime = null,Object? notifyEveningEnabled = null,Object? notifyEveningTime = null,Object? countdownFormat = null,Object? eveningDumpEnabled = null,Object? newWeekPromptEnabled = null,Object? checkinEnabled = null,Object? slackNoteEnabled = null,Object? weekStart = null,Object? deletedAt = freezed,}) {
  return _then(_ProfileModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,timeZone: null == timeZone ? _self.timeZone : timeZone // ignore: cast_nullable_to_non_nullable
as String,onboardingDone: null == onboardingDone ? _self.onboardingDone : onboardingDone // ignore: cast_nullable_to_non_nullable
as bool,theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as ThemePreference,notifyTaskDefaultMin: freezed == notifyTaskDefaultMin ? _self.notifyTaskDefaultMin : notifyTaskDefaultMin // ignore: cast_nullable_to_non_nullable
as int?,notifyMorningEnabled: null == notifyMorningEnabled ? _self.notifyMorningEnabled : notifyMorningEnabled // ignore: cast_nullable_to_non_nullable
as bool,notifyMorningTime: null == notifyMorningTime ? _self.notifyMorningTime : notifyMorningTime // ignore: cast_nullable_to_non_nullable
as String,notifyEveningEnabled: null == notifyEveningEnabled ? _self.notifyEveningEnabled : notifyEveningEnabled // ignore: cast_nullable_to_non_nullable
as bool,notifyEveningTime: null == notifyEveningTime ? _self.notifyEveningTime : notifyEveningTime // ignore: cast_nullable_to_non_nullable
as String,countdownFormat: null == countdownFormat ? _self.countdownFormat : countdownFormat // ignore: cast_nullable_to_non_nullable
as CountdownFormat,eveningDumpEnabled: null == eveningDumpEnabled ? _self.eveningDumpEnabled : eveningDumpEnabled // ignore: cast_nullable_to_non_nullable
as bool,newWeekPromptEnabled: null == newWeekPromptEnabled ? _self.newWeekPromptEnabled : newWeekPromptEnabled // ignore: cast_nullable_to_non_nullable
as bool,checkinEnabled: null == checkinEnabled ? _self.checkinEnabled : checkinEnabled // ignore: cast_nullable_to_non_nullable
as bool,slackNoteEnabled: null == slackNoteEnabled ? _self.slackNoteEnabled : slackNoteEnabled // ignore: cast_nullable_to_non_nullable
as bool,weekStart: null == weekStart ? _self.weekStart : weekStart // ignore: cast_nullable_to_non_nullable
as WeekStart,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
