import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart' hide Column;
import 'package:sqlite_async/sqlite_async.dart';

class _SeqIds implements IdGenerator {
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

Future<void> _pumpStreams(WidgetTester tester, {int ticks = 4}) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  await tester.pump(const Duration(milliseconds: 260));
}

/// Awaits a database call while pumping. The app's live queries share the one
/// connection, so waiting without pumping can block on them forever.
Future<T> _pumpUntilDone<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  unawaited(future.whenComplete(() => done = true));
  for (var i = 0; i < 100 && !done; i++) {
    await _pumpStreams(tester, ticks: 1);
  }
  expect(done, isTrue, reason: 'Database call did not finish');
  return await future;
}

String? _detailTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('task_detail_title'))).data;

void main() {
  group('Calendar, Home & Task Detail integration (SQLite seed data)', () {
    late PowerSyncDatabase db;
    late FixedClock clock;
    late _SeqIds ids;
    late RecordingPlanBAnalytics analytics;
    late ProfileRepository profileRepo;
    late LabelRepository labelRepo;
    late TaskSeriesRepository seriesRepo;
    late TaskRepository taskRepo;
    late DumpTaskRepository dumpRepo;

    const userId = '11111111-1111-4111-8111-111111111111';
    // Tuesday 2026-12-15 12:34 IST (07:04 UTC).
    final initialUtc = DateTime.utc(2026, 12, 15, 7, 4);
    final seedToday = DateTime.utc(2026, 12, 15);
    const seedIso = '2026-12-15';

    late String oneOffLunchId;
    late String repeatingWorkSeriesId;

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FixedClock(initialUtc);
      ids = _SeqIds();
      analytics = RecordingPlanBAnalytics();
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

      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Aarav',
        timeZone: 'Asia/Kolkata',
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
        sortOrder: 1,
      );
      final lblPersonal = await labelRepo.createLabel(
        userId: userId,
        name: 'Personal',
        colourKey: 'orange',
        sortOrder: 2,
      );

      final startsOn = addDays(seedToday, -14);
      // Midnight-crossing Sleep: 11 PM -> 7 AM (480m).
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

      // Repeating Deep Work Mon–Fri: 11 AM -> 2 PM (180m).
      final workSeries = await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Deep Work',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        startMinute: 660,
        durationMin: 180,
        rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
        startsOn: startsOn,
      );
      repeatingWorkSeriesId = workSeries.id;

      // Overlapping Flexible task during Deep Work: 12 PM -> 1 PM.
      await taskRepo.createTask(
        userId: userId,
        title: 'Quick Sync',
        labelId: lblPersonal.id,
        kind: TaskKind.flexible,
        date: seedToday,
        startMinute: 720,
        durationMin: 60,
      );

      // One-off Lunch: 2 PM -> 3 PM (60m).
      final lunch = await taskRepo.createTask(
        userId: userId,
        title: 'Team Lunch',
        labelId: lblPersonal.id,
        kind: TaskKind.flexible,
        date: seedToday,
        startMinute: 840,
        durationMin: 60,
      );
      oneOffLunchId = lunch.id;

      // Untimed ("Anytime") Flexible task: 45m.
      await taskRepo.createTask(
        userId: userId,
        title: 'Read 30 pages',
        labelId: lblPersonal.id,
        kind: TaskKind.flexible,
        date: seedToday,
        durationMin: 45,
      );
    });

    tearDown(() async {
      await db.close();
    });

    List<dynamic> buildOverrides() => [
      clockProvider.overrideWithValue(clock),
      idGeneratorProvider.overrideWithValue(ids),
      homeLiveTickerEnabledProvider.overrideWithValue(false),
      planBAnalyticsProvider.overrideWithValue(analytics),
      profileRepositoryProvider.overrideWithValue(profileRepo),
      labelRepositoryProvider.overrideWithValue(labelRepo),
      taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
      taskRepositoryProvider.overrideWithValue(taskRepo),
      dumpTaskRepositoryProvider.overrideWithValue(dumpRepo),
      authUserStreamProvider.overrideWith(
        (ref) => Stream<AuthUser?>.value(
          const AuthUser(
            id: userId,
            email: 'aarav@planb.app',
            displayName: 'Aarav',
          ),
        ),
      ),
    ];

    Future<GoRouter> pumpApp(
      WidgetTester tester, {
      String initialLocation = '/home',
      Size size = const Size(390, 850),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter(initialLocation: initialLocation);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: buildOverrides().cast(),
          child: PlanBApp(routerOverride: router),
        ),
      );
      await _pumpStreams(tester);
      return router;
    }

    testWidgets(
      'Calendar, Home and Task Detail always agree for the same day',
      (tester) async {
        final router = await pumpApp(tester);

        // 1) Verify Home displays all seed tasks for 2026-12-15.
        expect(find.text('Deep Work'), findsWidgets);
        expect(find.text('Team Lunch'), findsWidgets);
        expect(find.text('Quick Sync'), findsWidgets);
        expect(find.text('Read 30 pages'), findsWidgets);

        // 2) Switch to Calendar tab and confirm identical tasks + Anytime +
        //    red now line + faded counts-tomorrow block.
        await tester.tap(find.byTooltip('Calendar'));
        await _pumpStreams(tester);

        expect(router.routeInformationProvider.value.uri.path, '/calendar');
        expect(find.byKey(const Key('calendar_anytime_strip')), findsOneWidget);
        expect(find.text('Read 30 pages'), findsOneWidget);
        expect(find.byKey(const Key('calendar_now_line')), findsOneWidget);
        expect(find.text('12:34 PM'), findsOneWidget);
        expect(find.text('Deep Work'), findsOneWidget);
        expect(find.text('Quick Sync'), findsOneWidget);
        expect(find.text('Team Lunch'), findsOneWidget);

        // 3) Tap Deep Work block to open Task Detail and verify exact match
        //    with repeat summary + carousel + mini timeline.
        await tester.tap(find.text('Deep Work'));
        await _pumpStreams(tester);

        expect(find.byKey(const Key('task_detail_sheet')), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('task_detail_title'))).data,
          'Deep Work',
        );
        expect(find.text('3 hours'), findsOneWidget);
        expect(find.text('11 AM \u2013 2 PM'), findsOneWidget);
        expect(
          find.byKey(const Key('task_detail_repeat_chip')),
          findsOneWidget,
        );
        expect(find.text('Mon \u2013 Fri'), findsOneWidget);
        expect(
          find.byKey(const Key('task_detail_mini_timeline')),
          findsOneWidget,
        );

        // 4) Browser back (`router.pop()`) closes Task Detail back to Calendar.
        router.pop();
        await _pumpStreams(tester);
        expect(find.byKey(const Key('task_detail_sheet')), findsNothing);
        expect(find.byKey(const Key('calendar_hour_grid')), findsOneWidget);
      },
    );

    testWidgets(
      'tapping an empty hour opens Create Task with that date and time',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/$seedIso',
        );

        // Scroll slightly so 4 PM (hour 16) is clearly visible and empty.
        final hour16 = find.byKey(const Key('calendar_hour_slot_16'));
        await tester.ensureVisible(hour16);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(hour16);
        await _pumpStreams(tester);

        final uri = router.routeInformationProvider.value.uri;
        expect(uri.path, '/task/new');
        expect(uri.queryParameters['date'], seedIso);
        expect(uri.queryParameters['start'], '${16 * 60}');
        expect(find.text('4 PM'), findsWidgets);
      },
    );

    testWidgets(
      'route /calendar/:date switches dates and updates shareable URL',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/2026-12-16',
        );

        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2026-12-16',
        );
        expect(find.byKey(const Key('calendar_jump_today')), findsOneWidget);

        // Tap Today chip in month header to jump back to 2026-12-15.
        await tester.tap(find.byKey(const Key('calendar_jump_today')));
        await _pumpStreams(tester);
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/$seedIso',
        );

        // Tap next month arrow -> January, 2027.
        await tester.tap(find.byKey(const Key('calendar_next_month')));
        await _pumpStreams(tester);
        expect(find.text('January, 2027'), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2027-01-15',
        );
      },
    );

    testWidgets(
      'deleting a one-off task soft-deletes it and Undo restores it',
      (tester) async {
        await pumpApp(tester, initialLocation: '/calendar/$seedIso');

        // Open Team Lunch Task Detail.
        final lunchBlock = find.byKey(
          Key('calendar_task_block_$oneOffLunchId'),
        );
        await tester.ensureVisible(lunchBlock);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(lunchBlock);
        await _pumpStreams(tester);

        expect(find.byKey(const Key('task_detail_sheet')), findsOneWidget);
        expect(find.text('Team Lunch'), findsWidgets);

        // Tap trash icon -> soft deletes, closes sheet, shows Undo snackbar.
        await tester.tap(find.byKey(const Key('task_detail_delete_button')));
        await _pumpStreams(tester);

        expect(find.byKey(const Key('task_detail_sheet')), findsNothing);
        expect(find.text('Undo'), findsOneWidget);
        expect(
          find.byKey(Key('calendar_task_block_$oneOffLunchId')),
          findsNothing,
        );

        // Verify analytics recorded task_deleted WITHOUT title.
        final deletedEvent = analytics.events.lastWhere(
          (e) => e.event == 'task_deleted',
        );
        expect(deletedEvent.properties['is_repeating'], isFalse);
        expect(
          deletedEvent.properties.values.any(
            (v) => v.toString().contains('Team Lunch'),
          ),
          isFalse,
        );

        // Tap Undo -> restores Team Lunch in DB and Calendar UI.
        await tester.tap(find.text('Undo'));
        await _pumpStreams(tester);

        expect(
          find.byKey(Key('calendar_task_block_$oneOffLunchId')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'repeating task delete scope: This task cancels only that day',
      (tester) async {
        await pumpApp(tester, initialLocation: '/calendar/$seedIso');

        final occId = DayTask.virtualOccurrenceId(
          repeatingWorkSeriesId,
          seedToday,
        );
        final workBlock = find.byKey(Key('calendar_task_block_$occId'));
        await tester.ensureVisible(workBlock);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(workBlock);
        await _pumpStreams(tester);

        await tester.tap(find.byKey(const Key('task_detail_delete_button')));
        await _pumpStreams(tester);

        expect(
          find.byKey(const Key('task_delete_scope_sheet')),
          findsOneWidget,
        );
        expect(find.text('Delete repeating task'), findsOneWidget);
        expect(find.text('This task'), findsOneWidget);
        expect(find.text('This and following tasks'), findsOneWidget);
        expect(find.text('All tasks'), findsOneWidget);

        await tester.tap(find.byKey(const Key('delete_scope_confirm')));
        await _pumpStreams(tester);

        expect(find.byKey(const Key('task_detail_sheet')), findsNothing);
        expect(find.text('Deep Work'), findsNothing);

        final wedTasks = await tester.runAsync(
          () => taskRepo.getDay(DateTime.utc(2026, 12, 16)),
        );
        expect(
          wedTasks!.any((t) => t.seriesId == repeatingWorkSeriesId),
          isTrue,
        );
      },
    );

    testWidgets(
      'repeating task delete scope: This and following keeps earlier days',
      (tester) async {
        await pumpApp(tester, initialLocation: '/calendar/$seedIso');

        final occId = DayTask.virtualOccurrenceId(
          repeatingWorkSeriesId,
          seedToday,
        );
        final workBlock = find.byKey(Key('calendar_task_block_$occId'));
        await tester.ensureVisible(workBlock);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(workBlock);
        await _pumpStreams(tester);

        await tester.tap(find.byKey(const Key('task_detail_delete_button')));
        await _pumpStreams(tester);
        await tester.tap(
          find.byKey(const Key('delete_scope_this_and_following')),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const Key('delete_scope_confirm')));
        await _pumpStreams(tester);

        final wedTasks = await tester.runAsync(
          () => taskRepo.getDay(DateTime.utc(2026, 12, 16)),
        );
        final monTasks = await tester.runAsync(
          () => taskRepo.getDay(DateTime.utc(2026, 12, 14)),
        );
        expect(
          wedTasks!.any((t) => t.seriesId == repeatingWorkSeriesId),
          isFalse,
        );
        expect(
          monTasks!.any((t) => t.seriesId == repeatingWorkSeriesId),
          isTrue,
        );
      },
    );

    testWidgets(
      'repeating task delete scope: All tasks removes entire series',
      (tester) async {
        await pumpApp(tester, initialLocation: '/calendar/$seedIso');

        final occId = DayTask.virtualOccurrenceId(
          repeatingWorkSeriesId,
          seedToday,
        );
        final workBlock = find.byKey(Key('calendar_task_block_$occId'));
        await tester.ensureVisible(workBlock);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(workBlock);
        await _pumpStreams(tester);

        await tester.tap(find.byKey(const Key('task_detail_delete_button')));
        await _pumpStreams(tester);
        await tester.tap(find.byKey(const Key('delete_scope_all_tasks')));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byKey(const Key('delete_scope_confirm')));
        await _pumpStreams(tester);

        final monTasks = await tester.runAsync(
          () => taskRepo.getDay(DateTime.utc(2026, 12, 14)),
        );
        final wedTasks = await tester.runAsync(
          () => taskRepo.getDay(DateTime.utc(2026, 12, 16)),
        );
        expect(
          monTasks!.any((t) => t.seriesId == repeatingWorkSeriesId),
          isFalse,
        );
        expect(
          wedTasks!.any((t) => t.seriesId == repeatingWorkSeriesId),
          isFalse,
        );
      },
    );

    testWidgets('swiping Task Detail carousel switches the displayed task', (
      tester,
    ) async {
      await pumpApp(tester, initialLocation: '/calendar/$seedIso');

      final workBlock = find.byKey(
        Key(
          'calendar_task_block_'
          '${DayTask.virtualOccurrenceId(repeatingWorkSeriesId, seedToday)}',
        ),
      );
      await tester.ensureVisible(workBlock);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(workBlock);
      await _pumpStreams(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('task_detail_title'))).data,
        'Deep Work',
      );

      // Swipe carousel left to advance to the next task of the day.
      await tester.drag(
        find.byKey(const Key('task_detail_carousel')),
        const Offset(-300, 0),
      );
      await _pumpStreams(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('task_detail_title'))).data,
        'Quick Sync',
      );
    });

    testWidgets(
      'Task Detail never switches to another task when the opened one is gone',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/$seedIso',
        );
        unawaited(router.push('/task/$oneOffLunchId?date=$seedIso'));
        await _pumpStreams(tester);
        expect(_detailTitle(tester), 'Team Lunch');

        // Another device deletes the opened task while the sheet is showing.
        await _pumpUntilDone(tester, taskRepo.softDeleteTask(oneOffLunchId));
        await _pumpStreams(tester, ticks: 8);

        expect(find.byKey(const Key('task_detail_not_found')), findsOneWidget);
        expect(
          find.byKey(const Key('task_detail_delete_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('task_detail_edit_button')), findsNothing);

        // It comes back as itself if the task is restored (Undo / late sync).
        await _pumpUntilDone(tester, taskRepo.restoreTask(oneOffLunchId));
        await _pumpStreams(tester, ticks: 8);
        expect(_detailTitle(tester), 'Team Lunch');
      },
    );

    testWidgets(
      'Task Detail shows the opened task once it arrives after the sheet opens',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/$seedIso',
        );
        await _pumpUntilDone(tester, taskRepo.softDeleteTask(oneOffLunchId));
        await _pumpStreams(tester, ticks: 8);
        unawaited(router.push('/task/$oneOffLunchId?date=$seedIso'));
        await _pumpStreams(tester);
        expect(find.byKey(const Key('task_detail_title')), findsNothing);

        await _pumpUntilDone(tester, taskRepo.restoreTask(oneOffLunchId));
        await _pumpStreams(tester, ticks: 8);
        expect(_detailTitle(tester), 'Team Lunch');
      },
    );

    testWidgets(
      'Task Detail keeps the opened task when others around it change',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/$seedIso',
        );
        unawaited(router.push('/task/$oneOffLunchId?date=$seedIso'));
        await _pumpStreams(tester);

        final sync = (await _pumpUntilDone(
          tester,
          taskRepo.getDay(seedToday),
        )).firstWhere((t) => t.title == 'Quick Sync');
        await _pumpUntilDone(tester, taskRepo.softDeleteTask(sync.id));
        await _pumpStreams(tester, ticks: 8);
        expect(_detailTitle(tester), 'Team Lunch');
      },
    );

    testWidgets(
      'editing "This and following tasks" closes Task Detail and leaves other '
      'tasks alone',
      (tester) async {
        final router = await pumpApp(
          tester,
          initialLocation: '/calendar/$seedIso',
        );
        unawaited(
          router.push('/task/${repeatingWorkSeriesId}_$seedIso?date=$seedIso'),
        );
        await _pumpStreams(tester);
        expect(_detailTitle(tester), 'Deep Work');

        await tester.tap(find.byKey(const Key('task_detail_edit_button')));
        await _pumpStreams(tester, ticks: 8);
        await tester.enterText(find.byType(TextField).first, 'Focus Time');
        await tester.pump();
        await tester.tap(find.text('Save Changes'));
        await _pumpStreams(tester);
        await tester.tap(find.text('This and following tasks'));
        await tester.pump();
        await tester.tap(find.text('Continue'));
        // The split writes several rows; let it finish before querying, or the
        // query waits on a lock that only more pumps can release.
        final sheet = find.byKey(const Key('task_detail_title'));
        for (var i = 0; i < 40 && sheet.evaluate().isNotEmpty; i++) {
          await _pumpStreams(tester);
        }
        expect(sheet, findsNothing);

        final titles = (await _pumpUntilDone(
          tester,
          taskRepo.getDay(seedToday),
        )).map((t) => t.title).toList();
        expect(titles, contains('Focus Time'));
        expect(titles, contains('Sleep'));
        expect(titles, isNot(contains('Deep Work')));

        // The split gives the task a new id, so the sheet must not stay open
        // on some other task.
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('task_detail_title')), findsNothing);
        expect(find.byKey(const Key('task_detail_not_found')), findsNothing);
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/$seedIso',
        );
      },
    );

    testWidgets('Task Detail Edit button opens P05b form for that task', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        initialLocation: '/calendar/$seedIso',
      );

      final lunchBlock = find.byKey(Key('calendar_task_block_$oneOffLunchId'));
      await tester.ensureVisible(lunchBlock);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(lunchBlock);
      await _pumpStreams(tester);

      await tester.tap(find.byKey(const Key('task_detail_edit_button')));
      await _pumpStreams(tester);

      expect(
        router.routeInformationProvider.value.uri.path,
        '/task/$oneOffLunchId/edit',
      );
      expect(find.text('Edit Task'), findsOneWidget);
    });

    testWidgets(
      'Calendar empty, error, and 200% text-scale states render cleanly',
      (tester) async {
        // Error state via overridden calendarDayTasksProvider.
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final errorRouter = createAppRouter(
          initialLocation: '/calendar/$seedIso',
        );
        addTearDown(errorRouter.dispose);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              ...buildOverrides().cast(),
              calendarDayTasksProvider(seedIso).overrideWith(
                (ref) => Stream<List<DayTask>>.error(StateError('offline')),
              ),
            ],
            child: PlanBApp(routerOverride: errorRouter),
          ),
        );
        await _pumpStreams(tester);
        expect(find.byKey(const Key('calendar_error_state')), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        // Empty state + 200% text scale (zero overflow).
        final emptyRouter = createAppRouter(
          initialLocation: '/calendar/2026-12-20',
        );
        addTearDown(emptyRouter.dispose);
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              ...buildOverrides().cast(),
              calendarDayTasksProvider('2026-12-20').overrideWith(
                (ref) => Stream<List<DayTask>>.value(const <DayTask>[]),
              ),
            ],
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 850),
                textScaler: TextScaler.linear(2),
              ),
              child: PlanBApp(routerOverride: emptyRouter),
            ),
          ),
        );
        await _pumpStreams(tester);
        expect(find.byKey(const Key('calendar_empty_banner')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
