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
  }) = _AppConfig;

  const AppConfig._();

  /// Reads compile-time environment variables supplied via
  /// `--dart-define-from-file=env/<env>.json`.
  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      environment: String.fromEnvironment('APP_ENV', defaultValue: 'staging'),
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      powerSyncUrl: String.fromEnvironment('POWERSYNC_URL'),
      posthogKey: String.fromEnvironment('POSTHOG_KEY'),
      sentryDsn: String.fromEnvironment('SENTRY_DSN'),
      googleWebClientId: String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      googleIosClientId: String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
    );
  }

  factory AppConfig.fromJson(Map<String, Object?> json) =>
      _$AppConfigFromJson(json);

  bool get isProduction => environment == 'prod';

  bool get isStaging => environment == 'staging';
}
