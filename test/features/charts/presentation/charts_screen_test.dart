import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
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
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/charts/presentation/widgets/month_heatmap_card.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart' hide Column;
import 'package:sqlite_async/sqlite_async.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

Future<PowerSyncDatabase> _openInMemoryDb() async {
  final factory = NativePowerSyncOpenFactory(path: ':memory:');
  final raw = factory.openNativeConnection(
    const SqliteOpenOptions(primaryConnection: true, readOnly: false),
  );
  final db = PowerSyncDatabase.withDatabase(
    schema: planBPowerSyncSchema,
    database: SqliteDatabase.singleConnection(
      SqliteConnection.synchronousWrapper(raw),
    ),
  );
  await db.initialize();
  return db;
}

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12);
  return LabelModel(
    id: id,
    userId: 'user-1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

ProfileModel _profile({String displayName = 'Saba', String timeZone = 'UTC'}) {
  final ts = DateTime.utc(2026, 12);
  return ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: displayName,
    timeZone: timeZone,
    onboardingDone: true,
    createdAt: ts,
    updatedAt: ts,
  );
}

List<DayTask> _sampleWeekTasks() {
  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblMeals = _label('l-meals', 'Meals', 'orange');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  final tasks = <DayTask>[];
  // ISO Week Mon 2026-12-07 .. Sun 2026-12-13 (+ Mon 2026-12-14 Sleep)
  for (var i = 0; i < 8; i++) {
    final day = DateTime.utc(2026, 12, 7 + i);
    tasks.add(
      DayTask(
        id: 'sleep-$i',
        title: 'Sleep',
        label: lblSleep,
        kind: TaskKind.fixed,
        date: day,
        startMinute: -60,
        durationMin: 480,
      ),
    );
    if (i < 5) {
      tasks.add(
        DayTask(
          id: 'work-$i',
          title: 'Deep Work',
          label: lblWork,
          kind: TaskKind.fixed,
          date: day,
          startMinute: 540,
          durationMin: 240,
        ),
      );
    }
    if (i < 7) {
      tasks.add(
        DayTask(
          id: 'lunch-$i',
          title: 'Lunch',
          label: lblMeals,
          kind: TaskKind.flexible,
          date: day,
          startMinute: 780,
          durationMin: 60,
        ),
      );
    }
  }
  // Add an unlabeled Flexible task on Tue 8 Dec so "No label" appears.
  tasks
    ..add(
      DayTask(
        id: 'unlabeled-tue',
        title: 'Errands',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 8),
        startMinute: 960,
        durationMin: 120,
      ),
    )
    ..add(
      DayTask(
        id: 'chill-tue',
        title: 'Walk',
        label: lblChill,
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 8),
        durationMin: 60,
      ),
    );
  return tasks;
}

void main() {
  group('ChartsScreen with real in-memory PowerSync SQLite', () {
    late PowerSyncDatabase db;
    late FixedClock clock;
    late _SequentialIds ids;
    late ProfileRepository profileRepo;
    late LabelRepository labelRepo;
    late TaskSeriesRepository seriesRepo;
    late TaskRepository taskRepo;
    late TodoRepository todoRepo;
    late DumpTaskRepository dumpRepo;

    const userId = '11111111-1111-4111-8111-111111111111';
    // Tue 2026-12-15 14:00 UTC.
    final nowUtc = DateTime.utc(2026, 12, 15, 14);
    final today = DateTime.utc(2026, 12, 15);

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FixedClock(nowUtc);
      ids = _SequentialIds();
      profileRepo = ProfileRepository(database: db, clock: clock);
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      todoRepo = TodoRepository(database: db, clock: clock, idGenerator: ids);
      dumpRepo = DumpTaskRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );

      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Aarav',
        onboardingDone: true,
      );

      final lblSleep = await labelRepo.createLabel(
        userId: userId,
        name: 'Sleep',
        colourKey: 'green',
      );
      final lblWork = await labelRepo.createLabel(
        userId: userId,
        name: 'Work',
        colourKey: 'blue',
      );

      // Midnight-crossing daily Sleep (11 PM - 7 AM = 480m Fixed).
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Sleep',
        labelId: lblSleep.id,
        kind: TaskKind.fixed,
        startMinute: -60,
        durationMin: 480,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12),
      );
      // Daily Work block (9 AM - 12 PM = 180m Fixed).
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Deep Work',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        startMinute: 540,
        durationMin: 180,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12),
      );
      // One-off untimed Flexible task today (60m).
      await taskRepo.createTask(
        userId: userId,
        title: 'Read book',
        kind: TaskKind.flexible,
        date: today,
        durationMin: 60,
      );
      // Todos & dump tasks (must NEVER count as scheduled time!).
      await todoRepo.createTodo(userId: userId, title: 'Pay rent', date: today);
      final activeDump = await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Organize desk',
      );
      expect(activeDump.isCleared, isFalse);
      final clearedDump = await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Book flight',
      );
      await dumpRepo.markCleared(id: clearedDump.id, clearedTaskId: 'linked-1');
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'Day chart totals match HomeDaySnapshot totals and react to writes',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/charts');
        addTearDown(router.dispose);

        final initial = await tester.runAsync(() async {
          final tasks = await taskRepo.getRange(today, addDays(today, 1));
          final profile = await profileRepo.getProfile(userId);
          final cleared = await dumpRepo.watchClearedDumpTimestamps().first;
          return (tasks: tasks, profile: profile, cleared: cleared);
        });

        final tasksController = StreamController<List<DayTask>>.broadcast();
        final clearedController = StreamController<List<DateTime>>.broadcast();
        addTearDown(tasksController.close);
        addTearDown(clearedController.close);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(initial!.profile),
            ),
            homeDayTasksProvider.overrideWith((ref) async* {
              yield initial!.tasks;
              yield* tasksController.stream;
            }),
            chartsRangeTasksProvider.overrideWith((ref) async* {
              yield initial!.tasks;
              yield* tasksController.stream;
            }),
            chartsClearedDumpTimestampsProvider.overrideWith((ref) async* {
              yield initial!.cleared;
              yield* clearedController.stream;
            }),
          ],
        );
        addTearDown(container.dispose);

        // Keep Home snapshot subscribed so we can assert exact equality.
        final homeSub = container.listen(homeDaySnapshotProvider, (_, _) {});
        final chartsSub = container.listen(
          chartsViewSnapshotProvider,
          (_, _) {},
        );
        addTearDown(homeSub.close);
        addTearDown(chartsSub.close);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 120));

        final homeSnap = container.read(homeDaySnapshotProvider).requireValue;
        final chartSnap = container
            .read(chartsViewSnapshotProvider)
            .requireValue;
        expect(chartSnap.kind, ChartsRangeKind.day);
        expect(chartSnap.day!.budget, homeSnap.budget);
        // 480 + 180 = 660m (11h) Fixed, 60m (1h) Flexible, 720m (12h) Avail.
        expect(chartSnap.day!.budget.fixedMin, 660);
        expect(chartSnap.day!.budget.flexibleMin, 60);
        expect(chartSnap.day!.budget.availableMin, 720);
        expect(chartSnap.day!.clearedDumpCount, 1);

        expect(find.byKey(const Key('charts_day_radial_card')), findsOneWidget);
        // 480 + 180 + 60 = 720m planned in the By label card.
        expect(find.text('12h planned'), findsOneWidget);

        // Insert a new 2h Flexible task into SQLite -> Charts & Home stay
        // aligned and update reactively.
        final updatedTasks = await tester.runAsync(() async {
          await taskRepo.createTask(
            userId: userId,
            title: 'Evening Run',
            kind: TaskKind.flexible,
            date: today,
            startMinute: 1080,
            durationMin: 120,
          );
          return await taskRepo.getRange(today, addDays(today, 1));
        });
        tasksController.add(updatedTasks!);
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 120));

        final updatedHome = container
            .read(homeDaySnapshotProvider)
            .requireValue;
        final updatedChart = container
            .read(chartsViewSnapshotProvider)
            .requireValue;
        expect(updatedChart.day!.budget, updatedHome.budget);
        expect(updatedChart.day!.budget.flexibleMin, 180);
        expect(updatedChart.day!.budget.availableMin, 600);
      },
    );
  });

  group(
    'ChartsScreen navigation, legends, states, accessibility, and perf',
    () {
      final fixedClock = FixedClock(DateTime.utc(2026, 12, 8, 14));
      final sampleTasks = _sampleWeekTasks();
      final sampleCleared = <DateTime>[
        DateTime.utc(2026, 12, 2, 10),
        DateTime.utc(2026, 12, 7, 15),
        DateTime.utc(2026, 12, 8, 11),
        DateTime.utc(2026, 12, 8, 13),
      ];

      Future<void> pumpCharts(
        WidgetTester tester, {
        List<DayTask>? tasks,
        List<DateTime>? cleared,
        AsyncValue<ChartsViewSnapshot>? snapshotOverride,
        double textScale = 1.0,
        Size size = const Size(390, 850),
      }) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/charts');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              clockProvider.overrideWithValue(fixedClock),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(_profile()),
              ),
              chartsRangeTasksProvider.overrideWith(
                (ref) => Stream<List<DayTask>>.value(tasks ?? sampleTasks),
              ),
              chartsClearedDumpTimestampsProvider.overrideWith(
                (ref) => Stream<List<DateTime>>.value(cleared ?? sampleCleared),
              ),
              if (snapshotOverride != null)
                chartsViewSnapshotProvider.overrideWithValue(snapshotOverride),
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

      testWidgets(
        'switches Day/Week/Month, sub-views, date navigation, and tappable legends',
        (tester) async {
          await pumpCharts(tester);

          // Day view cards present (R6).
          expect(
            find.byKey(const Key('charts_day_radial_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_day_completion_split_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_day_by_label_card')),
            findsOneWidget,
          );

          // Tap the Deep Work slice (9 AM – 1 PM) at 11 AM -> readout.
          final radial = find.byKey(const Key('charts_day_radial'));
          final size = tester.getSize(radial).width;
          final outer = size / 2 - size * 0.12;
          const angle = -math.pi / 2 + 660 / 1440 * 2 * math.pi;
          await tester.tapAt(
            tester.getCenter(radial) +
                Offset(math.cos(angle), math.sin(angle)) * outer,
          );
          await tester.pump(const Duration(milliseconds: 150));
          expect(find.text('Deep Work · 9 AM – 1 PM · Work'), findsOneWidget);

          // Navigate to next day -> shows "Today" jump pill, then jump back.
          await tester.tap(find.byKey(const Key('charts_date_next')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(find.text('Wed, 9 Dec'), findsOneWidget);
          expect(find.text('Today'), findsOneWidget);
          await tester.tap(find.byKey(const Key('charts_date_label')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(find.text('Today · Tue, 8 Dec'), findsOneWidget);

          // Switch to Week Overview.
          await tester.tap(find.byKey(const Key('charts_segment_week')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const Key('charts_week_allocation_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_week_intensity_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_week_realism_card')),
            findsOneWidget,
          );
          // Not Monday and not requested -> no weekly review.
          expect(
            find.byKey(const Key('charts_weekly_review_section')),
            findsNothing,
          );
          expect(
            find.byKey(const Key('charts_subview_byLabel')),
            findsOneWidget,
          );

          // Switch to By label sub-view & tap "No label" row.
          await tester.tap(find.byKey(const Key('charts_subview_byLabel')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const Key('charts_by_label_donut_card')),
            findsOneWidget,
          );
          expect(find.text('No label'), findsOneWidget);
          final noLabelRow = find.byKey(
            const Key('charts_by_label_row___no_label__'),
          );
          await tester.ensureVisible(noLabelRow);
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(noLabelRow);
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            tester
                .widget<Text>(
                  find.byKey(const Key('charts_by_label_center_value')),
                )
                .data,
            '2h',
          );

          // Scroll back to top and switch to Patterns sub-view.
          await tester.ensureVisible(
            find.byKey(const Key('charts_subview_patterns')),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(find.byKey(const Key('charts_subview_patterns')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const Key('charts_patterns_heatmap_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_patterns_insights_card')),
            findsOneWidget,
          );
          expect(find.text('Dump tasks cleared: 3 this week'), findsOneWidget);
          expect(find.text('2 more than last week.'), findsOneWidget);

          // Switch to Month Overview.
          await tester.ensureVisible(
            find.byKey(const Key('charts_segment_month')),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(find.byKey(const Key('charts_segment_month')));
          await tester.pump(const Duration(milliseconds: 150));
          await tester.tap(find.byKey(const Key('charts_subview_overview')));
          await tester.pump(const Duration(milliseconds: 150));
          expect(
            find.byKey(const Key('charts_month_heatmap_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('charts_month_summary_card')),
            findsOneWidget,
          );
          expect(find.text('December 2026'), findsOneWidget);
          expect(find.text('4 tasks'), findsOneWidget);
        },
      );

      testWidgets('renders Empty, Loading, and Error states cleanly', (
        tester,
      ) async {
        // Empty state.
        await pumpCharts(tester, tasks: const <DayTask>[]);
        expect(find.byKey(const Key('charts_empty_card')), findsOneWidget);
        expect(find.text('No tasks planned yet'), findsOneWidget);
        expect(find.text('0h'), findsOneWidget);

        // Loading state.
        await pumpCharts(
          tester,
          snapshotOverride: const AsyncValue<ChartsViewSnapshot>.loading(),
        );
        expect(find.byKey(const Key('charts_loading_section')), findsOneWidget);

        // Error state.
        await pumpCharts(
          tester,
          snapshotOverride: AsyncValue<ChartsViewSnapshot>.error(
            Exception('db failed'),
            StackTrace.empty,
          ),
        );
        expect(find.byKey(const Key('charts_error_card')), findsOneWidget);
        expect(find.byKey(const Key('charts_retry_button')), findsOneWidget);
      });

      testWidgets('scales to 200% text size without overflow on all views', (
        tester,
      ) async {
        final errors = <FlutterErrorDetails>[];
        final previousOnError = FlutterError.onError;
        FlutterError.onError = errors.add;
        addTearDown(() => FlutterError.onError = previousOnError);

        await pumpCharts(tester, textScale: 2);
        await tester.tap(find.byKey(const Key('charts_segment_week')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('charts_subview_byLabel')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('charts_subview_patterns')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('charts_segment_month')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(const Key('charts_subview_overview')));
        await tester.pump(const Duration(milliseconds: 150));

        expect(errors, isEmpty);
      });

      testWidgets(
        'Month view for a busy user (310 tasks) builds and paints cleanly in '
        'isolated RepaintBoundary well under 16ms/frame',
        (tester) async {
          final lblWork = _label('l-work', 'Work', 'blue');
          final lblHealth = _label('l-health', 'Health', 'green');
          final busyTasks = <DayTask>[];
          for (var day = 1; day <= 31; day++) {
            final d = DateTime.utc(2026, 12, day);
            for (var k = 0; k < 10; k++) {
              busyTasks.add(
                DayTask(
                  id: 'busy-$day-$k',
                  title: 'Block $k',
                  label: k.isEven ? lblWork : lblHealth,
                  kind: k < 6 ? TaskKind.fixed : TaskKind.flexible,
                  date: d,
                  startMinute: k * 85,
                  durationMin: 60,
                ),
              );
            }
          }

          await pumpCharts(tester, tasks: busyTasks);
          await tester.tap(find.byKey(const Key('charts_segment_month')));
          await tester.pump(const Duration(milliseconds: 150));

          expect(find.byType(MonthHeatmapCard), findsOneWidget);
          // Verify heatmap is isolated in a RepaintBoundary for cheap repaints.
          final repaintBoundaries = find.descendant(
            of: find.byType(MonthHeatmapCard),
            matching: find.byType(RepaintBoundary),
          );
          expect(repaintBoundaries, findsWidgets);

          // Measure 10 consecutive frame ticks (markNeedsPaint + pump) on the
          // busy Month view.
          final renderObj = tester.renderObject<RenderRepaintBoundary>(
            repaintBoundaries.first,
          );
          final sw = Stopwatch()..start();
          for (var i = 0; i < 10; i++) {
            renderObj.markNeedsPaint();
            await tester.pump(const Duration(milliseconds: 16));
          }
          sw.stop();
          final avgMsPerFrame = sw.elapsedMicroseconds / 10 / 1000.0;
          expect(avgMsPerFrame, lessThan(16.0));
        },
      );
    },
  );
}
