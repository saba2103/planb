import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/analytics/posthog_web_init.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Thin abstraction over `posthog_flutter` so [PostHogPlanBAnalytics] can be
/// thoroughly unit-tested without native platform channels.
abstract class PostHogClientAdapter {
  const PostHogClientAdapter();

  Future<void> setup({
    required String apiKey,
    required String host,
    required bool debug,
  });

  Future<void> capture({
    required String eventName,
    required Map<String, Object> properties,
  });

  Future<void> identify({required String userId});

  Future<void> reset();

  Future<void> optIn();

  Future<void> optOut();
}

/// Production [PostHogClientAdapter] backed by `posthog_flutter`.
class FlutterPostHogClientAdapter extends PostHogClientAdapter {
  const FlutterPostHogClientAdapter();

  @override
  Future<void> setup({
    required String apiKey,
    required String host,
    required bool debug,
  }) async {
    if (kIsWeb) {
      await ensurePostHogWebInitialized(apiKey: apiKey, host: host);
    }

    final config = PostHogConfig(apiKey)
      ..host = host
      ..debug = debug
      ..captureApplicationLifecycleEvents = false
      ..preloadFeatureFlags = false
      ..sendFeatureFlagEvent = false
      ..personProfiles = PostHogPersonProfiles.identifiedOnly
      ..optOut = false
      ..beforeSend = [
        (event) {
          final current = event.properties;
          if (current != null) {
            final cleaned = <String, Object>{};
            for (final entry in current.entries) {
              if (entry.key.startsWith(r'$') ||
                  isAllowedAnalyticsPropertyKey(entry.key)) {
                cleaned[entry.key] = entry.value;
              }
            }
            event.properties = cleaned;
          }
          return event;
        },
      ];

    await Posthog().setup(config);
  }

  @override
  Future<void> capture({
    required String eventName,
    required Map<String, Object> properties,
  }) {
    return Posthog().capture(eventName: eventName, properties: properties);
  }

  @override
  Future<void> identify({required String userId}) {
    // Strictly pass Supabase userId ONLY — never email, display name, or PII.
    return Posthog().identify(userId: userId);
  }

  @override
  Future<void> reset() => Posthog().reset();

  @override
  Future<void> optIn() => Posthog().optIn();

  @override
  Future<void> optOut() => Posthog().optOut();
}

/// Production [PlanBAnalytics] implementation backed by PostHog.
///
/// Guarantees:
/// - Zero SDK initialization or network activity while disabled (default OFF
///   per D10) or when `POSTHOG_KEY` is missing/placeholder.
/// - Every event passes through [sanitizeAnalyticsProperties] so task, todo,
///   and dump titles can never leave the device.
/// - Users are identified strictly by Supabase user ID only.
class PostHogPlanBAnalytics extends PlanBAnalytics {
  PostHogPlanBAnalytics({
    required this.config,
    this.client = const FlutterPostHogClientAdapter(),
    bool initialEnabled = kDefaultShareUsageData,
  }) : _enabled = initialEnabled;

  final AppConfig config;
  final PostHogClientAdapter client;

  bool _enabled;
  bool _initialized = false;
  Future<void>? _initFuture;
  String? _pendingUserId;
  String? _lastIdentifiedUserId;

  bool get isEnabled => _enabled;
  bool get isInitialized => _initialized;

  @override
  void setEnabled({required bool enabled}) {
    if (_enabled == enabled) return;
    _enabled = enabled;
    if (!config.hasPosthogKey) return;

    if (enabled) {
      unawaited(_enableAndSyncIdentity());
    } else if (_initialized) {
      unawaited(_safeCall(client.optOut));
    }
  }

  @override
  void identify(String userId) {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) return;
    _pendingUserId = trimmed;
    if (!_enabled || !config.hasPosthogKey) return;
    if (_lastIdentifiedUserId == trimmed && _initialized) return;
    unawaited(_identifyWhenReady(trimmed));
  }

  @override
  void reset() {
    _pendingUserId = null;
    _lastIdentifiedUserId = null;
    if (!_initialized) return;
    unawaited(_safeCall(client.reset));
  }

  @override
  void track(String event, Map<String, Object?> properties) {
    if (!_enabled || !config.hasPosthogKey) return;
    final trimmedEvent = event.trim();
    if (trimmedEvent.isEmpty) return;
    final sanitized = sanitizeAnalyticsProperties(properties);
    unawaited(_captureWhenReady(trimmedEvent, sanitized));
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    final future = _safeCall(() async {
      await client.setup(
        apiKey: config.posthogKey,
        host: config.posthogHost,
        debug: kDebugMode,
      );
      _initialized = true;
    });
    _initFuture = future;
    await future;
    if (!_initialized) {
      _initFuture = null;
    }
  }

  Future<void> _enableAndSyncIdentity() async {
    await _ensureInitialized();
    if (!_initialized || !_enabled) return;
    await _safeCall(client.optIn);
    final userId = _pendingUserId;
    if (userId != null && _enabled) {
      await _identifyWhenReady(userId);
    }
  }

  Future<void> _identifyWhenReady(String userId) async {
    await _ensureInitialized();
    if (!_initialized || !_enabled) return;
    if (_lastIdentifiedUserId == userId) return;
    await _safeCall(() async {
      await client.identify(userId: userId);
      _lastIdentifiedUserId = userId;
    });
  }

  Future<void> _captureWhenReady(
    String eventName,
    Map<String, Object> properties,
  ) async {
    await _ensureInitialized();
    if (!_initialized || !_enabled) return;
    await _safeCall(
      () => client.capture(eventName: eventName, properties: properties),
    );
  }

  Future<void> _safeCall(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Analytics must never interrupt or crash user flows.
    }
  }
}
