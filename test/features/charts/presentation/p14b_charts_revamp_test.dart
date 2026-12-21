import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart' hide Column;
import 'package:sqlite_async/sqlite_async.dart';

final _ts = DateTime.utc(2026, 12);

LabelModel _label(String id, String name, String colourKey) => LabelModel(
  id: id,
  userId: 'u1',
  name: name,
  colourKey: colourKey,
  createdAt: _ts,
  updatedAt: _ts,
);

final _sleepLabel = _label('l-sleep', 'Sleep', 'green');
final _fitLabel = _label('l-fit', 'Fitness', 'orange');

DateTime _d(int day) => DateTime.utc(2026, 12, day);

/// Three weeks of Sleep (Fixed) and Gym (Flexible repeat) plus check-ins.
List<DayTask> _tasks() => [
  for (var day = 1; day <= 21; day++) ...[
    DayTask(
      id: 'ser_sleep_$day',
      title: 'Sleep',
      label: _sleepLabel,
      kind: TaskKind.fixed,
      date: _d(day),
      startMinute: -60,
      durationMin: 480,
      seriesId: 'ser_sleep',
      occurrenceDate: _d(day),
    ),
    DayTask(
      id: 'ser_gym_$day',
      title: 'Gym',
      label: _fitLabel,
      kind: TaskKind.flexible,
      date: _d(day),
      startMinute: 1080,
      durationMin: 60,
      seriesId: 'ser_gym',
      occurrenceDate: _d(day),
    ),
  ],
];

TaskCheckinModel _checkin(int day, CheckinOutcome outcome, {int? actual}) =>
    TaskCheckinModel(
      id: 'c$day',
      userId: 'u1',
      seriesId: 'ser_gym',
      occurrenceDate: _d(day),
      outcome: outcome,
      actualDurationMin: actual,
      createdAt: _ts,
      updatedAt: _ts,
    );

final _checkins = <TaskCheckinModel>[
  _checkin(7, CheckinOutcome.asPlanned),
  _checkin(8, CheckinOutcome.ranOver, actual: 80),
  _checkin(9, CheckinOutcome.skipped),
  _checkin(11, CheckinOutcome.ranOver, actual: 80),
  _checkin(12, CheckinOutcome.ranOver, actual: 85),
  _checkin(14, CheckinOutcome.ranOver, actual: 80),
];

ProfileModel _profile() => ProfileModel(
  id: 'u1',
  userId: 'u1',
  displayName: 'Saba',
  onboardingDone: true,
  createdAt: _ts,
  updatedAt: _ts,
);

class _FakeActions extends ChartsActionsController {
  final calls = <(String, int)>[];

  @override
  Future<bool> planRepeatLength({
    required String seriesId,
    required int durationMin,
  }) async {
    calls.add((seriesId, durationMin));
    return true;
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required DateTime now,
  String location = '/charts',
  double textScale = 1,
  _FakeActions? actions,
}) async {
  const size = Size(390, 850);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        clockProvider.overrideWithValue(FixedClock(now)),
        homeLiveTickerEnabledProvider.overrideWithValue(false),
        currentProfileProvider.overrideWith(
          (ref) => Stream<ProfileModel?>.value(_profile()),
        ),
        chartsRangeTasksProvider.overrideWith(
          (ref) => Stream<List<DayTask>>.value(_tasks()),
        ),
        chartsRangeCheckinsProvider.overrideWith(
          (ref) => Stream<List<TaskCheckinModel>>.value(_checkins),
        ),
        chartsClearedDumpTimestampsProvider.overrideWith(
          (ref) => Stream<List<DateTime>>.value([
            DateTime.utc(2026, 12, 8, 10),
            DateTime.utc(2026, 12, 10, 10),
          ]),
        ),
        chartsWaitingDumpCountProvider.overrideWith(
          (ref) => Stream<int>.value(4),
        ),
        if (actions != null)
          chartsActionsControllerProvider.overrideWith(() => actions),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: PlanBApp(routerOverride: router),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 120));
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  group('P14b Charts revamp screens', () {
    testWidgets('Day: radial, completion split with copy and counts', (
      tester,
    ) async {
      // Tue 15 Dec 12:30 PM.
      await _pump(tester, now: DateTime.utc(2026, 12, 15, 12, 30));
      expect(find.text('Your 24 hours'), findsOneWidget);
      expect(find.text('11.5h'), findsOneWidget);
      expect(find.text('still ahead'), findsOneWidget);
      expect(
        find.text('Blue inner ring = time passed today (12:30 PM).'),
        findsOneWidget,
      );
      // Sleep ended at 7 AM with no check-in; Gym (6 PM) not ended.
      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.text('1 no check-in'), findsOneWidget);
      expect(find.textContaining('No check-in still counts'), findsOneWidget);
    });

    testWidgets('Week on a Tuesday: intensity filters and realism, no review', (
      tester,
    ) async {
      final actions = _FakeActions();
      await _pump(
        tester,
        now: DateTime.utc(2026, 12, 15, 14),
        actions: actions,
      );
      await _tapKey(tester, 'charts_segment_week');
      expect(
        find.byKey(const Key('charts_weekly_review_section')),
        findsNothing,
      );

      // Flexible layer is the default; switch to Free.
      expect(
        find.byKey(const Key('charts_week_intensity_card')),
        findsOneWidget,
      );
      await _tapKey(tester, 'charts_intensity_free');
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('charts_week_intensity_insight')),
            )
            .data,
        startsWith('Rows are 3-hour blocks, midnight at the top.'),
      );

      // Realism: 0% (1 ran over) and Gym with Plan 1h 20m.
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Gym ran over 1 of 1 time'), findsOneWidget);
      expect(find.text('Usually 1h 20m, planned as 1h'), findsOneWidget);

      // Cancel leaves the series alone.
      await _tapKey(tester, 'charts_realism_plan_button');
      expect(find.text('Plan Gym as 1h 20m?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('charts_realism_confirm_cancel')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(actions.calls, isEmpty);

      // Confirm updates the series duration.
      await _tapKey(tester, 'charts_realism_plan_button');
      await tester.tap(find.byKey(const Key('charts_realism_confirm_ok')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(actions.calls, [('ser_gym', 80)]);
      expect(find.text('Gym is now planned as 1h 20m'), findsOneWidget);
    });

    testWidgets('Monday: Week overview opens with the weekly review', (
      tester,
    ) async {
      // Mon 14 Dec 10 AM.
      await _pump(tester, now: DateTime.utc(2026, 12, 14, 10));
      await _tapKey(tester, 'charts_segment_week');
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.byKey(const Key('charts_weekly_review_section')),
        findsOneWidget,
      );
      expect(find.text('MONDAY · WEEK IN REVIEW'), findsOneWidget);
      expect(find.text('Last week in three numbers'), findsOneWidget);
      expect(find.text('63h'), findsWidgets);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('4 dump tasks waiting'), findsOneWidget);
      expect(find.text('Repeats you kept'), findsOneWidget);
      expect(find.text('Phase 4 preview'), findsOneWidget);
      expect(find.text('6 of 7 · 1 miss forgiven'), findsOneWidget);
      expect(find.text('Dump tasks cleared: 2 last week'), findsOneWidget);
    });

    testWidgets('/charts?review=week opens the review on any day', (
      tester,
    ) async {
      await _pump(
        tester,
        now: DateTime.utc(2026, 12, 16, 9),
        location: '/charts?review=week',
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.byKey(const Key('charts_weekly_review_section')),
        findsOneWidget,
      );
      expect(find.text('WEDNESDAY · WEEK IN REVIEW'), findsOneWidget);
      // Moving to another week hides it.
      await _tapKey(tester, 'charts_date_prev');
      expect(
        find.byKey(const Key('charts_weekly_review_section')),
        findsNothing,
      );
    });

    testWidgets('Month keeps P09a cards and adds the completion split', (
      tester,
    ) async {
      await _pump(tester, now: DateTime.utc(2026, 12, 15, 14));
      await _tapKey(tester, 'charts_segment_month');
      expect(
        find.byKey(const Key('charts_month_heatmap_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('charts_month_completion_split_card')),
        findsOneWidget,
      );
      expect(find.text('1 skipped'), findsOneWidget);
    });

    testWidgets('200% text: day, week with review, month without overflow', (
      tester,
    ) async {
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = previous);

      await _pump(tester, now: DateTime.utc(2026, 12, 14, 10), textScale: 2);
      await _tapKey(tester, 'charts_segment_week');
      await _tapKey(tester, 'charts_segment_month');
      expect(errors, isEmpty);
    });

    testWidgets('screen-reader summaries on the new charts', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, now: DateTime.utc(2026, 12, 15, 12, 30));
      expect(
        find.bySemanticsLabel(RegExp(r'^Your 24 hours\. 11\.5h still ahead')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Planned versus completed, so far today')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('Plan repeat length on a real in-memory PowerSync database', () {
    late PowerSyncDatabase db;

    setUp(() async {
      final factory = NativePowerSyncOpenFactory(path: ':memory:');
      final raw = factory.openNativeConnection(
        const SqliteOpenOptions(primaryConnection: true, readOnly: false),
      );
      db = PowerSyncDatabase.withDatabase(
        schema: planBPowerSyncSchema,
        database: SqliteDatabase.singleConnection(
          SqliteConnection.synchronousWrapper(raw),
        ),
      );
      await db.initialize();
    });

    tearDown(() => db.close());

    test(
      'updates the series from today on; past occurrences keep 1h',
      () async {
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 14));
        final ids = const UuidV4Generator();
        final seriesRepo = TaskSeriesRepository(
          database: db,
          clock: clock,
          idGenerator: ids,
        );
        final taskRepo = TaskRepository(
          database: db,
          clock: clock,
          idGenerator: ids,
        );
        final gym = await seriesRepo.createTaskSeries(
          userId: '11111111-1111-4111-8111-111111111111',
          title: 'Gym',
          kind: TaskKind.flexible,
          startMinute: 1080,
          durationMin: 60,
          rrule: 'FREQ=DAILY',
          startsOn: _d(1),
        );

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            idGeneratorProvider.overrideWithValue(ids),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
            taskRepositoryProvider.overrideWithValue(taskRepo),
          ],
        );
        addTearDown(container.dispose);

        final ok = await container
            .read(chartsActionsControllerProvider.notifier)
            .planRepeatLength(seriesId: gym.id, durationMin: 80);
        expect(ok, isTrue);

        final tasks = await taskRepo.getRange(_d(14), _d(16));
        int lengthOn(int day) => tasks
            .singleWhere((t) => t.title == 'Gym' && t.date == _d(day))
            .durationMin;
        expect(lengthOn(14), 60);
        expect(lengthOn(15), 80);
        expect(lengthOn(16), 80);

        final missing = await container
            .read(chartsActionsControllerProvider.notifier)
            .planRepeatLength(seriesId: 'nope', durationMin: 80);
        expect(missing, isFalse);
      },
    );
  });
}
