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
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_donut_chart.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart' hide Column;
import 'package:sqlite_async/sqlite_async.dart';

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

ProfileModel _profile({String displayName = 'Saba', String timeZone = 'UTC'}) {
  final ts = DateTime.utc(2026, 12, 13);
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

/// Computes an offset inside the donut ring at [minuteOfDay] (`0..1440`)
/// clockwise from 12 o'clock.
Offset _donutRingPoint(Offset center, double minuteOfDay) {
  final angle = -math.pi / 2 + (minuteOfDay / minutesPerDay) * 2 * math.pi;
  const r = (HomeDonutChart.outerRadius + HomeDonutChart.innerRadius) / 2;
  return Offset(
    center.dx + math.cos(angle) * r,
    center.dy + math.sin(angle) * r,
  );
}

void main() {
  group('HomeScreen with real in-memory PowerSync seed data', () {
    late PowerSyncDatabase db;
    late _MutableClock clock;
    late _SequentialIds ids;
    late ProfileRepository profileRepo;
    late LabelRepository labelRepo;
    late TaskSeriesRepository seriesRepo;
    late TaskRepository taskRepo;
    late DumpTaskRepository dumpRepo;

    const userId = '11111111-1111-4111-8111-111111111111';
    // Tuesday 2026-12-15 12:34 IST (07:04 UTC).
    final initialUtc = DateTime.utc(2026, 12, 15, 7, 4);
    final seedToday = DateTime.utc(2026, 12, 15);

    setUp(() async {
      db = await _openInMemoryDb();
      clock = _MutableClock(initialUtc);
      ids = _SequentialIds();
      profileRepo = ProfileRepository(database: db, clock: clock);
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      dumpRepo = DumpTaskRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );

      // Populate exact supabase/seed.sql data for Tuesday 2026-12-15.
      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Aarav',
        timeZone: 'Asia/Kolkata',
        onboardingDone: true,
      );

      final lblSleep = await labelRepo.createLabel(
        userId: userId,
        name: 'Sleep',
        colourKey: 'grey',
      );
      final lblRoutine = await labelRepo.createLabel(
        userId: userId,
        name: 'Routine',
        colourKey: 'light',
        sortOrder: 1,
      );
      final lblWork = await labelRepo.createLabel(
        userId: userId,
        name: 'Work',
        colourKey: 'blue',
        sortOrder: 2,
      );
      final lblHealth = await labelRepo.createLabel(
        userId: userId,
        name: 'Health',
        colourKey: 'green',
        sortOrder: 3,
      );
      final lblPersonal = await labelRepo.createLabel(
        userId: userId,
        name: 'Personal',
        colourKey: 'orange',
        sortOrder: 4,
      );

      final startsOn = addDays(seedToday, -21);
      // Sleep 11:00 PM (-60) to 7:00 AM (+420) = 480 min, crosses midnight.
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Sleep',
        labelId: lblSleep.id,
        kind: TaskKind.fixed,
        startMinute: -60,
        durationMin: 480,
        rrule: 'FREQ=DAILY',
        startsOn: startsOn,
      );
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Getting Ready',
        labelId: lblRoutine.id,
        kind: TaskKind.fixed,
        startMinute: 420,
        durationMin: 45,
        rrule: 'FREQ=DAILY',
        startsOn: startsOn,
      );
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Deep Work',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        startMinute: 570,
        durationMin: 180,
        rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
        startsOn: startsOn,
      );
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Lunch',
        labelId: lblRoutine.id,
        kind: TaskKind.flexible,
        startMinute: 780,
        durationMin: 45,
        rrule: 'FREQ=DAILY',
        startsOn: startsOn,
      );

      await taskRepo.createTask(
        userId: userId,
        title: 'Gym',
        labelId: lblHealth.id,
        kind: TaskKind.fixed,
        date: seedToday,
        startMinute: 1080,
        durationMin: 60,
        remindOffsetMin: 15,
      );
      await taskRepo.createTask(
        userId: userId,
        title: 'Read 20 pages',
        labelId: lblPersonal.id,
        kind: TaskKind.flexible,
        date: seedToday,
        durationMin: 45,
      );
      final roadmapTask = await taskRepo.createTask(
        userId: userId,
        title: 'Review Q4 roadmap',
        labelId: lblWork.id,
        kind: TaskKind.flexible,
        date: seedToday,
        startMinute: 900,
        durationMin: 60,
      );

      await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Research standing desk converters',
      );
      await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Call Mom about flights',
        source: DumpTaskSource.voice,
        sortOrder: 1,
      );
      final cleared = await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Review Q4 roadmap',
        sortOrder: 2,
      );
      await dumpRepo.markCleared(id: cleared.id, clearedTaskId: roadmapTask.id);
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'totals, duration strip, timeline, donut, and list agree with P04 '
      'DayBudget and update live when tasks change',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        addTearDown(router.dispose);

        final initialData = await tester.runAsync(() async {
          final tasks = await taskRepo.getRange(
            seedToday,
            addDays(seedToday, 1),
          );
          final profile = await profileRepo.getProfile(userId);
          final activeDumps = await dumpRepo.watchDumpTasks().first;
          return (
            tasks: tasks,
            profile: profile,
            dumpCount: activeDumps.length,
          );
        });
        final rawTasks = initialData!.tasks;
        final seedProfile = initialData.profile;
        final dumpCount = initialData.dumpCount;

        final expectedBudget = DayBudget.compute(
          date: seedToday,
          tasks: rawTasks,
          policy: const DayPolicy(timeZone: 'Asia/Kolkata'),
        );
        final expectedSlots = FreeSlots.compute(
          date: seedToday,
          tasks: rawTasks,
          countsTomorrow: expectedBudget.countsTomorrow,
        );

        final tasksController = StreamController<List<DayTask>>.broadcast();
        addTearDown(tasksController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(clock),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              authUserStreamProvider.overrideWith(
                (ref) => Stream<AuthUser?>.value(
                  const AuthUser(
                    id: userId,
                    email: 'demo@planb.app',
                    displayName: 'Aarav',
                  ),
                ),
              ),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(seedProfile),
              ),
              homeDayTasksProvider.overrideWith((ref) async* {
                yield rawTasks;
                yield* tasksController.stream;
              }),
              activeDumpTaskCountProvider.overrideWith(
                (ref) => Stream<int>.value(dumpCount),
              ),
            ],
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Greeting and date match seed profile & clock.
        expect(find.text('Aarav!'), findsOneWidget);
        expect(find.text('15 December, 2026'), findsOneWidget);
        expect(find.text('12:34 PM'), findsOneWidget);

        // 2. Duration strip legend agrees with DayBudget:
        //    12h 45m Fixed · 2h 30m Flexible · 8h 45m Available.
        expect(expectedBudget.fixedMin, 765);
        expect(expectedBudget.flexibleMin, 150);
        expect(expectedBudget.plannedMin, 915);
        expect(expectedBudget.availableMin, 525);
        expect(expectedBudget.untimedMin, 45);
        expect(expectedBudget.taskCount, 7);

        expect(find.textContaining('12h 45m Fixed'), findsOneWidget);
        expect(find.textContaining('2h 30m Flexible'), findsOneWidget);
        expect(find.textContaining('8h 45m Available'), findsOneWidget);
        // Terminology check: never "Negotiable" or "Logs".
        expect(find.textContaining('Negotiable'), findsNothing);
        expect(find.textContaining('Logs'), findsNothing);

        // 3. Donut default state ("Planned"): 15h 15m · 7 Tasks · 45m unplaced.
        expect(find.byKey(const Key('home_donut_title')), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Planned',
        );
        final durationText = tester
            .widget<Text>(find.byKey(const Key('home_donut_duration')))
            .textSpan!
            .toPlainText();
        expect(durationText, '15h 15m');
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '7 Tasks',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_unplaced')))
              .data,
          '45m unplaced',
        );

        // 4. Cycle donut centre: Planned -> Available -> Fixed -> Flexible
        //    -> Planned.
        final donutRect = tester.getRect(
          find.byKey(const Key('home_donut_gesture')),
        );
        final donutCenter = donutRect.center;

        await tester.tapAt(donutCenter);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Available',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '8h 45m',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '2 in Task Dump',
        );

        await tester.tapAt(donutCenter);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Fixed',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '12h 45m',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '4 Tasks',
        );

        await tester.tapAt(donutCenter);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Flexible',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '2h 30m',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '3 Tasks',
        );

        await tester.tapAt(donutCenter);
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Planned',
        );

        // 5. Tap Deep Work arc (10:30 AM = 630 min) -> shows Work label total
        //    (Deep Work 3h + Review Q4 roadmap 1h = 4h) and Deep Work range.
        await tester.tapAt(_donutRingPoint(donutCenter, 630));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Work',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '4h',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '9:30 AM \u2013 12:30 PM',
        );

        // 6. Tap free arc (5:00 PM = 1020 min, inside 4 PM - 6 PM slot) ->
        //    shows 2h and 4 PM – 6 PM.
        await tester.tapAt(_donutRingPoint(donutCenter, 1020));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Text>(find.byKey(const Key('home_donut_title'))).data,
          'Available',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '2h',
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_subtitle')))
              .data,
          '4 PM \u2013 6 PM',
        );

        // 7. Scroll through Today's list and verify tasks, free slots,
        //    "ANYTIME TODAY", and "TONIGHT · COUNTS TOMORROW".
        final scrollView = find.byKey(
          const PageStorageKey<String>('home_tab_scroll'),
        );
        await tester.scrollUntilVisible(
          find.text('Deep Work'),
          200,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('Deep Work'), findsOneWidget);
        expect(find.text('Gym'), findsOneWidget);

        // Every FreeSlot from P04 appears as an "Add New Task" row.
        for (final slot in expectedSlots) {
          final key = ValueKey<String>(
            'home_slot_${slot.startMinute}_${slot.endMinute}',
          );
          await tester.scrollUntilVisible(
            find.byKey(key),
            200,
            scrollable: find.descendant(
              of: scrollView,
              matching: find.byType(Scrollable),
            ),
          );
          expect(find.byKey(key), findsOneWidget);
        }

        // Anytime today section with untimed "Read 20 pages".
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_anytime_section')),
          200,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('ANYTIME TODAY'), findsOneWidget);
        expect(find.text('Read 20 pages'), findsOneWidget);
        expect(find.text('No time set'), findsOneWidget);

        // Tonight · Counts tomorrow section with faded Sleep (11 PM – 7 AM).
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_counts_tomorrow_section')),
          200,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('TONIGHT · COUNTS TOMORROW'), findsOneWidget);
        expect(
          find.text("Crosses midnight, so it comes out of Wednesday's 24h."),
          findsOneWidget,
        );

        // 8. Live reactivity: insert a new 1h Flexible task into SQLite and
        //    verify Home updates automatically without reload.
        final updatedTasks = await tester.runAsync(() async {
          await taskRepo.createTask(
            userId: userId,
            title: 'Evening Walk',
            kind: TaskKind.flexible,
            date: seedToday,
            startMinute: 1200, // 8 PM - 9 PM
            durationMin: 60,
          );
          return await taskRepo.getRange(seedToday, addDays(seedToday, 1));
        });
        tasksController.add(updatedTasks!);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Evening Walk'),
          -200,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('Evening Walk'), findsOneWidget);

        // Scroll back to top and check updated totals (Flexible 2h30m -> 3h30m,
        // Available 8h45m -> 7h45m).
        await tester.scrollUntilVisible(
          find.textContaining('3h 30m Flexible'),
          -300,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.textContaining('3h 30m Flexible'), findsOneWidget);
        expect(find.textContaining('7h 45m Available'), findsOneWidget);
      },
    );
  });

  group('HomeScreen states, routing, midnight rule & 200% text scale', () {
    final today = DateTime.utc(2026, 12, 15);
    final tomorrow = DateTime.utc(2026, 12, 16);
    final fixedClock = FixedClock(DateTime.utc(2026, 12, 15, 12, 34));

    Future<void> pumpHome(
      WidgetTester tester, {
      required AsyncValue<List<DayTask>> tasksAsync,
      int dumpCount = 0,
      Clock? clock,
      bool tickEnabled = false,
      double textScale = 1.0,
      ThemeMode themeMode = ThemeMode.light,
      String displayName = 'Saba',
    }) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            clockProvider.overrideWithValue(clock ?? fixedClock),
            homeLiveTickerEnabledProvider.overrideWithValue(tickEnabled),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(
                _profile(displayName: displayName),
              ),
            ),
            homeDayTasksProvider.overrideWith((ref) {
              return tasksAsync.when(
                data: Stream<List<DayTask>>.value,
                loading: () => const Stream<List<DayTask>>.empty(),
                error: Stream<List<DayTask>>.error,
              );
            }),
            activeDumpTaskCountProvider.overrideWith(
              (ref) => Stream<int>.value(dumpCount),
            ),
          ],
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 850),
              textScaler: TextScaler.linear(textScale),
            ),
            child: MaterialApp.router(
              theme: buildPlanBThemeData(Brightness.light),
              darkTheme: buildPlanBThemeData(Brightness.dark),
              themeMode: themeMode,
              routerConfig: router,
            ),
          ),
        ),
      );
      if (tickEnabled) {
        await tester.pump();
      } else {
        await tester.pumpAndSettle();
      }
    }

    testWidgets(
      'empty state shows Planned 0h · 0 Tasks and 24H Add New Task row '
      'that pre-fills Create Task',
      (tester) async {
        await pumpHome(tester, tasksAsync: const AsyncValue.data(<DayTask>[]));

        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_donut_duration')))
              .textSpan!
              .toPlainText(),
          '0h',
        );
        expect(find.text('0 Tasks'), findsOneWidget);
        expect(find.text('Add New Task'), findsOneWidget);
        expect(find.text('24H'), findsOneWidget);
        expect(find.text('12 AM \u2013 12 AM'), findsOneWidget);

        await tester.ensureVisible(find.text('Add New Task'));
        await tester.tap(find.text('Add New Task'));
        await tester.pumpAndSettle();

        expect(find.text('Create a New Task'), findsOneWidget);
        expect(find.text('Tue, 15 Dec 2026'), findsOneWidget);
        expect(find.text('12 AM'), findsOneWidget);
        expect(find.text('24h'), findsOneWidget);
      },
    );

    testWidgets('tapping a task opens Task Detail sheet and tapping free slot '
        'pre-fills Create Task', (tester) async {
      final workLabel = _label('l-work', 'Work', 'blue');
      final tasks = <DayTask>[
        DayTask(
          id: 'task-work-1',
          title: 'Client Workshop',
          label: workLabel,
          kind: TaskKind.fixed,
          date: today,
          startMinute: 540, // 9 AM - 12 PM
          durationMin: 180,
        ),
      ];

      await pumpHome(tester, tasksAsync: AsyncValue.data(tasks));

      // Tap the task row -> opens Task Detail sheet.
      await tester.dragUntilVisible(
        find.text('Client Workshop'),
        find.byType(ListView).first,
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Client Workshop'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('task_detail_not_found')), findsOneWidget);

      // Close Task Detail back to Home.
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Tap the 12 PM - 12 AM free slot -> pre-fills Create Task.
      final afternoonSlot = find.byKey(
        const ValueKey<String>('home_slot_720_1440'),
      );
      await tester.dragUntilVisible(
        afternoonSlot,
        find.byType(ListView).first,
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      await tester.tap(afternoonSlot);
      await tester.pumpAndSettle();
      expect(find.text('Create a New Task'), findsOneWidget);
      expect(find.text('12 PM'), findsOneWidget);
      expect(find.text('12h'), findsOneWidget);
    });

    testWidgets(
      'over-24h state shows Available 0h and Over by 1h 30m warning with '
      'Flexible task chips',
      (tester) async {
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: _label('l-sleep', 'Sleep', 'green'),
            kind: TaskKind.fixed,
            date: today,
            startMinute: 0,
            durationMin: 480,
          ),
          DayTask(
            id: 'work',
            title: 'Deep Work',
            label: _label('l-work', 'Work', 'blue'),
            kind: TaskKind.fixed,
            date: today,
            startMinute: 480,
            durationMin: 720,
          ),
          DayTask(
            id: 'chill',
            title: 'Chill',
            label: _label('l-chill', 'Chill', 'pink'),
            kind: TaskKind.flexible,
            date: today,
            startMinute: 1200,
            durationMin: 210,
          ),
          DayTask(
            id: 'gym',
            title: 'Gym',
            label: _label('l-gym', 'Health', 'orange'),
            kind: TaskKind.flexible,
            date: today,
            durationMin: 120,
          ),
        ];

        await pumpHome(tester, tasksAsync: AsyncValue.data(tasks));

        expect(
          find.byKey(const Key('home_over_budget_banner')),
          findsOneWidget,
        );
        expect(find.text('Over by 1h 30m'), findsOneWidget);
        expect(find.textContaining('0h Available'), findsOneWidget);
        expect(find.text('Chill · 3h 30m'), findsOneWidget);
        expect(find.text('Gym · 2h'), findsOneWidget);
      },
    );

    testWidgets(
      'evening before midnight-crossing sleep shows it faded and excludes its '
      'minutes from today',
      (tester) async {
        final tasks = <DayTask>[
          DayTask(
            id: 'work',
            title: 'Work',
            label: _label('l-work', 'Work', 'blue'),
            kind: TaskKind.fixed,
            date: today,
            startMinute: 540,
            durationMin: 240,
          ),
          // Tomorrow's 8h Sleep starting 11 PM tonight (-60 on tomorrow).
          DayTask(
            id: 'sleep-tomorrow',
            title: 'Sleep',
            label: _label('l-sleep', 'Sleep', 'green'),
            kind: TaskKind.fixed,
            date: tomorrow,
            startMinute: -60,
            durationMin: 480,
          ),
        ];

        await pumpHome(tester, tasksAsync: AsyncValue.data(tasks));

        // Sleep's 8h is excluded from today's 4h Fixed / 20h Available.
        expect(find.textContaining('4h Fixed'), findsOneWidget);
        expect(find.textContaining('20h Available'), findsOneWidget);
        expect(find.text('1 Task'), findsOneWidget);

        final scrollView = find.byKey(
          const PageStorageKey<String>('home_tab_scroll'),
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('home_counts_tomorrow_section')),
          200,
          scrollable: find.descendant(
            of: scrollView,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text('TONIGHT · COUNTS TOMORROW'), findsOneWidget);
        expect(find.text('Sleep'), findsOneWidget);
        expect(find.text('11 PM \u2013 7 AM'), findsOneWidget);
      },
    );

    testWidgets('loading and error states render calmly without crashing', (
      tester,
    ) async {
      await pumpHome(
        tester,
        tasksAsync: const AsyncValue<List<DayTask>>.loading(),
        tickEnabled: true,
      );
      expect(find.byKey(const Key('home_loading_state')), findsOneWidget);
      expect(find.text('Loading your day...'), findsOneWidget);

      final errorRouter = createAppRouter();
      addTearDown(errorRouter.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            clockProvider.overrideWithValue(fixedClock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(_profile()),
            ),
            homeDaySnapshotProvider.overrideWithValue(
              AsyncValue<HomeDaySnapshot>.error(
                StateError('disk error'),
                StackTrace.empty,
              ),
            ),
          ],
          child: PlanBApp(routerOverride: errorRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_error_state')), findsOneWidget);
      expect(find.text("Couldn't load today's schedule"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets(
      'scales to 200% text size without overflow across normal, untimed, and '
      'over-24h states',
      (tester) async {
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: _label('l-sleep', 'Sleep', 'green'),
            kind: TaskKind.fixed,
            date: today,
            startMinute: 0,
            durationMin: 480,
          ),
          DayTask(
            id: 'work',
            title: 'Deep Focus Architecture Review',
            label: _label('l-work', 'Work', 'blue'),
            kind: TaskKind.fixed,
            date: today,
            startMinute: 480,
            durationMin: 720,
          ),
          DayTask(
            id: 'chill',
            title: 'Evening Wind Down',
            label: _label('l-chill', 'Chill', 'pink'),
            kind: TaskKind.flexible,
            date: today,
            startMinute: 1200,
            durationMin: 210,
          ),
          DayTask(
            id: 'read',
            title: 'Read 30 pages',
            label: _label('l-personal', 'Personal', 'orange'),
            kind: TaskKind.flexible,
            date: today,
            durationMin: 120,
          ),
        ];

        await pumpHome(
          tester,
          tasksAsync: AsyncValue.data(tasks),
          textScale: 2,
          displayName: 'Alexandria',
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Over by 1h 30m'), findsOneWidget);
        expect(find.text('ANYTIME TODAY'), findsOneWidget);
      },
    );
  });

  group('HomeCountdownClock ticker isolation & midnight rollover', () {
    testWidgets(
      'ticks smoothly inside isolated RepaintBoundary without rebuilding '
      'siblings, pauses in background, and fires midnight rollover',
      (tester) async {
        final mutableClock = _MutableClock(
          DateTime.utc(2026, 12, 15, 23, 59, 58),
        );
        var siblingBuildCount = 0;
        var midnightRollovers = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: Scaffold(
              body: Column(
                children: [
                  Builder(
                    builder: (context) {
                      siblingBuildCount += 1;
                      return const Text('Sibling');
                    },
                  ),
                  HomeCountdownClock(
                    clock: mutableClock,
                    policy: const DayPolicy(),
                    onMidnightCrossed: () => midnightRollovers += 1,
                  ),
                ],
              ),
            ),
          ),
        );

        expect(siblingBuildCount, 1);
        expect(
          find.byKey(const Key('home_countdown_repaint_boundary')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_countdown_value')))
              .data,
          '0.00056',
        );

        // Advance clock by 1 second and pump a frame -> countdown updates,
        // sibling does NOT rebuild!
        mutableClock.advance(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 50));
        expect(siblingBuildCount, 1);
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_countdown_value')))
              .data,
          '0.00028',
        );

        // Pause lifecycle -> advancing clock does NOT tick while backgrounded.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        mutableClock.advance(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_countdown_value')))
              .data,
          '0.00028',
        );

        // Resume across midnight -> countdown resets to ~24h and fires
        // rollover!
        mutableClock.current = DateTime.utc(2026, 12, 16, 0, 0, 1);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(midnightRollovers, 1);
        expect(siblingBuildCount, 1);
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_countdown_value')))
              .data,
          '23.99972',
        );
      },
    );

    testWidgets(
      'full HomeScreen keeps donut & timeline RepaintBoundaries clean while '
      'countdown ticks (< 8ms/frame)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final mutableClock = _MutableClock(DateTime.utc(2026, 12, 15, 12, 34));
        final today = DateTime.utc(2026, 12, 15);
        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(mutableClock),
              homeLiveTickerEnabledProvider.overrideWithValue(true),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(_profile()),
              ),
              homeDayTasksProvider.overrideWith(
                (ref) => Stream<List<DayTask>>.value(<DayTask>[
                  DayTask(
                    id: 'perf-sleep',
                    title: 'Sleep',
                    label: _label('l-sleep', 'Sleep', 'green'),
                    kind: TaskKind.fixed,
                    date: today,
                    startMinute: 0,
                    durationMin: 480,
                  ),
                  DayTask(
                    id: 'perf-work',
                    title: 'Work',
                    label: _label('l-work', 'Work', 'blue'),
                    kind: TaskKind.fixed,
                    date: today,
                    startMinute: 540,
                    durationMin: 240,
                  ),
                ]),
              ),
              activeDumpTaskCountProvider.overrideWith(
                (ref) => Stream<int>.value(3),
              ),
            ],
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump();
        await tester.pump();

        final donutBox = tester.renderObject(
          find.byKey(const Key('home_donut_painter')),
        );
        final countdownBoundary = tester.renderObject(
          find.byKey(const Key('home_countdown_repaint_boundary')),
        ) as RenderRepaintBoundary;
        final donutBoundary = tester.renderObject(
          find
              .ancestor(
                of: find.byKey(const Key('home_donut_painter')),
                matching: find.byType(RepaintBoundary),
              )
              .first,
        ) as RenderRepaintBoundary;
        expect(identical(countdownBoundary, donutBoundary), isFalse);
        expect(donutBox.debugNeedsPaint, isFalse);

        final initialDonutSymmetric = donutBoundary.debugSymmetricPaintCount;
        final initialDonutAsymmetric = donutBoundary.debugAsymmetricPaintCount;
        final initialCountdownSymmetric =
            countdownBoundary.debugSymmetricPaintCount;
        final initialCountdownAsymmetric =
            countdownBoundary.debugAsymmetricPaintCount;

        // Pump 30 consecutive countdown ticks (each advancing real clock 40ms
        // so the 5-decimal value changes every single frame) and time builds.
        final sw = Stopwatch()..start();
        for (var i = 0; i < 30; i++) {
          mutableClock.advance(const Duration(milliseconds: 40));
          await tester.pump(const Duration(milliseconds: 40));
        }
        sw.stop();

        // Only the countdown RepaintBoundary repainted independently
        // (asymmetric paints grew, symmetric paints stayed flat), and the
        // donut boundary had zero extra paints!
        expect(
          countdownBoundary.debugAsymmetricPaintCount,
          greaterThanOrEqualTo(initialCountdownAsymmetric + 25),
        );
        expect(
          countdownBoundary.debugSymmetricPaintCount,
          equals(initialCountdownSymmetric),
        );
        expect(
          donutBoundary.debugSymmetricPaintCount,
          equals(initialDonutSymmetric),
        );
        expect(
          donutBoundary.debugAsymmetricPaintCount,
          equals(initialDonutAsymmetric),
        );
        // Average per-frame build/pump time stays well under 8 ms.
        final avgMs = sw.elapsedMicroseconds / 30 / 1000.0;
        expect(avgMs, lessThan(8.0));
      },
    );
  });
}
