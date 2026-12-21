import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/settings/domain/why_planb_research.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Local-only profile store standing in for the PowerSync `profiles` row.
class InMemoryNudgeProfileRepo extends ProfileRepository {
  InMemoryNudgeProfileRepo(this.current) : super(database: null);

  ProfileModel current;
  final StreamController<ProfileModel?> _controller =
      StreamController<ProfileModel?>.broadcast();

  @override
  Stream<ProfileModel?> watchProfile(String userId) async* {
    yield current;
    yield* _controller.stream;
  }

  @override
  Future<ProfileModel?> getProfile(String userId) async => current;

  @override
  Future<ProfileModel> updateNudgeSettings({
    required String userId,
    CountdownFormat? countdownFormat,
    bool? eveningDumpEnabled,
    bool? newWeekPromptEnabled,
    bool? checkinEnabled,
    bool? slackNoteEnabled,
    WeekStart? weekStart,
  }) async {
    current = current.copyWith(
      countdownFormat: countdownFormat ?? current.countdownFormat,
      eveningDumpEnabled: eveningDumpEnabled ?? current.eveningDumpEnabled,
      newWeekPromptEnabled:
          newWeekPromptEnabled ?? current.newWeekPromptEnabled,
      checkinEnabled: checkinEnabled ?? current.checkinEnabled,
      slackNoteEnabled: slackNoteEnabled ?? current.slackNoteEnabled,
      weekStart: weekStart ?? current.weekStart,
    );
    _controller.add(current);
    return current;
  }

  Future<void> dispose() => _controller.close();
}

ProfileModel p14cProfile() {
  final ts = DateTime.utc(2026, 12, 13);
  return ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: ts,
    updatedAt: ts,
  );
}

final DateTime _monday = DateTime.utc(2026, 12, 14);

/// Monday 21:30 day with < 1h unplanned and a past Flexible task, so Home
/// shows both the slack note and the check-in card.
final List<DayTask> _slackDay = <DayTask>[
  DayTask(
    id: 'sleep',
    title: 'Sleep',
    kind: TaskKind.fixed,
    date: _monday,
    startMinute: -60,
    durationMin: 480,
  ),
  DayTask(
    id: 'work',
    title: 'Work',
    kind: TaskKind.fixed,
    date: _monday,
    startMinute: 540,
    durationMin: 720,
  ),
  DayTask(
    id: 'past-flex',
    title: 'Evening Walk',
    kind: TaskKind.flexible,
    date: _monday,
    startMinute: 1200,
    durationMin: 60,
  ),
  DayTask(
    id: 'chill',
    title: 'Chill',
    kind: TaskKind.flexible,
    date: _monday,
    startMinute: 1300,
    durationMin: 140,
  ),
];

void main() {
  late InMemoryNudgeProfileRepo repo;

  setUp(() => repo = InMemoryNudgeProfileRepo(p14cProfile()));
  tearDown(() => repo.dispose());

  Future<({ProviderContainer container, GoRouter router})> pumpApp(
    WidgetTester tester, {
    required Clock clock,
    List<DayTask> tasks = const <DayTask>[],
    Size size = const Size(390, 3200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = createAppRouter(
      enableDevGallery: false,
      enableDevSync: false,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
          profileRepositoryProvider.overrideWithValue(repo),
          currentProfileProvider.overrideWith(
            (_) => repo.watchProfile('user-1'),
          ),
          homeDayTasksProvider.overrideWith(
            (_) => Stream<List<DayTask>>.value(tasks),
          ),
          homeTodayCheckinsProvider.overrideWith(
            (_) => Stream<List<TaskCheckinModel>>.value(
              const <TaskCheckinModel>[],
            ),
          ),
          homeActiveDumpTasksProvider.overrideWith(
            (_) => Stream<List<DumpTaskModel>>.value(const <DumpTaskModel>[]),
          ),
          activeDumpTaskCountProvider.overrideWith((_) => Stream<int>.value(0)),
          homeWeekTasksProvider.overrideWith(
            (_) => Stream<List<DayTask>>.value(tasks),
          ),
          freshStartStoreProvider.overrideWithValue(InMemoryFreshStartStore()),
          planBAnalyticsProvider.overrideWithValue(RecordingPlanBAnalytics()),
        ],
        child: PlanBApp(routerOverride: router),
      ),
    );
    await settle(tester);
    final element = tester.element(find.byType(PlanBApp));
    return (container: ProviderScope.containerOf(element), router: router);
  }

  Future<void> go(WidgetTester tester, GoRouter router, String path) async {
    router.go(path);
    await settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  group('P14c Settings revamp', () {
    testWidgets('sections follow the R7 order', (tester) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
      );
      await go(tester, app.router, '/settings');

      final titles = [
        'PLANNING',
        'NOTIFICATIONS',
        'COUNTDOWN & NUDGES',
        'APPEARANCE',
        'ABOUT',
        'ACCOUNT',
      ];
      final ys = [
        for (final t in titles) tester.getTopLeft(find.text(t).first).dy,
      ];
      for (var i = 1; i < ys.length; i++) {
        expect(ys[i], greaterThan(ys[i - 1]), reason: titles[i]);
      }
      // Existing items still present.
      for (final key in [
        'settings_row_sign_out',
        'settings_row_delete_account',
        'settings_row_terms',
        'settings_row_privacy',
        'settings_row_version',
        'settings_theme_segment_dark',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
    });

    testWidgets('slack note and check-in toggles persist and hide the cards '
        'on Home', (tester) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 14, 21, 30)),
        tasks: _slackDay,
      );
      await go(tester, app.router, '/home');
      expect(find.byKey(const Key('home_slack_note_card')), findsOneWidget);
      expect(find.byKey(const Key('home_checkin_card')), findsOneWidget);

      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_toggle_slack_note');
      await tapKey(tester, 'settings_toggle_checkin');
      expect(repo.current.slackNoteEnabled, isFalse);
      expect(repo.current.checkinEnabled, isFalse);

      await go(tester, app.router, '/home');
      expect(find.byKey(const Key('home_slack_note_card')), findsNothing);
      expect(find.byKey(const Key('home_checkin_card')), findsNothing);

      // Turning the slack note back on brings it back.
      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_toggle_slack_note');
      expect(repo.current.slackNoteEnabled, isTrue);
      await go(tester, app.router, '/home');
      expect(find.byKey(const Key('home_slack_note_card')), findsOneWidget);
    });

    testWidgets('countdown format persists and applies to Home', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 7, 13)),
      );
      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_countdown_format_hm');
      expect(repo.current.countdownFormat, CountdownFormat.hm);

      await go(tester, app.router, '/home');
      expect(find.byType(HomeCountdownClock), findsOneWidget);
      expect(find.text('16h 47m'), findsWidgets);

      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_countdown_format_off');
      expect(repo.current.countdownFormat, CountdownFormat.off);
      await go(tester, app.router, '/home');
      expect(find.byType(HomeCountdownClock), findsNothing);
    });

    testWidgets('evening dump and new-week toggles persist and feed nudges', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
      );
      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_toggle_evening_dump');
      await tapKey(tester, 'settings_toggle_new_week');

      expect(repo.current.eveningDumpEnabled, isFalse);
      expect(repo.current.newWeekPromptEnabled, isFalse);
      final nudges = app.container.read(currentNudgeSettingsProvider);
      expect(nudges.eveningDumpEnabled, isFalse);
      expect(nudges.newWeekPromptEnabled, isFalse);
      // Notification scheduling reads the same profile field.
      expect(
        NotificationSettings.fromProfile(repo.current).eveningDumpEnabled,
        isFalse,
      );
      expect(
        app.container.read(
          eveningDumpCardVisibleProvider(fromNotification: true),
        ),
        isFalse,
      );
    });

    testWidgets('week starts on persists and drives charts and copy', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
      );
      await go(tester, app.router, '/settings');
      expect(find.text('Mondays and the 1st of the month'), findsOneWidget);

      await tapKey(tester, 'settings_row_week_starts');
      await tester.tap(find.byKey(const Key('week_start_option_sunday')));
      await settle(tester);

      expect(repo.current.weekStart, WeekStart.sunday);
      expect(
        find.descendant(
          of: find.byKey(const Key('settings_row_week_starts')),
          matching: find.text('Sunday'),
        ),
        findsOneWidget,
      );
      expect(find.text('Sundays and the 1st of the month'), findsOneWidget);

      app.container
          .read(chartsFilterControllerProvider.notifier)
          .setRangeKind(ChartsRangeKind.week);
      final range = app.container.read(chartsDateRangeProvider);
      expect(range.start, DateTime.utc(2026, 12, 13)); // Sunday
      expect(range.end, DateTime.utc(2026, 12, 19));
    });

    testWidgets('Why PlanB works lists each idea with its source', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
      );
      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_row_why_planb');

      expect(app.router.state.uri.path, '/settings/why-planb');
      for (final idea in whyPlanBIdeas) {
        expect(find.text(idea.title), findsOneWidget);
        expect(find.text('Source: ${idea.source}'), findsOneWidget);
      }
    });

    testWidgets('settings and Why PlanB works render at 200% text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
        size: const Size(390, 6000),
      );
      await go(tester, app.router, '/settings');
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('settings_countdown_nudges')),
        findsOneWidget,
      );
      await go(tester, app.router, '/settings/why-planb');
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet shows Countdown & nudges in the detail pane', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
        size: const Size(1280, 2400),
      );
      await go(tester, app.router, '/settings');
      await tapKey(tester, 'settings_row_nudges');
      expect(
        find.byKey(const Key('settings_detail_nudges_card')),
        findsOneWidget,
      );
      await tapKey(tester, 'settings_toggle_slack_note');
      expect(repo.current.slackNoteEnabled, isFalse);
    });
  });

  group('P14c week start in Charts (pure)', () {
    test('week range follows the configured start day', () {
      final wed = DateTime.utc(2026, 12, 16);
      final mon = ChartsDateRange.forAnchor(ChartsRangeKind.week, wed);
      expect(mon.start, DateTime.utc(2026, 12, 14));
      final sun = ChartsDateRange.forAnchor(
        ChartsRangeKind.week,
        wed,
        weekStart: WeekStart.sunday,
      );
      expect(sun.start, DateTime.utc(2026, 12, 13));
      expect(sun.end, DateTime.utc(2026, 12, 19));
      expect(sun.previous().start, DateTime.utc(2026, 12, 6));
      expect(sun.next().start, DateTime.utc(2026, 12, 20));
    });

    test('weekly review shows on the configured first day', () {
      final sunday = DateTime.utc(2026, 12, 13);
      final state = ChartsFilterState(
        rangeKind: ChartsRangeKind.week,
        subView: ChartsSubView.overview,
        anchorDate: sunday,
        weekStart: WeekStart.sunday,
      );
      expect(state.showsWeeklyReview(sunday), isTrue);
      expect(state.showsWeeklyReview(DateTime.utc(2026, 12, 14)), isFalse);
    });
  });
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}
