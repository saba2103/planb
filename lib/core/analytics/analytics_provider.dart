import 'dart:async';

import 'package:planb/core/analytics/analytics_consent_store.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/analytics/posthog_planb_analytics.dart';
import 'package:planb/core/config/app_config_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_provider.g.dart';

/// Persistence store for the "Share usage data" Settings toggle.
/// Override in tests with [InMemoryAnalyticsConsentStore].
@Riverpod(keepAlive: true)
AnalyticsConsentStore analyticsConsentStore(Ref ref) {
  return SharedPreferencesAnalyticsConsentStore();
}

/// Reactive state of the Settings "Share usage data" toggle.
///
/// Defaults to [kDefaultShareUsageData] (`false` per deferred decision D10)
/// until hydrated from [analyticsConsentStoreProvider].
@Riverpod(keepAlive: true)
class AnalyticsConsentController extends _$AnalyticsConsentController {
  bool _hydrated = false;

  bool get isHydrated => _hydrated;

  @override
  bool build() {
    unawaited(_hydrate());
    return kDefaultShareUsageData;
  }

  Future<void> _hydrate() async {
    final store = ref.read(analyticsConsentStoreProvider);
    final stored = await store.readShareUsageData();
    if (!ref.mounted) return;
    _hydrated = true;
    state = stored;
    ref.read(planBAnalyticsProvider).setEnabled(enabled: stored);
  }

  /// Updates and persists the user's "Share usage data" preference.
  Future<void> setShareUsageData({required bool enabled}) async {
    state = enabled;
    final analytics = ref.read(planBAnalyticsProvider);
    if (enabled) {
      analytics
        ..setEnabled(enabled: true)
        ..trackSettingsChanged(settingKey: 'share_usage_data', value: 'true');
    } else {
      analytics.setEnabled(enabled: false);
    }
    await ref
        .read(analyticsConsentStoreProvider)
        .writeShareUsageData(enabled: enabled);
  }
}

/// Provides the active [PlanBAnalytics] sink.
///
/// Uses [PostHogPlanBAnalytics] whenever `POSTHOG_KEY` is configured via
/// `--dart-define-from-file`; otherwise returns [NoOpPlanBAnalytics].
@Riverpod(keepAlive: true)
PlanBAnalytics planBAnalytics(Ref ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasPosthogKey) {
    return const NoOpPlanBAnalytics();
  }
  return PostHogPlanBAnalytics(config: config);
}
