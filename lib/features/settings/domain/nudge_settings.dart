import 'package:meta/meta.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/week_start.dart';

/// Pure-Dart bundle of the revamp countdown, planning-week, and nudge
/// preferences stored on `public.profiles`.
@immutable
class NudgeSettings {
  const NudgeSettings({
    this.countdownFormat = CountdownFormat.decimal,
    this.eveningDumpEnabled = true,
    this.newWeekPromptEnabled = true,
    this.checkinEnabled = true,
    this.slackNoteEnabled = true,
    this.weekStart = WeekStart.monday,
  });

  factory NudgeSettings.fromProfile(ProfileModel? profile) {
    if (profile == null) return const NudgeSettings();
    return NudgeSettings(
      countdownFormat: profile.countdownFormat,
      eveningDumpEnabled: profile.eveningDumpEnabled,
      newWeekPromptEnabled: profile.newWeekPromptEnabled,
      checkinEnabled: profile.checkinEnabled,
      slackNoteEnabled: profile.slackNoteEnabled,
      weekStart: profile.weekStart,
    );
  }

  final CountdownFormat countdownFormat;
  final bool eveningDumpEnabled;
  final bool newWeekPromptEnabled;
  final bool checkinEnabled;
  final bool slackNoteEnabled;
  final WeekStart weekStart;

  NudgeSettings copyWith({
    CountdownFormat? countdownFormat,
    bool? eveningDumpEnabled,
    bool? newWeekPromptEnabled,
    bool? checkinEnabled,
    bool? slackNoteEnabled,
    WeekStart? weekStart,
  }) {
    return NudgeSettings(
      countdownFormat: countdownFormat ?? this.countdownFormat,
      eveningDumpEnabled: eveningDumpEnabled ?? this.eveningDumpEnabled,
      newWeekPromptEnabled: newWeekPromptEnabled ?? this.newWeekPromptEnabled,
      checkinEnabled: checkinEnabled ?? this.checkinEnabled,
      slackNoteEnabled: slackNoteEnabled ?? this.slackNoteEnabled,
      weekStart: weekStart ?? this.weekStart,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NudgeSettings &&
          countdownFormat == other.countdownFormat &&
          eveningDumpEnabled == other.eveningDumpEnabled &&
          newWeekPromptEnabled == other.newWeekPromptEnabled &&
          checkinEnabled == other.checkinEnabled &&
          slackNoteEnabled == other.slackNoteEnabled &&
          weekStart == other.weekStart;

  @override
  int get hashCode => Object.hash(
    countdownFormat,
    eveningDumpEnabled,
    newWeekPromptEnabled,
    checkinEnabled,
    slackNoteEnabled,
    weekStart,
  );
}
