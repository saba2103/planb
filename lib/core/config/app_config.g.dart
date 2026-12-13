// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppConfig _$AppConfigFromJson(Map<String, dynamic> json) => _AppConfig(
  environment: json['environment'] as String,
  supabaseUrl: json['supabaseUrl'] as String,
  supabaseAnonKey: json['supabaseAnonKey'] as String,
  powerSyncUrl: json['powerSyncUrl'] as String,
  posthogKey: json['posthogKey'] as String,
  sentryDsn: json['sentryDsn'] as String,
  googleWebClientId: json['googleWebClientId'] as String,
  googleIosClientId: json['googleIosClientId'] as String,
  posthogHost: json['posthogHost'] as String? ?? 'https://us.i.posthog.com',
  appVersion: json['appVersion'] as String? ?? '1.0.0',
  buildNumber: json['buildNumber'] as String? ?? '1',
  sentryReleaseOverride: json['sentryReleaseOverride'] as String? ?? '',
);

Map<String, dynamic> _$AppConfigToJson(_AppConfig instance) =>
    <String, dynamic>{
      'environment': instance.environment,
      'supabaseUrl': instance.supabaseUrl,
      'supabaseAnonKey': instance.supabaseAnonKey,
      'powerSyncUrl': instance.powerSyncUrl,
      'posthogKey': instance.posthogKey,
      'sentryDsn': instance.sentryDsn,
      'googleWebClientId': instance.googleWebClientId,
      'googleIosClientId': instance.googleIosClientId,
      'posthogHost': instance.posthogHost,
      'appVersion': instance.appVersion,
      'buildNumber': instance.buildNumber,
      'sentryReleaseOverride': instance.sentryReleaseOverride,
    };
