import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_config.freezed.dart';
part 'app_config.g.dart';

/// Environment configuration injected via `--dart-define-from-file`.
///
/// Values come from `env/staging.json` or `env/prod.json` (gitignored).
/// See `env/staging.example.json` and `env/prod.example.json` for the keys.
@freezed
abstract class AppConfig with _$AppConfig {
  const factory AppConfig({
    required String environment,
    required String supabaseUrl,
    required String supabaseAnonKey,
    required String powerSyncUrl,
    required String posthogKey,
    required String sentryDsn,
    required String googleWebClientId,
    required String googleIosClientId,
    @Default('https://us.i.posthog.com') String posthogHost,
    @Default('1.0.0') String appVersion,
    @Default('1') String buildNumber,
    @Default('') String sentryReleaseOverride,
  }) = _AppConfig;

  const AppConfig._();

  /// Reads compile-time environment variables supplied via
  /// `--dart-define-from-file=env/<env>.json`.
  factory AppConfig.fromEnvironment() {
    const rawHost = String.fromEnvironment('POSTHOG_HOST');
    const rawVersion = String.fromEnvironment('APP_VERSION');
    const rawBuild = String.fromEnvironment('APP_BUILD_NUMBER');
    const rawRelease = String.fromEnvironment('SENTRY_RELEASE');
    return AppConfig(
      environment: const String.fromEnvironment(
        'APP_ENV',
        defaultValue: 'staging',
      ),
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
      powerSyncUrl: const String.fromEnvironment('POWERSYNC_URL'),
      posthogKey: const String.fromEnvironment('POSTHOG_KEY'),
      posthogHost: rawHost.isEmpty ? 'https://us.i.posthog.com' : rawHost,
      sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
      googleWebClientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      googleIosClientId: const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
      appVersion: rawVersion.isEmpty ? '1.0.0' : rawVersion,
      buildNumber: rawBuild.isEmpty ? '1' : rawBuild,
      // ignore: avoid_redundant_argument_values, String.fromEnvironment varies at build time.
      sentryReleaseOverride: rawRelease,
    );
  }

  factory AppConfig.fromJson(Map<String, Object?> json) =>
      _$AppConfigFromJson(json);

  bool get isProduction => environment == 'prod';

  bool get isStaging => environment == 'staging';

  static bool _isPlaceholder(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return true;
    final lower = trimmed.toLowerCase();
    return lower.contains('your-staging-') ||
        lower.contains('your-prod-') ||
        lower.contains('your-staging') ||
        lower.contains('your-prod') ||
        lower.contains('your_staging') ||
        lower.contains('your_prod');
  }

  /// True when both [supabaseUrl] and [supabaseAnonKey] are non-placeholder
  /// values usable with `Supabase.initialize`.
  bool get hasSupabaseConfig =>
      !_isPlaceholder(supabaseUrl) && !_isPlaceholder(supabaseAnonKey);

  /// True when [powerSyncUrl] is configured to a real PowerSync instance.
  bool get hasPowerSyncConfig => !_isPlaceholder(powerSyncUrl);

  /// True when [posthogKey] is configured to a real PostHog project token.
  bool get hasPosthogKey => !_isPlaceholder(posthogKey);

  /// True when [sentryDsn] is configured to a real Sentry DSN.
  bool get hasSentryDsn => !_isPlaceholder(sentryDsn);

  /// True when [googleWebClientId] is configured.
  bool get hasGoogleWebClientId => !_isPlaceholder(googleWebClientId);

  /// True when [googleIosClientId] is configured.
  bool get hasGoogleIosClientId => !_isPlaceholder(googleIosClientId);

  /// Effective Sentry release identifier (`planb@<version>+<build>` unless
  /// explicitly overridden via `SENTRY_RELEASE`).
  String get effectiveSentryRelease {
    final override = sentryReleaseOverride.trim();
    if (override.isNotEmpty) return override;
    final version = appVersion.trim().isEmpty ? '1.0.0' : appVersion.trim();
    final build = buildNumber.trim().isEmpty ? '1' : buildNumber.trim();
    return 'planb@$version+$build';
  }
}
