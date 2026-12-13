import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  group('Sentry release config & privacy scrubber', () {
    test(
      'AppConfig computes effectiveSentryRelease and respects overrides',
      () {
        const defaultConfig = AppConfig(
          environment: 'staging',
          supabaseUrl: '',
          supabaseAnonKey: '',
          powerSyncUrl: '',
          posthogKey: '',
          sentryDsn: '',
          googleWebClientId: '',
          googleIosClientId: '',
          appVersion: '1.2.3',
          buildNumber: '42',
        );
        expect(defaultConfig.effectiveSentryRelease, 'planb@1.2.3+42');

        const overridden = AppConfig(
          environment: 'prod',
          supabaseUrl: '',
          supabaseAnonKey: '',
          powerSyncUrl: '',
          posthogKey: 'phc_live_abc',
          sentryDsn: 'https://abc@o0.ingest.sentry.io/1',
          googleWebClientId: '',
          googleIosClientId: '',
          sentryReleaseOverride: 'planb@2.0.0+99',
        );
        expect(overridden.effectiveSentryRelease, 'planb@2.0.0+99');
        expect(overridden.hasPosthogKey, isTrue);
        expect(overridden.hasSentryDsn, isTrue);
      },
    );

    test('scrubSentryEvent keeps only user id and removes forbidden keys', () {
      final rawEvent = SentryEvent(
        user: SentryUser(
          id: 'supabase-uid-99',
          email: 'saba@planb.app',
          username: 'Saba',
          ipAddress: '127.0.0.1',
        ),
        tags: <String, String>{
          'planb_context': 'task_save',
          'title': 'Secret Doctor Visit',
          'todo_title': 'Pay rent',
          'email': 'saba@planb.app',
          'duration_bucket': '31-60m',
        },
        breadcrumbs: <Breadcrumb>[
          Breadcrumb(
            message: 'tapped',
            data: <String, dynamic>{
              'route': '/home',
              'title': 'Hidden task title',
              'transcript': 'voice secret',
            },
          ),
        ],
      );

      final cleaned = scrubSentryEvent(rawEvent, Hint());

      expect(cleaned.user?.id, 'supabase-uid-99');
      expect(cleaned.user?.email, isNull);
      expect(cleaned.user?.username, isNull);
      expect(cleaned.user?.ipAddress, isNull);

      expect(cleaned.tags, <String, String>{
        'planb_context': 'task_save',
        'duration_bucket': '31-60m',
      });
      expect(cleaned.breadcrumbs?.single.data, <String, dynamic>{
        'route': '/home',
      });
    });

    test(
      'sendSentryTestException returns false when Sentry is disabled',
      () async {
        final sent = await sendSentryTestException(platform: 'ios');
        expect(sent, isFalse);
      },
    );
  });
}
