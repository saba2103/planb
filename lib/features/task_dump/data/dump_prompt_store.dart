import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On-device dates for Task Dump's dismissable prompts.
@immutable
class DumpPromptDates {
  const DumpPromptDates({this.reviewHiddenOn, this.eveningDismissedOn});

  static const DumpPromptDates none = DumpPromptDates();

  /// Day the review card's "Later" was tapped; hidden until the next day.
  final DateTime? reviewHiddenOn;

  /// Evening the evening dump card's "Not tonight" was tapped.
  final DateTime? eveningDismissedOn;

  bool isReviewHidden(DateTime today) =>
      reviewHiddenOn != null && isSameCalendarDate(reviewHiddenOn!, today);

  bool isEveningDismissed(DateTime evening) =>
      eveningDismissedOn != null &&
      isSameCalendarDate(eveningDismissedOn!, evening);
}

/// Persists [DumpPromptDates] locally (offline, per device).
abstract interface class DumpPromptStore {
  Future<DumpPromptDates> load();
  Future<void> save(DumpPromptDates dates);
}

/// `SharedPreferencesAsync`-backed store. Falls back silently when platform
/// preferences are unavailable (e.g. headless widget tests).
class SharedPreferencesDumpPromptStore implements DumpPromptStore {
  SharedPreferencesDumpPromptStore({this.preferences});

  static const String reviewKey = 'planb_dump_review_hidden_on_v1';
  static const String eveningKey = 'planb_evening_dump_dismissed_on_v1';

  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _cached;

  SharedPreferencesAsync get _prefs =>
      preferences ?? (_cached ??= SharedPreferencesAsync());

  @override
  Future<DumpPromptDates> load() async {
    try {
      return DumpPromptDates(
        reviewHiddenOn: _parse(await _prefs.getString(reviewKey)),
        eveningDismissedOn: _parse(await _prefs.getString(eveningKey)),
      );
    } on Object {
      return DumpPromptDates.none;
    }
  }

  @override
  Future<void> save(DumpPromptDates dates) async {
    try {
      await _write(reviewKey, dates.reviewHiddenOn);
      await _write(eveningKey, dates.eveningDismissedOn);
    } on Object {
      // Never block Task Dump if local preferences are unavailable.
    }
  }

  Future<void> _write(String key, DateTime? date) async {
    if (date == null) {
      await _prefs.remove(key);
    } else {
      await _prefs.setString(key, formatIsoDate(date));
    }
  }

  static DateTime? _parse(String? raw) {
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw);
    return parsed == null ? null : dateOnly(parsed);
  }
}

/// In-memory store for tests.
class InMemoryDumpPromptStore implements DumpPromptStore {
  InMemoryDumpPromptStore([this.dates = DumpPromptDates.none]);

  DumpPromptDates dates;

  @override
  Future<DumpPromptDates> load() async => dates;

  @override
  Future<void> save(DumpPromptDates dates) async => this.dates = dates;
}
