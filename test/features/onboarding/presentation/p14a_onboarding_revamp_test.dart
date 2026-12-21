import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/domain/notification_permission_hook.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';
import 'package:powersync/powersync.dart';

import '../../notifications/fake_notification_adapter.dart';

class _NoOpDb extends ActivePowerSyncDatabase {
  @override
  PowerSyncDatabase? build() => null;

  @override
  Future<PowerSyncDatabase> openForUser(String userId) =>
      throw UnimplementedError();

  @override
  Future<void> disconnectAndClear() async {}
}

class _RecordingRequester implements NotificationPermissionRequester {
  int calls = 0;

  @override
  Future<bool> requestPermissionAfterRoutine() async {
    calls++;
    return true;
  }
}

class _StaticController extends OnboardingController {
  _StaticController(this._draft);

  final OnboardingDraft _draft;

  @override
  OnboardingUiState build() => OnboardingUiState(draft: _draft);
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 4}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late FakeNotificationPlatformAdapter adapter;

  setUp(() {
    adapter = FakeNotificationPlatformAdapter(
      initialPermission: const NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.notDetermined,
      ),
    );
  });
  tearDown(() => adapter.dispose());

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    List<Override> extra = const [],
    NotificationPermissionRequester? requester,
  }) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUserStreamProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(null),
          ),
          activePowerSyncDatabaseProvider.overrideWith(_NoOpDb.new),
          deviceTimeZoneResolverProvider.overrideWithValue(
            const FixedDeviceTimeZoneResolver('UTC'),
          ),
          notificationPlatformAdapterProvider.overrideWithValue(adapter),
          notificationPermissionRequesterProvider.overrideWithValue(
            requester ?? _RecordingRequester(),
          ),
          ...extra,
        ],
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await _pumpFrames(tester);
  }

  testWidgets('steps run in order with "Step x of 9" and notifications after '
      'routine', (tester) async {
    final requester = _RecordingRequester();
    await pumpOnboarding(tester, requester: requester);

    const titles = <String>[
      'What should we call you?',
      'Start with the 24 hours you have',
      'Fixed or Flexible?',
      'Two places for everything else',
      'Give your day colour',
      'When do you usually sleep?',
      'What else happens every day?',
      'Want a nudge at the right moments?',
      'Your weekday is already 20h 30m planned',
    ];

    for (var i = 0; i < titles.length; i++) {
      expect(find.text('Step ${i + 1} of 9'), findsOneWidget);
      expect(find.text(titles[i]), findsOneWidget);
      if (i == 7) {
        // Notifications step: Not now moves on without asking.
        expect(find.text('Allow notifications'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('onboarding_notifications_not_now')),
        );
      } else if (i < titles.length - 1) {
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      }
      await _pumpFrames(tester);
    }
    expect(requester.calls, 0);
    expect(find.text('Start Planning'), findsOneWidget);
  });

  testWidgets('Allow notifications asks once, then shows the head start', (
    tester,
  ) async {
    final requester = _RecordingRequester();
    await pumpOnboarding(
      tester,
      requester: requester,
      extra: [
        onboardingControllerProvider.overrideWith(
          () => _LiveFromStep(OnboardingStep.routine),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await _pumpFrames(tester);
    expect(requester.calls, 0);
    await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
    await _pumpFrames(tester);
    expect(requester.calls, 1);
    expect(
      find.byKey(const Key('onboarding_head_start_title')),
      findsOneWidget,
    );
  });

  testWidgets('Skip stays available on steps 1–5', (tester) async {
    await pumpOnboarding(tester);
    expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await _pumpFrames(tester);
    expect(find.text('When do you usually sleep?'), findsOneWidget);
  });

  testWidgets('"Why this works" opens the planning fallacy sheet on step 2', (
    tester,
  ) async {
    await pumpOnboarding(
      tester,
      extra: [
        onboardingControllerProvider.overrideWith(
          () => _StaticController(
            OnboardingDraft.initial(displayName: 'Saba')
                .copyWith(step: OnboardingStep.planBackwards),
          ),
        ),
      ],
    );
    expect(
      find.text(
        'People underestimate how long things take. Seeing all 24 hours '
        'keeps your plan honest.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'The countdown ticks in decimal hours on purpose. Your day is '
        'finite: spend it on purpose.',
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('why_this_works_link_planning_fallacy')),
    );
    await _pumpFrames(tester, count: 8);
    expect(
      find.byKey(const Key('why_this_works_sheet_planning_fallacy')),
      findsOneWidget,
    );
    expect(find.textContaining('Buehler, Griffin & Ross'), findsOneWidget);
  });

  testWidgets('"Why this works" opens the offloading sheet on step 4', (
    tester,
  ) async {
    await pumpOnboarding(
      tester,
      extra: [
        onboardingControllerProvider.overrideWith(
          () => _StaticController(
            OnboardingDraft.initial().copyWith(step: OnboardingStep.todoDump),
          ),
        ),
      ],
    );
    expect(
      find.textContaining('Get it out of your head. Decide later.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('why_this_works_link_offloading')));
    await _pumpFrames(tester, count: 8);
    expect(
      find.text('Source: Risko & Gilbert, 2016 · Trends in Cognitive Sciences'),
      findsOneWidget,
    );
    expect(find.text('Research: strong'), findsOneWidget);
  });

  testWidgets(
    'head start reflects weekday vs weekend for the entered routine',
    (tester) async {
      final draft = OnboardingDraft.initial().copyWith(
        step: OnboardingStep.summary,
        sleep: const OnboardingSleepDraft(
          bedtimeMinute: 22 * 60 + 30,
          wakeMinute: 6 * 60 + 30,
        ),
      );
      await pumpOnboarding(
        tester,
        extra: [
          onboardingControllerProvider.overrideWith(
            () => _StaticController(draft),
          ),
        ],
      );
      expect(find.text('Step 9 of 9'), findsOneWidget);
      expect(
        find.text('Your weekday is already 20h 30m planned'),
        findsOneWidget,
      );
      expect(
        find.text(
          'That’s your head start. Let’s place the 3h 30m '
          'that’s left.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Weekends have more free time: about 13h available.'),
        findsOneWidget,
      );
      expect(find.text('Why we show this  ›'), findsOneWidget);
    },
  );
}

class _LiveFromStep extends OnboardingController {
  _LiveFromStep(this._step);

  final OnboardingStep _step;

  @override
  OnboardingUiState build() {
    super.build();
    return OnboardingUiState(
      draft: OnboardingDraft.initial().copyWith(step: _step),
    );
  }
}
