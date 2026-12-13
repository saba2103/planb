import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_consent_store.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/analytics/posthog_planb_analytics.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/settings/presentation/settings_screen.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

class _FakePostHogClient implements PostHogClientAdapter {
  int setupCount = 0;
  String? setupApiKey;
  String? setupHost;
  int optInCount = 0;
  int optOutCount = 0;
  int resetCount = 0;
  final List<String> identifiedIds = <String>[];
  final List<({String eventName, Map<String, Object> properties})> captures =
      <({String eventName, Map<String, Object> properties})>[];

  @override
  Future<void> setup({
    required String apiKey,
    required String host,
    required bool debug,
  }) async {
    setupCount += 1;
    setupApiKey = apiKey;
    setupHost = host;
  }

  @override
  Future<void> capture({
    required String eventName,
    required Map<String, Object> properties,
  }) async {
    captures.add((eventName: eventName, properties: Map.of(properties)));
  }

  @override
  Future<void> identify({required String userId}) async {
    identifiedIds.add(userId);
  }

  @override
  Future<void> reset() async {
    resetCount += 1;
  }

  @override
  Future<void> optIn() async {
    optInCount += 1;
  }

  @override
  Future<void> optOut() async {
    optOutCount += 1;
  }
}

void main() {
  group('Analytics privacy sanitizer', () {
    test('defaults share usage data to OFF per deferred D10', () {
      expect(kDefaultShareUsageData, isFalse);
    });

    test('strips forbidden title, name, email, and free-text keys', () {
      final sanitized = sanitizeAnalyticsProperties(<String, Object?>{
        'kind': 'fixed',
        'duration_bucket': '31-60m',
        'has_time': true,
        'count': 3,
        'title': 'Secret Doctor Visit',
        'task_title': 'Private Therapy',
        'todo_title': 'Call Bank',
        'dump_title': 'Buy Ring',
        'name': 'Saba',
        'display_name': 'Saba',
        'label_name': 'Health',
        'email': 'saba@planb.app',
        'transcript': 'spoken note',
        'notes': 'private notes',
        'custom_free_text': 'should be dropped',
        'long_value': 'a' * 80,
        'multiline': 'line1\nline2',
        'email_value': 'hidden@example.com',
        'null_value': null,
      });

      expect(sanitized, <String, Object>{
        'kind': 'fixed',
        'duration_bucket': '31-60m',
        'has_time': true,
        'count': 3,
      });
    });

    test('typed helpers emit all required events without titles', () {
      final recorder = RecordingPlanBAnalytics()
        ..trackAppOpened(platform: 'ios', environment: 'prod', isSignedIn: true)
        ..trackOnboardingStep(stepName: 'sleep', stepIndex: 5, action: 'viewed')
        ..trackOnboardingCompleted(
          labelCount: 5,
          routineCount: 4,
          sleepDurationMin: 480,
          skippedIntro: false,
        )
        ..trackTaskCreated(
          kind: TaskKind.fixed,
          durationMin: 60,
          hasTime: true,
          repeatType: 'daily',
          hasLabel: true,
          fromDump: false,
        )
        ..trackTaskEdited(
          kind: TaskKind.flexible,
          durationMin: 45,
          hasTime: true,
          repeatType: 'daily',
          hasLabel: false,
          fromDump: false,
          editScope: SeriesEditScope.thisAndFollowing,
        )
        ..trackTaskDeleted(
          kind: TaskKind.fixed,
          durationMin: 30,
          hasTime: true,
          isRepeating: false,
          hasLabel: false,
        )
        ..trackTodoCreated(dateBucket: 'today')
        ..trackTodoToggled(isDone: true, wasOverdue: false)
        ..trackTodoEdited()
        ..trackTodoDeleted(wasDone: true, wasOverdue: false)
        ..trackTodoMoved(targetDateBucket: 'tomorrow')
        ..trackDumpCreated(source: DumpTaskSource.voice)
        ..trackDumpConverted(isRepeating: false, kind: TaskKind.flexible)
        ..trackDumpDeleted(source: DumpTaskSource.typed, wasCleared: false)
        ..trackChartViewed(
          rangeKind: 'week',
          subView: 'overview',
          isEmpty: false,
        )
        ..trackSettingsChanged(settingKey: 'theme', value: 'dark');

      expect(
        recorder.events.map((e) => e.event),
        containsAll(<String>[
          'app_opened',
          'onboarding_step',
          'onboarding_completed',
          'task_created',
          'task_edited',
          'task_deleted',
          'todo_created',
          'todo_toggled',
          'todo_edited',
          'todo_deleted',
          'todo_moved',
          'dump_created',
          'dump_converted',
          'dump_deleted',
          'chart_viewed',
          'settings_changed',
        ]),
      );
    });
  });

  group('PostHogPlanBAnalytics', () {
    const realConfig = AppConfig(
      environment: 'prod',
      supabaseUrl: 'https://prod.supabase.co',
      supabaseAnonKey: 'anon-real',
      powerSyncUrl: 'https://prod.powersync.journeyapps.com',
      posthogKey: 'phc_live_token_123',
      posthogHost: 'https://eu.i.posthog.com',
      sentryDsn: 'https://key@o0.ingest.sentry.io/1',
      googleWebClientId: 'web',
      googleIosClientId: 'ios',
    );

    const placeholderConfig = AppConfig(
      environment: 'staging',
      supabaseUrl: '',
      supabaseAnonKey: '',
      powerSyncUrl: '',
      posthogKey: 'phc_your_staging_posthog_key',
      sentryDsn: '',
      googleWebClientId: '',
      googleIosClientId: '',
    );

    test('performs zero SDK calls while disabled (default D10)', () async {
      final client = _FakePostHogClient();
      final analytics =
          PostHogPlanBAnalytics(config: realConfig, client: client)
            ..identify('user-uuid-123')
            ..track('app_opened', const {'platform': 'ios'});
      await Future<void>.delayed(Duration.zero);

      expect(analytics.isEnabled, isFalse);
      expect(client.setupCount, 0);
      expect(client.identifiedIds, isEmpty);
      expect(client.captures, isEmpty);
    });

    test('never initializes when POSTHOG_KEY is a placeholder', () async {
      final client = _FakePostHogClient();
      PostHogPlanBAnalytics(config: placeholderConfig, client: client)
        ..setEnabled(enabled: true)
        ..identify('user-uuid-123')
        ..track('app_opened', const {'platform': 'web'});
      await Future<void>.delayed(Duration.zero);

      expect(client.setupCount, 0);
      expect(client.captures, isEmpty);
    });

    test('lazily initializes on opt-in, identifies by user id only, strips '
        'titles, and opts out cleanly', () async {
      final client = _FakePostHogClient();
      // User signs in while opted out -> remembered until opt-in.
      final analytics = PostHogPlanBAnalytics(
        config: realConfig,
        client: client,
      )..identify('supabase-uuid-42');
      await Future<void>.delayed(Duration.zero);
      expect(client.setupCount, 0);

      // User turns ON "Share usage data" in Settings.
      analytics.setEnabled(enabled: true);
      await Future<void>.delayed(Duration.zero);

      expect(client.setupCount, 1);
      expect(client.setupApiKey, 'phc_live_token_123');
      expect(client.setupHost, 'https://eu.i.posthog.com');
      expect(client.optInCount, 1);
      expect(client.identifiedIds, ['supabase-uuid-42']);

      analytics.track('task_created', const {
        'kind': 'fixed',
        'title': 'Do not send this title',
        'email': 'user@example.com',
      });
      await Future<void>.delayed(Duration.zero);

      expect(client.captures, hasLength(1));
      expect(client.captures.single.eventName, 'task_created');
      expect(client.captures.single.properties, {'kind': 'fixed'});

      // Toggle OFF -> calls optOut and drops further captures.
      analytics
        ..setEnabled(enabled: false)
        ..track('chart_viewed', const {'range_kind': 'day'});
      await Future<void>.delayed(Duration.zero);

      expect(client.optOutCount, 1);
      expect(client.captures, hasLength(1));

      // Reset forwards to SDK.
      analytics.reset();
      await Future<void>.delayed(Duration.zero);
      expect(client.resetCount, 1);
    });
  });

  group('AnalyticsConsentController & Settings toggle', () {
    test('hydrates from store and persists updates', () async {
      final store = InMemoryAnalyticsConsentStore(initialValue: true);
      final recorder = RecordingPlanBAnalytics(
        initiallyEnabled: false,
        respectConsentToggle: true,
      );

      final container = ProviderContainer(
        overrides: [
          analyticsConsentStoreProvider.overrideWithValue(store),
          planBAnalyticsProvider.overrideWithValue(recorder),
        ],
      );
      addTearDown(container.dispose);

      // Starts at default false synchronously, then hydrates to true.
      expect(container.read(analyticsConsentControllerProvider), isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(analyticsConsentControllerProvider), isTrue);
      expect(recorder.isEnabled, isTrue);

      await container
          .read(analyticsConsentControllerProvider.notifier)
          .setShareUsageData(enabled: false);
      expect(store.currentValue, isFalse);
      expect(recorder.isEnabled, isFalse);

      await container
          .read(analyticsConsentControllerProvider.notifier)
          .setShareUsageData(enabled: true);
      expect(store.currentValue, isTrue);
      expect(recorder.isEnabled, isTrue);
      expect(
        recorder.events.any(
          (e) =>
              e.event == 'settings_changed' &&
              e.properties['setting_key'] == 'share_usage_data' &&
              e.properties['value'] == 'true',
        ),
        isTrue,
      );
    });

    testWidgets(
      'SettingsScreen renders Share usage data toggle (default OFF)',
      (tester) async {
        final store = InMemoryAnalyticsConsentStore();
        final recorder = RecordingPlanBAnalytics(
          initiallyEnabled: false,
          respectConsentToggle: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              analyticsConsentStoreProvider.overrideWithValue(store),
              planBAnalyticsProvider.overrideWithValue(recorder),
            ],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final toggleFinder = find.byKey(
          const Key('settings_toggle_share_usage_data'),
        );
        await tester.scrollUntilVisible(
          toggleFinder,
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Share usage data'), findsOneWidget);
        expect(store.currentValue, isFalse);

        await tester.tap(toggleFinder);
        await tester.pump(const Duration(milliseconds: 100));

        expect(store.currentValue, isTrue);
        expect(recorder.isEnabled, isTrue);
        expect(
          recorder.events.any(
            (e) =>
                e.event == 'settings_changed' &&
                e.properties['setting_key'] == 'share_usage_data',
          ),
          isTrue,
        );
      },
    );
  });
}
