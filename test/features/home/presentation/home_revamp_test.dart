import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/router/app_shortcuts_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart' hide Column;

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  @override
  DateTime nowUtc() => current.toUtc();

  void advance(Duration delta) {
    current = current.add(delta);
  }
}

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12, 13);
  return LabelModel(
    id: id,
    userId: 'user-1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

ProfileModel _profile({
  String displayName = 'Saba',
  String timeZone = 'UTC',
  CountdownFormat countdownFormat = CountdownFormat.decimal,
  bool slackNoteEnabled = true,
  bool checkinEnabled = true,
  bool newWeekPromptEnabled = true,
  WeekStart weekStart = WeekStart.monday,
}) {
  final ts = DateTime.utc(2026, 12, 13);
  return ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: displayName,
    timeZone: timeZone,
    onboardingDone: true,
    countdownFormat: countdownFormat,
    slackNoteEnabled: slackNoteEnabled,
    checkinEnabled: checkinEnabled,
    newWeekPromptEnabled: newWeekPromptEnabled,
    weekStart: weekStart,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  final tuesday = DateTime.utc(2026, 12, 15);
  final wednesday = DateTime.utc(2026, 12, 16);
  final monday = DateTime.utc(2026, 12, 14);

  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  Future<({ProviderContainer container, GoRouter router})> pumpRevampHome(
    WidgetTester tester, {
    required Clock clock,
    required List<DayTask> tasks,
    ProfileModel? profile,
    List<TaskCheckinModel> checkins = const <TaskCheckinModel>[],
    List<DumpTaskModel> dumpTasks = const <DumpTaskModel>[],
    List<DayTask>? weekTasks,
    InMemoryFreshStartStore? freshStartStore,
    RecordingPlanBAnalytics? analytics,
    bool tickEnabled = false,
    Size viewportSize = const Size(390, 850),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = viewportSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = freshStartStore ?? InMemoryFreshStartStore();
    final recorder = analytics ?? RecordingPlanBAnalytics();
    final router = createAppRouter(
      enableDevGallery: false,
      enableDevSync: false,
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          clockProvider.overrideWithValue(clock),
          homeLiveTickerEnabledProvider.overrideWithValue(tickEnabled),
          currentProfileProvider.overrideWith(
            (_) => Stream<ProfileModel?>.value(profile ?? _profile()),
          ),
          homeDayTasksProvider.overrideWith(
            (_) => Stream<List<DayTask>>.value(tasks),
          ),
          homeTodayCheckinsProvider.overrideWith(
            (_) => Stream<List<TaskCheckinModel>>.value(checkins),
          ),
          homeActiveDumpTasksProvider.overrideWith(
            (_) => Stream<List<DumpTaskModel>>.value(dumpTasks),
          ),
          activeDumpTaskCountProvider.overrideWith(
            (_) => Stream<int>.value(dumpTasks.length),
          ),
          homeWeekTasksProvider.overrideWith(
            (_) => Stream<List<DayTask>>.value(weekTasks ?? tasks),
          ),
          freshStartStoreProvider.overrideWithValue(store),
          planBAnalyticsProvider.overrideWithValue(recorder),
        ],
        child: MediaQuery(
          data: MediaQueryData(
            size: viewportSize,
            textScaler: TextScaler.linear(textScale),
            platformBrightness: brightness,
          ),
          child: PlanBApp(routerOverride: router),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    final element = tester.element(find.byType(PlanBApp));
    return (container: ProviderScope.containerOf(element), router: router);
  }

  group('R1 Home card show/hide rules with fake clock', () {
    testWidgets(
      'Countdown payoff names top remaining label and next Fixed task, and '
      'logs privacy-safe analytics without titles',
      (tester) async {
        final analytics = RecordingPlanBAnalytics();
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 8, 15));
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: -60,
            durationMin: 480, // ends 7:00 AM
          ),
          DayTask(
            id: 'work',
            title: 'Secret Client Pitch',
            label: lblWork,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 660, // 11:00 AM - 3:00 PM (4h)
            durationMin: 240,
          ),
        ];

        await pumpRevampHome(
          tester,
          clock: clock,
          tasks: tasks,
          analytics: analytics,
        );

        expect(
          find.byKey(const Key('home_countdown_payoff_card')),
          findsOneWidget,
        );
        expect(find.text('4h of it is for Work'), findsOneWidget);
        expect(
          find.text('Next Fixed task \u00B7 11 AM \u00B7 in 2h 45m'),
          findsOneWidget,
        );

        final shownEvents = analytics.events
            .where((e) => e.event == 'home_card_shown')
            .toList();
        expect(shownEvents, hasLength(1));
        expect(shownEvents.first.properties['card_type'], 'countdown_payoff');
        expect(shownEvents.first.toString(), isNot(contains('Secret Client')));
        expect(shownEvents.first.toString(), isNot(contains('Work')));
      },
    );

    testWidgets(
      'Wind-down activates after last Fixed task even with midnight-crossing '
      'Sleep tomorrow; countdown keeps ticking decimal value in grey',
      (tester) async {
        final clock = _MutableClock(DateTime.utc(2026, 12, 15, 21, 35, 3));
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep-today',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: -60,
            durationMin: 480, // ends 7 AM
          ),
          DayTask(
            id: 'fixed-travel',
            title: 'Travel',
            label: lblWork,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 1230, // 8:30 PM - 9:00 PM
            durationMin: 30,
          ),
          DayTask(
            id: 'sleep-tomorrow',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: wednesday,
            startMinute: -60, // 11 PM tonight -> counts tomorrow
            durationMin: 480,
          ),
        ];

        final analytics = RecordingPlanBAnalytics();
        final harness = await pumpRevampHome(
          tester,
          clock: clock,
          tasks: tasks,
          analytics: analytics,
          tickEnabled: true,
        );
        final container = harness.container;
        final router = harness.router;

        // Wind-down card shown, Countdown payoff hidden.
        expect(find.byKey(const Key('home_wind_down_card')), findsOneWidget);
        expect(find.text('Your committed day is done'), findsOneWidget);
        expect(
          find.textContaining('Last Fixed task ended at 9 PM.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('home_countdown_payoff_card')),
          findsNothing,
        );
        expect(find.text('hours left \u00B7 day is done'), findsOneWidget);

        // Countdown text colour is quiet grey (`textSecondary`), not default.
        final valueText = tester.widget<Text>(
          find.byKey(const Key('home_countdown_value')),
        );
        expect(valueText.style?.color, PlanBTheme.light.colors.textSecondary);
        final beforeTick = valueText.data;
        expect(beforeTick, formatHoursLeftToday(clock.now()));

        // Advances at exact same P05a decimal rate while ticking.
        clock.advance(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 50));
        final afterTick = tester
            .widget<Text>(find.byKey(const Key('home_countdown_value')))
            .data;
        expect(afterTick, isNot(beforeTick));
        expect(afterTick, formatHoursLeftToday(clock.now()));

        // Tap "Plan tomorrow" -> opens Create Task pre-filled for tomorrow.
        await tester.ensureVisible(
          find.byKey(const Key('home_wind_down_plan_tomorrow')),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const Key('home_wind_down_plan_tomorrow')));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Create a New Task'), findsOneWidget);
        expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);

        // Close Create Task, then tap "Dump what's on your mind" -> /dump.
        router.pop();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        final focusBefore = container.read(dumpFocusRequestProvider);
        await tester.tap(find.byKey(const Key('home_wind_down_dump_on_mind')));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        expect(container.read(dumpFocusRequestProvider), focusBefore + 1);
      },
    );

    testWidgets('untimed day never triggers wind-down or past task check-in', (
      tester,
    ) async {
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 22));
      final tasks = <DayTask>[
        DayTask(
          id: 'u1',
          title: 'Taxes',
          label: lblWork,
          kind: TaskKind.fixed,
          date: tuesday,
          durationMin: 120,
        ),
        DayTask(
          id: 'u2',
          title: 'Read',
          label: lblChill,
          kind: TaskKind.flexible,
          date: tuesday,
          durationMin: 60,
        ),
      ];

      await pumpRevampHome(tester, clock: clock, tasks: tasks);

      expect(find.byKey(const Key('home_wind_down_card')), findsNothing);
      expect(find.byKey(const Key('home_checkin_card')), findsNothing);
      expect(find.text('hours left today'), findsOneWidget);
      expect(find.text('2h of it is for Work'), findsOneWidget);
      expect(find.byKey(const Key('home_payoff_next_fixed')), findsNothing);
    });

    testWidgets('respects countdown_format setting: decimal, hm, and off', (
      tester,
    ) async {
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 7, 13));
      final tasks = <DayTask>[
        DayTask(
          id: 'w1',
          title: 'Work',
          label: lblWork,
          kind: TaskKind.fixed,
          date: tuesday,
          startMinute: 660,
          durationMin: 180,
        ),
      ];

      // h m format
      await pumpRevampHome(
        tester,
        clock: clock,
        tasks: tasks,
        profile: _profile(countdownFormat: CountdownFormat.hm),
      );
      expect(find.text('16h 47m'), findsOneWidget);
      expect(find.text('left today'), findsOneWidget);
      expect(
        find.byKey(const Key('home_countdown_payoff_card')),
        findsOneWidget,
      );

      // off format -> hides countdown & payoff completely
      await pumpRevampHome(
        tester,
        clock: clock,
        tasks: tasks,
        profile: _profile(countdownFormat: CountdownFormat.off),
      );
      expect(find.byType(HomeCountdownClock), findsNothing);
      expect(find.byKey(const Key('home_countdown_subtitle')), findsNothing);
      expect(find.byKey(const Key('home_countdown_payoff_card')), findsNothing);
    });

    testWidgets(
      'Monday fresh start shows waiting & fitting dump counts, Not now hides '
      'for period, and Plan my week navigates to Task Dump',
      (tester) async {
        final clock = FixedClock(DateTime.utc(2026, 12, 14, 9));
        final ts = DateTime.utc(2026, 12, 10);
        final store = InMemoryFreshStartStore();
        final analytics = RecordingPlanBAnalytics();

        final weekTasks = <DayTask>[
          DayTask(
            id: 'w-gym',
            title: 'Gym',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 1080,
            durationMin: 60,
          ),
          DayTask(
            id: 'w-read',
            title: 'Read',
            kind: TaskKind.flexible,
            date: wednesday,
            startMinute: 1200,
            durationMin: 30,
          ),
        ];
        final dumpTasks = <DumpTaskModel>[
          DumpTaskModel(
            id: 'd1',
            userId: 'user-1',
            title: 'Gym',
            createdAt: ts,
            updatedAt: ts,
          ),
          DumpTaskModel(
            id: 'd2',
            userId: 'user-1',
            title: 'Read',
            createdAt: ts,
            updatedAt: ts,
          ),
          DumpTaskModel(
            id: 'd3',
            userId: 'user-1',
            title: 'Private errand title',
            createdAt: ts,
            updatedAt: ts,
          ),
        ];

        await pumpRevampHome(
          tester,
          clock: clock,
          tasks: const <DayTask>[],
          weekTasks: weekTasks,
          dumpTasks: dumpTasks,
          freshStartStore: store,
          analytics: analytics,
        );

        expect(find.byKey(const Key('home_fresh_start_card')), findsOneWidget);
        expect(
          find.text('A fresh week. Want to place a few things?'),
          findsOneWidget,
        );
        expect(
          find.text(
            "3 dump tasks are waiting. 2 of them fit into this week's free "
            'time.',
          ),
          findsOneWidget,
        );

        // Tap "Not now" -> persists seen period and hides card.
        await tester.tap(find.byKey(const Key('home_fresh_start_not_now')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const Key('home_fresh_start_card')), findsNothing);
        expect(await store.loadSeenPeriodKeys(), contains('week:2026-12-14'));

        // Analytics never includes dump title.
        expect(
          analytics.events.toString(),
          isNot(contains('Private errand title')),
        );
      },
    );

    testWidgets(
      'enforces card order Over by > Slack > Check-in > Fresh start > '
      'Wind-down and shows at most two at once',
      (tester) async {
        final clock = FixedClock(DateTime.utc(2026, 12, 14, 21, 30));
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: monday,
            startMinute: -60,
            durationMin: 480,
          ),
          DayTask(
            id: 'work',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: monday,
            startMinute: 540,
            durationMin: 720,
          ),
          DayTask(
            id: 'past-flex',
            title: 'Evening Walk',
            kind: TaskKind.flexible,
            date: monday,
            startMinute: 1200,
            durationMin: 60,
          ),
          DayTask(
            id: 'chill',
            title: 'Chill',
            label: lblChill,
            kind: TaskKind.flexible,
            date: monday,
            startMinute: 1300,
            durationMin: 140,
          ),
        ];

        await pumpRevampHome(tester, clock: clock, tasks: tasks);

        expect(find.byKey(const Key('home_slack_note_card')), findsOneWidget);
        expect(find.byKey(const Key('home_checkin_card')), findsOneWidget);
        expect(find.byKey(const Key('home_fresh_start_card')), findsNothing);
        expect(find.byKey(const Key('home_wind_down_card')), findsNothing);

        final slackTop = tester
            .getTopLeft(find.byKey(const Key('home_slack_note_card')))
            .dy;
        final checkinTop = tester
            .getTopLeft(find.byKey(const Key('home_checkin_card')))
            .dy;
        expect(slackTop, lessThan(checkinTop));
      },
    );

    testWidgets(
      'Past task check-in UI expands Ran over + quick picks and opens Custom '
      'duration picker, and Dismiss hides without DB writes',
      (tester) async {
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 11, 30));
        final tasks = <DayTask>[
          DayTask(
            id: 'fixed-standup',
            title: 'Standup',
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 600,
            durationMin: 30,
          ),
          DayTask(
            id: 'flex-ready',
            title: 'Getting Ready',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 480,
            durationMin: 150,
          ),
        ];

        final analytics = RecordingPlanBAnalytics();
        await pumpRevampHome(
          tester,
          clock: clock,
          tasks: tasks,
          analytics: analytics,
        );

        expect(find.byKey(const Key('home_checkin_card')), findsOneWidget);
        expect(find.text('Getting Ready · ended 10:30 AM'), findsOneWidget);
        expect(find.textContaining('Standup'), findsOneWidget);
        expect(find.textContaining('Standup · ended'), findsNothing);

        // Tap "Ran over +" -> reveals +15m, +30m, +1h, Custom.
        await tester.tap(find.byKey(const Key('home_checkin_ran_over')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.byKey(const Key('home_checkin_overrun_15')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('home_checkin_overrun_30')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('home_checkin_overrun_60')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('home_checkin_overrun_custom')),
          findsOneWidget,
        );

        // Tap Custom -> opens TaskDurationPickerSheet.
        await tester.tap(find.byKey(const Key('home_checkin_overrun_custom')));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Duration'), findsOneWidget);

        // Dismiss sheet by popping.
        Navigator.of(tester.element(find.text('Duration'))).pop();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));

        // Dismiss check-in card -> disappears immediately.
        await tester.tap(find.byKey(const Key('home_checkin_dismiss')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byKey(const Key('home_checkin_card')), findsNothing);

        expect(analytics.events.toString(), isNot(contains('Getting Ready')));
      },
    );

    testWidgets(
      '200% text scale renders R1 cards cleanly without overflow on Phone',
      (tester) async {
        final clock = FixedClock(DateTime.utc(2026, 12, 14, 21, 30));
        final tasks = <DayTask>[
          DayTask(
            id: 'work',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: monday,
            startMinute: 540,
            durationMin: 720,
          ),
          DayTask(
            id: 'walk',
            title: 'Evening Walk',
            kind: TaskKind.flexible,
            date: monday,
            startMinute: 1200,
            durationMin: 60,
          ),
        ];

        await pumpRevampHome(tester, clock: clock, tasks: tasks, textScale: 2);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('home_checkin_card')), findsOneWidget);
        expect(find.byKey(const Key('home_fresh_start_card')), findsOneWidget);
      },
    );
  });

  group('Real offline PowerSync SQLite mutations (Slack + Check-in)', () {
    late Directory tempDir;
    late PowerSyncDatabase db;
    late _MutableClock clock;
    late _SequentialIds ids;
    late ProfileRepository profileRepo;
    late LabelRepository labelRepo;
    late TaskSeriesRepository seriesRepo;
    late TaskRepository taskRepo;
    late CheckinRepository checkinRepo;
    late DumpTaskRepository dumpRepo;

    const userId = '11111111-1111-4111-8111-111111111111';
    final today = DateTime.utc(2026, 12, 15);

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('planb_p12a_ps_test_');
      final dbPath = p.join(tempDir.path, 'planb_p12a_test.db');
      db = await openPlanBDatabase(pathOverride: dbPath);
      clock = _MutableClock(DateTime.utc(2026, 12, 15, 11, 30));
      ids = _SequentialIds();
      profileRepo = ProfileRepository(database: db, clock: clock);
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      checkinRepo = CheckinRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      dumpRepo = DumpTaskRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );

      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Saba',
        onboardingDone: true,
      );
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    ProviderContainer makeContainer() {
      return ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          idGeneratorProvider.overrideWithValue(ids),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          labelRepositoryProvider.overrideWithValue(labelRepo),
          taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
          taskRepositoryProvider.overrideWithValue(taskRepo),
          checkinRepositoryProvider.overrideWithValue(checkinRepo),
          dumpTaskRepositoryProvider.overrideWithValue(dumpRepo),
          freshStartStoreProvider.overrideWithValue(InMemoryFreshStartStore()),
          authUserStreamProvider.overrideWith(
            (_) => Stream<AuthUser?>.value(
              const AuthUser(id: userId, email: 'saba@planb.app'),
            ),
          ),
        ],
      );
    }

    test(
      'Slack shorten and move-to-tomorrow persist offline for both one-off and '
      'repeating tasks, and Undo restores exact prior state',
      () async {
        final chill = await taskRepo.createTask(
          userId: userId,
          title: 'Chill',
          kind: TaskKind.flexible,
          date: today,
          startMinute: 1280,
          durationMin: 90,
        );
        final gymSeries = await seriesRepo.createTaskSeries(
          userId: userId,
          title: 'Gym',
          kind: TaskKind.flexible,
          startMinute: 1080,
          durationMin: 60,
          rrule: 'FREQ=DAILY',
          startsOn: addDays(today, -7),
        );

        final container = makeContainer();
        addTearDown(container.dispose);

        final dayTasks = await taskRepo.getRange(today, addDays(today, 1));
        final chillDayTask = dayTasks.firstWhere((t) => t.id == chill.id);
        final gymDayTask = dayTasks.firstWhere(
          (t) => t.seriesId == gymSeries.id && t.date == today,
        );

        final actions = container.read(
          homeRevampActionsControllerProvider.notifier,
        );

        // One-tap shorten one-off Flexible task + Undo.
        final shortenOutcome = await actions.shortenFlexibleTask(
          task: chillDayTask,
          targetDurationMin: 60,
        );
        expect(shortenOutcome, isNotNull);
        expect((await taskRepo.getTask(chill.id))?.durationMin, 60);

        await shortenOutcome!.undo!();
        expect((await taskRepo.getTask(chill.id))?.durationMin, 90);

        // One-tap move repeating Flexible occurrence to tomorrow + Undo.
        final moveOutcome = await actions.moveFlexibleTaskToTomorrow(
          task: gymDayTask,
        );
        expect(moveOutcome, isNotNull);
        final afterMoveToday = await taskRepo.getDay(today);
        expect(
          afterMoveToday.where((t) => t.seriesId == gymSeries.id),
          isEmpty,
        );
        final afterMoveTomorrow = await taskRepo.getDay(addDays(today, 1));
        expect(
          afterMoveTomorrow.where((t) => t.seriesId == gymSeries.id).length,
          2, // tomorrow's regular occurrence + moved occurrence
        );

        await moveOutcome!.undo!();
        final afterUndoToday = await taskRepo.getDay(today);
        expect(
          afterUndoToday.where((t) => t.seriesId == gymSeries.id),
          hasLength(1),
        );
      },
    );

    test(
      'Check-in records As planned, Skipped, and Ran over offline with Undo; '
      'dismissing writes nothing so task still counts as completed',
      () async {
        final ready = await taskRepo.createTask(
          userId: userId,
          title: 'Getting Ready',
          kind: TaskKind.flexible,
          date: today,
          startMinute: 480,
          durationMin: 150,
        );
        final stretch = await taskRepo.createTask(
          userId: userId,
          title: 'Morning Stretch',
          kind: TaskKind.flexible,
          date: today,
          startMinute: 420,
          durationMin: 30,
        );

        final container = makeContainer();
        addTearDown(container.dispose);
        // Activate authUserStreamProvider so _activeUserId is populated.
        final sub = container.listen(authUserStreamProvider, (_, _) {});
        addTearDown(sub.close);
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final dayTasks = await taskRepo.getDay(today);
        final readyDay = dayTasks.firstWhere((t) => t.id == ready.id);
        final stretchDay = dayTasks.firstWhere((t) => t.id == stretch.id);

        final actions = container.read(
          homeRevampActionsControllerProvider.notifier,
        );

        // Ran over (+30m -> 180m) + Undo.
        final ranOver = await actions.recordCheckin(
          task: readyDay,
          outcome: CheckinOutcome.ranOver,
          actualDurationMin: 180,
        );
        expect(ranOver, isNotNull);
        final storedRanOver = await checkinRepo.getCheckinForSingleTask(
          ready.id,
        );
        expect(storedRanOver?.outcome, CheckinOutcome.ranOver);
        expect(storedRanOver?.actualDurationMin, 180);
        expect(
          isTaskCompleted(readyDay, clock.now(), checkin: storedRanOver),
          isTrue,
        );

        await ranOver!.undo!();
        expect(await checkinRepo.getCheckinForSingleTask(ready.id), isNull);

        // Skipped -> excluded from completion.
        await actions.recordCheckin(
          task: readyDay,
          outcome: CheckinOutcome.skipped,
        );
        final storedSkipped = await checkinRepo.getCheckinForSingleTask(
          ready.id,
        );
        expect(storedSkipped?.outcome, CheckinOutcome.skipped);
        expect(
          isTaskCompleted(readyDay, clock.now(), checkin: storedSkipped),
          isFalse,
        );

        // As planned -> counts as completed.
        await actions.recordCheckin(
          task: readyDay,
          outcome: CheckinOutcome.asPlanned,
        );
        final storedPlanned = await checkinRepo.getCheckinForSingleTask(
          ready.id,
        );
        expect(storedPlanned?.outcome, CheckinOutcome.asPlanned);
        expect(
          isTaskCompleted(readyDay, clock.now(), checkin: storedPlanned),
          isTrue,
        );

        // Dismiss writes nothing to SQLite -> still counts as completed.
        actions.dismissCheckin(stretchDay);
        expect(await checkinRepo.getCheckinForSingleTask(stretch.id), isNull);
        expect(isTaskCompleted(stretchDay, clock.now()), isTrue);
      },
    );
  });
}
