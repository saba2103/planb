// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProfileModel _$ProfileModelFromJson(Map<String, dynamic> json) =>
    _ProfileModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      createdAt: const UtcDateTimeConverter().fromJson(
        json['created_at'] as String,
      ),
      updatedAt: const UtcDateTimeConverter().fromJson(
        json['updated_at'] as String,
      ),
      displayName: json['display_name'] as String?,
      timeZone: json['time_zone'] as String? ?? 'UTC',
      onboardingDone: json['onboarding_done'] == null
          ? false
          : const SqlBoolConverter().fromJson(json['onboarding_done']),
      theme:
          $enumDecodeNullable(_$ThemePreferenceEnumMap, json['theme']) ??
          ThemePreference.system,
      notifyTaskDefaultMin:
          (json['notify_task_default_min'] as num?)?.toInt() ?? 10,
      notifyMorningEnabled: json['notify_morning_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['notify_morning_enabled']),
      notifyMorningTime: json['notify_morning_time'] as String? ?? '08:00:00',
      notifyEveningEnabled: json['notify_evening_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['notify_evening_enabled']),
      notifyEveningTime: json['notify_evening_time'] as String? ?? '20:00:00',
      countdownFormat:
          $enumDecodeNullable(
            _$CountdownFormatEnumMap,
            json['countdown_format'],
          ) ??
          CountdownFormat.decimal,
      eveningDumpEnabled: json['evening_dump_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['evening_dump_enabled']),
      newWeekPromptEnabled: json['new_week_prompt_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['new_week_prompt_enabled']),
      checkinEnabled: json['checkin_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['checkin_enabled']),
      slackNoteEnabled: json['slack_note_enabled'] == null
          ? true
          : const SqlBoolConverter().fromJson(json['slack_note_enabled']),
      weekStart:
          $enumDecodeNullable(_$WeekStartEnumMap, json['week_start']) ??
          WeekStart.monday,
      deletedAt: const NullableUtcDateTimeConverter().fromJson(
        json['deleted_at'] as String?,
      ),
    );

Map<String, dynamic> _$ProfileModelToJson(
  _ProfileModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'created_at': const UtcDateTimeConverter().toJson(instance.createdAt),
  'updated_at': const UtcDateTimeConverter().toJson(instance.updatedAt),
  'display_name': instance.displayName,
  'time_zone': instance.timeZone,
  'onboarding_done': const SqlBoolConverter().toJson(instance.onboardingDone),
  'theme': _$ThemePreferenceEnumMap[instance.theme]!,
  'notify_task_default_min': instance.notifyTaskDefaultMin,
  'notify_morning_enabled': const SqlBoolConverter().toJson(
    instance.notifyMorningEnabled,
  ),
  'notify_morning_time': instance.notifyMorningTime,
  'notify_evening_enabled': const SqlBoolConverter().toJson(
    instance.notifyEveningEnabled,
  ),
  'notify_evening_time': instance.notifyEveningTime,
  'countdown_format': _$CountdownFormatEnumMap[instance.countdownFormat]!,
  'evening_dump_enabled': const SqlBoolConverter().toJson(
    instance.eveningDumpEnabled,
  ),
  'new_week_prompt_enabled': const SqlBoolConverter().toJson(
    instance.newWeekPromptEnabled,
  ),
  'checkin_enabled': const SqlBoolConverter().toJson(instance.checkinEnabled),
  'slack_note_enabled': const SqlBoolConverter().toJson(
    instance.slackNoteEnabled,
  ),
  'week_start': _$WeekStartEnumMap[instance.weekStart]!,
  'deleted_at': const NullableUtcDateTimeConverter().toJson(instance.deletedAt),
};

const _$ThemePreferenceEnumMap = {
  ThemePreference.light: 'light',
  ThemePreference.dark: 'dark',
  ThemePreference.system: 'system',
};

const _$CountdownFormatEnumMap = {
  CountdownFormat.decimal: 'decimal',
  CountdownFormat.hm: 'hm',
  CountdownFormat.off: 'off',
};

const _$WeekStartEnumMap = {
  WeekStart.monday: 'monday',
  WeekStart.sunday: 'sunday',
};
