import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/config/app_config_provider.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';

/// Resolves a short, privacy-safe platform tag (`web`, `ios`, `android`, etc.)
/// for analytics events.
String currentAnalyticsPlatformName() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'macos',
    TargetPlatform.windows => 'windows',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'fuchsia',
  };
}

/// Bridges app lifecycle, auth identity (Supabase user ID only), Settings
/// "Share usage data" consent, PostHog analytics, and Sentry user scoping.
class AnalyticsLifecycleHost extends ConsumerStatefulWidget {
  const AnalyticsLifecycleHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AnalyticsLifecycleHost> createState() =>
      _AnalyticsLifecycleHostState();
}

class _AnalyticsLifecycleHostState extends ConsumerState<AnalyticsLifecycleHost>
    with WidgetsBindingObserver {
  bool _trackedInitialOpen = false;
  bool _wasPaused = false;
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final enabled = ref.read(analyticsConsentControllerProvider);
      ref.read(planBAnalyticsProvider).setEnabled(enabled: enabled);
      final user = ref.read(authUserStreamProvider).asData?.value;
      _syncAuthIdentity(user);
      _trackOpenIfNeeded(isResume: false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasPaused = true;
    } else if (state == AppLifecycleState.resumed && _wasPaused) {
      _wasPaused = false;
      _trackOpenIfNeeded(isResume: true);
    }
  }

  void _trackOpenIfNeeded({required bool isResume}) {
    if (!isResume && _trackedInitialOpen) return;
    if (!isResume) {
      _trackedInitialOpen = true;
    }
    final config = ref.read(appConfigProvider);
    final isSignedIn = ref.read(authUserStreamProvider).asData?.value != null;
    ref
        .read(planBAnalyticsProvider)
        .trackAppOpened(
          platform: currentAnalyticsPlatformName(),
          environment: config.environment,
          isSignedIn: isSignedIn,
          isResume: isResume,
        );
  }

  void _syncAuthIdentity(AuthUser? user) {
    final analytics = ref.read(planBAnalyticsProvider);
    if (user == null) {
      if (_lastUserId != null) {
        _lastUserId = null;
        analytics.reset();
        unawaited(syncSentryUser(null));
      }
      return;
    }
    if (_lastUserId != user.id) {
      _lastUserId = user.id;
      // Strictly Supabase user ID only — never email or name.
      analytics.identify(user.id);
      unawaited(syncSentryUser(user.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep consent controller alive and synchronized with PlanBAnalytics.
    ref
      ..listen<bool>(analyticsConsentControllerProvider, (previous, next) {
        ref.read(planBAnalyticsProvider).setEnabled(enabled: next);
      })
      ..listen<AsyncValue<AuthUser?>>(authUserStreamProvider, (previous, next) {
        if (!next.hasValue) return;
        _syncAuthIdentity(next.value);
      });

    return widget.child;
  }
}
