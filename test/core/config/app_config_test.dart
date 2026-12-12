import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/config/app_config_provider.dart';

void main() {
  group('AppConfig', () {
    test('fromEnvironment defaults to staging with empty strings', () {
      final config = AppConfig.fromEnvironment();

      expect(config.environment, 'staging');
      expect(config.isStaging, isTrue);
      expect(config.isProduction, isFalse);
      expect(config.supabaseUrl, isEmpty);
      expect(config.supabaseAnonKey, isEmpty);
      expect(config.powerSyncUrl, isEmpty);
      expect(config.posthogKey, isEmpty);
      expect(config.sentryDsn, isEmpty);
      expect(config.googleWebClientId, isEmpty);
      expect(config.googleIosClientId, isEmpty);
    });

    test('supports JSON serialization and value equality', () {
      const config = AppConfig(
        environment: 'prod',
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'anon-key',
        powerSyncUrl: 'https://example.powersync.journeyapps.com',
        posthogKey: 'phc_test',
        sentryDsn: 'https://key@o0.ingest.sentry.io/0',
        googleWebClientId: 'web-client-id',
        googleIosClientId: 'ios-client-id',
      );

      expect(config.isProduction, isTrue);
      expect(config.isStaging, isFalse);

      final roundTripped = AppConfig.fromJson(config.toJson());
      expect(roundTripped, equals(config));
    });

    test('appConfigProvider exposes AppConfig.fromEnvironment()', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(appConfigProvider), AppConfig.fromEnvironment());
    });
  });
}
