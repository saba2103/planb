import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence boundary for the user's "Share usage data" analytics consent
/// toggle (`Settings -> Privacy & Data`).
abstract class AnalyticsConsentStore {
  const AnalyticsConsentStore();

  Future<bool> readShareUsageData();

  Future<void> writeShareUsageData({required bool enabled});
}

/// Production [AnalyticsConsentStore] backed by `SharedPreferencesAsync`.
///
/// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
/// and lazily resolves `SharedPreferencesAsync` inside `try/catch` so widget
/// tests and environments without a registered platform plugin never crash.
class SharedPreferencesAnalyticsConsentStore extends AnalyticsConsentStore {
  SharedPreferencesAnalyticsConsentStore({this.preferences});

  static const String preferenceKey = 'planb_share_usage_data_v1';

  final SharedPreferencesAsync? preferences;
  SharedPreferencesAsync? _cached;

  SharedPreferencesAsync _resolvePreferences() {
    return preferences ?? (_cached ??= SharedPreferencesAsync());
  }

  @override
  Future<bool> readShareUsageData() async {
    try {
      final stored = await _resolvePreferences().getBool(preferenceKey);
      return stored ?? kDefaultShareUsageData;
    } on Object {
      return kDefaultShareUsageData;
    }
  }

  @override
  Future<void> writeShareUsageData({required bool enabled}) async {
    try {
      await _resolvePreferences().setBool(preferenceKey, enabled);
    } on Object {
      // Never block UI toggle if local preference storage is unavailable.
    }
  }
}

/// In-memory [AnalyticsConsentStore] for unit, widget, and integration tests.
class InMemoryAnalyticsConsentStore extends AnalyticsConsentStore {
  InMemoryAnalyticsConsentStore({bool initialValue = kDefaultShareUsageData})
    : _value = initialValue;

  bool _value;

  bool get currentValue => _value;

  @override
  Future<bool> readShareUsageData() async => _value;

  @override
  Future<void> writeShareUsageData({required bool enabled}) async {
    _value = enabled;
  }
}
