import 'package:planb/core/time/fresh_start.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Production [FreshStartStore] backed by `SharedPreferencesAsync`.
///
/// Persists seen fresh-start period keys (`week:YYYY-MM-DD`, `month:YYYY-MM`)
/// locally on-device so dismissing `"A fresh week"` hides it for the rest of
/// that period across app restarts, including offline. Falls back gracefully
/// when platform preferences are unavailable (e.g. headless widget tests).
class SharedPreferencesFreshStartStore implements FreshStartStore {
  SharedPreferencesFreshStartStore({this.preferences});

  static const String preferenceKey = 'planb_fresh_start_seen_periods_v1';

  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _cached;

  SharedPreferencesAsync _resolvePreferences() {
    return preferences ?? (_cached ??= SharedPreferencesAsync());
  }

  @override
  Future<Set<String>> loadSeenPeriodKeys() async {
    try {
      final stored = await _resolvePreferences().getStringList(preferenceKey);
      if (stored == null) return const <String>{};
      return Set<String>.unmodifiable(stored);
    } on Object {
      return const <String>{};
    }
  }

  @override
  Future<void> markPeriodsSeen(Iterable<String> periodKeys) async {
    final incoming = periodKeys.where((k) => k.trim().isNotEmpty).toSet();
    if (incoming.isEmpty) return;
    try {
      final prefs = _resolvePreferences();
      final existing = await prefs.getStringList(preferenceKey) ?? <String>[];
      final merged = <String>{...existing, ...incoming};
      // Keep the stored list bounded to recent periods (last 24 keys).
      final sorted = merged.toList()..sort();
      final bounded = sorted.length > 24
          ? sorted.sublist(sorted.length - 24)
          : sorted;
      await prefs.setStringList(preferenceKey, bounded);
    } on Object {
      // Never block Home UI if local preference storage is unavailable.
    }
  }
}
