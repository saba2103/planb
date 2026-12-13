import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Initializes Sentry crash and error reporting from [AppConfig.sentryDsn].
///
/// When `SENTRY_DSN` is omitted or still set to a placeholder (e.g. local
/// development before staging/prod keys exist), [appRunner] executes directly
/// without initializing remote error shipping.
///
/// Privacy rule (AGENTS.md): `sendDefaultPii` is always disabled and callers
/// must never attach task, todo, or dump task titles to error extras.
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
      ..sendDefaultPii = false
      ..tracesSampleRate = config.isProduction ? 0.2 : 1.0
      ..debug = kDebugMode;
  }, appRunner: appRunner);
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
