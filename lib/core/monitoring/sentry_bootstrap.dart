import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Scrubs forbidden user-authored text keys (task, todo, dump titles, emails,
/// transcripts, display names) from an outgoing [SentryEvent] before shipping.
///
/// Privacy rule (AGENTS.md): Sentry reports must never carry user titles or
/// personal free text.
SentryEvent scrubSentryEvent(SentryEvent event, Hint hint) {
  if (event.user != null) {
    event.user = SentryUser(id: event.user!.id);
  }

  final rawTags = event.tags;
  if (rawTags != null && rawTags.isNotEmpty) {
    final cleanedTags = <String, String>{};
    for (final entry in rawTags.entries) {
      if (isAllowedAnalyticsPropertyKey(entry.key)) {
        cleanedTags[entry.key] = entry.value;
      }
    }
    event.tags = cleanedTags;
  }

  final rawBreadcrumbs = event.breadcrumbs;
  if (rawBreadcrumbs != null && rawBreadcrumbs.isNotEmpty) {
    event.breadcrumbs = rawBreadcrumbs
        .map((crumb) {
          final data = crumb.data;
          if (data == null || data.isEmpty) return crumb;
          final filteredData = <String, dynamic>{};
          for (final entry in data.entries) {
            if (isAllowedAnalyticsPropertyKey(entry.key)) {
              filteredData[entry.key] = entry.value;
            }
          }
          return Breadcrumb(
            message: crumb.message,
            category: crumb.category,
            level: crumb.level,
            type: crumb.type,
            timestamp: crumb.timestamp,
            data: filteredData,
          );
        })
        .toList(growable: false);
  }

  return event;
}

/// Initializes Sentry crash and error reporting from [AppConfig].
///
/// Sets `release` (`planb@<version>+<build>`), `dist`, and `environment` tags
/// so uploaded Web source maps, iOS dSYMs, and Android obfuscation symbols
/// symbolicate stack traces accurately.
///
/// When `SENTRY_DSN` is omitted or still set to a placeholder, [appRunner]
/// executes directly without initializing remote error shipping.
Future<void> runWithSentry({
  required AppConfig config,
  required FutureOr<void> Function() appRunner,
}) async {
  if (!config.hasSentryDsn) {
    await appRunner();
    return;
  }

  await SentryFlutter.init((options) {
    options
      ..dsn = config.sentryDsn
      ..environment = config.environment
      ..release = config.effectiveSentryRelease
      ..dist = config.buildNumber
      ..sendDefaultPii = false
      ..attachStacktrace = true
      ..tracesSampleRate = config.isProduction ? 0.2 : 1.0
      ..beforeSend = scrubSentryEvent
      ..debug = kDebugMode;
  }, appRunner: appRunner);
}

/// Scopes Sentry reports to the Supabase [userId] only (never email, name, or
/// IP address), or clears user scope when [userId] is `null`.
Future<void> syncSentryUser(String? userId) async {
  if (!Sentry.isEnabled) return;
  final trimmed = userId?.trim();
  await Sentry.configureScope((scope) {
    if (trimmed == null || trimmed.isEmpty) {
      unawaited(scope.setUser(null));
    } else {
      unawaited(scope.setUser(SentryUser(id: trimmed)));
    }
  });
}

/// Reports a non-fatal exception to Sentry if initialized; no-op otherwise.
///
/// Never include task, todo, or dump task titles in [context].
Future<void> reportError(
  Object error,
  StackTrace stackTrace, {
  String? context,
}) async {
  if (!Sentry.isEnabled) {
    if (kDebugMode) {
      debugPrint('[PlanB Error${context == null ? '' : ':$context'}] $error');
    }
    return;
  }

  await Sentry.captureException(
    error,
    stackTrace: stackTrace,
    withScope: context == null
        ? null
        : (scope) {
            unawaited(scope.setTag('planb_context', context));
          },
  );
}

/// Synthetic exception thrown by [sendSentryTestException] to verify readable
/// symbolicated stack traces on Android, iOS, and Web.
class PlanBSentryVerificationException implements Exception {
  const PlanBSentryVerificationException(this.platform);

  final String platform;

  @override
  String toString() =>
      'PlanBSentryVerificationException: synthetic test error ($platform)';
}

/// Captures a synthetic test exception in Sentry (with zero PII) to verify
/// end-to-end crash delivery and symbolication on Android, iOS, and Web.
///
/// Returns `true` when Sentry was enabled and accepted the event.
Future<bool> sendSentryTestException({required String platform}) async {
  if (!Sentry.isEnabled) return false;
  try {
    throw PlanBSentryVerificationException(platform);
  } on PlanBSentryVerificationException catch (error, stackTrace) {
    await Sentry.captureException(
      error,
      stackTrace: stackTrace,
      withScope: (scope) {
        unawaited(scope.setTag('planb_context', 'sentry_verification'));
        unawaited(scope.setTag('planb_platform', platform));
      },
    );
    return true;
  }
}
