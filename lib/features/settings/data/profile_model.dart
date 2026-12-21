import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/domain/week_start.dart';

part 'profile_model.freezed.dart';
part 'profile_model.g.dart';

/// Database record for `public.profiles`.
@Freezed(fromJson: true, toJson: true)
abstract class ProfileModel with _$ProfileModel {
  const factory ProfileModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'display_name') String? displayName,
    @JsonKey(name: 'time_zone') @Default('UTC') String timeZone,
    @JsonKey(name: 'onboarding_done')
    @SqlBoolConverter()
    @Default(false)
    bool onboardingDone,
    @Default(ThemePreference.system) ThemePreference theme,
    @JsonKey(name: 'notify_task_default_min')
    @Default(10)
    int? notifyTaskDefaultMin,
    @JsonKey(name: 'notify_morning_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool notifyMorningEnabled,
    @JsonKey(name: 'notify_morning_time')
    @Default('08:00:00')
    String notifyMorningTime,
    @JsonKey(name: 'notify_evening_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool notifyEveningEnabled,
    @JsonKey(name: 'notify_evening_time')
    @Default('20:00:00')
    String notifyEveningTime,
    @JsonKey(name: 'countdown_format')
    @Default(CountdownFormat.decimal)
    CountdownFormat countdownFormat,
    @JsonKey(name: 'evening_dump_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool eveningDumpEnabled,
    @JsonKey(name: 'new_week_prompt_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool newWeekPromptEnabled,
    @JsonKey(name: 'checkin_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool checkinEnabled,
    @JsonKey(name: 'slack_note_enabled')
    @SqlBoolConverter()
    @Default(true)
    bool slackNoteEnabled,
    @JsonKey(name: 'week_start') @Default(WeekStart.monday) WeekStart weekStart,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _ProfileModel;

  const ProfileModel._();

  factory ProfileModel.fromJson(Map<String, Object?> json) {
    final parsed = _$ProfileModelFromJson(json);
    if (json.containsKey('notify_task_default_min') &&
        json['notify_task_default_min'] == null) {
      return parsed.copyWith(notifyTaskDefaultMin: null);
    }
    return parsed;
  }

  bool get isDeleted => deletedAt != null;
}
