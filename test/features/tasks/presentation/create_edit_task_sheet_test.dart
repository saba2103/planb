import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-9000-${_counter.toString().padLeft(12, '0')}';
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

/// Pumps animations and multi-hop real async SQLite operations without hanging
/// on endless streams or timers.
Future<void> _settleAsync(WidgetTester tester, {int rounds = 5}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  final today = DateTime.utc(2026, 12, 15); // Tuesday
  final fixedClock = FixedClock(DateTime.utc(2026, 12, 15, 9));

  late PowerSyncDatabase db;
  late _SequentialIds ids;
  late TaskRepository taskRepo;
  late TaskSeriesRepository seriesRepo;
  late LabelRepository labelRepo;
  late DumpTaskRepository dumpRepo;
  late ProfileRepository profileRepo;
  late ProfileModel seedProfile;
  late RecordingPlanBAnalytics analytics;
  late StreamController<List<LabelModel>> labelsController;
  late StreamController<List<DayTask>> homeTasksController;
  late List<LabelModel> latestLabels;
  late List<DayTask> latestHomeTasks;

  Future<void> syncStreamsFromDb() async {
    final rows = await db.getAll(
      'SELECT * FROM labels WHERE deleted_at IS NULL '
      'ORDER BY sort_order ASC, lower(name) ASC',
    );
    latestLabels = rows
        .map((r) => LabelModel.fromJson(Map<String, Object?>.from(r)))
        .toList(growable: false);
    if (!labelsController.isClosed) {
      labelsController.add(latestLabels);
    }
    latestHomeTasks = await taskRepo.getRange(today, addDays(today, 1));
    if (!homeTasksController.isClosed) {
      homeTasksController.add(latestHomeTasks);
    }
  }

  setUp(() async {
    db = await _openInMemoryDb();
    ids = _SequentialIds();
    taskRepo = TaskRepository(
      database: db,
      clock: fixedClock,
      idGenerator: ids,
    );
    seriesRepo = TaskSeriesRepository(
      database: db,
      clock: fixedClock,
      idGenerator: ids,
    );
    labelRepo = LabelRepository(
      database: db,
      clock: fixedClock,
      idGenerator: ids,
    );
    dumpRepo = DumpTaskRepository(
      database: db,
      clock: fixedClock,
      idGenerator: ids,
    );
    profileRepo = ProfileRepository(database: db, clock: fixedClock);
    analytics = RecordingPlanBAnalytics();
    labelsController = StreamController<List<LabelModel>>.broadcast();
    homeTasksController = StreamController<List<DayTask>>.broadcast();
    latestLabels = const <LabelModel>[];
    latestHomeTasks = const <DayTask>[];

    seedProfile = await profileRepo.upsertProfile(
      userId: userId,
      displayName: 'Saba',
      onboardingDone: true,
    );
  });

  tearDown(() async {
    await labelsController.close();
    await homeTasksController.close();
    if (!db.closed) {
      await db.close().timeout(const Duration(seconds: 2), onTimeout: () {});
    }
  });

  List<dynamic> baseOverrides() => [
    clockProvider.overrideWithValue(fixedClock),
    idGeneratorProvider.overrideWithValue(ids),
    activePowerSyncDatabaseProvider.overrideWithValue(db),
    taskRepositoryProvider.overrideWithValue(taskRepo),
    taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
    labelRepositoryProvider.overrideWithValue(labelRepo),
    dumpTaskRepositoryProvider.overrideWithValue(dumpRepo),
    profileRepositoryProvider.overrideWithValue(profileRepo),
    planBAnalyticsProvider.overrideWithValue(analytics),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
    authUserStreamProvider.overrideWith(
      (ref) => Stream<AuthUser?>.value(
        const AuthUser(
          id: userId,
          email: 'saba@planb.app',
          displayName: 'Saba',
        ),
      ),
    ),
    currentProfileProvider.overrideWith(
      (ref) => Stream<ProfileModel?>.value(seedProfile),
    ),
    labelsStreamProvider.overrideWith((ref) async* {
      yield latestLabels;
      yield* labelsController.stream;
    }),
    homeDayTasksProvider.overrideWith((ref) async* {
      yield latestHomeTasks;
      yield* homeTasksController.stream;
    }),
    activeDumpTaskCountProvider.overrideWith((ref) => Stream<int>.value(0)),
  ];

  Future<void> pumpSheet(
    WidgetTester tester, {
    required TaskFormLaunchArgs args,
    Size size = const Size(390, 850),
    double textScale = 1,
    VoidCallback? onSaved,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: baseOverrides().cast(),
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: CreateEditTaskSheet(launchArgs: args, onSaved: onSaved),
          ),
        ),
      ),
    );
    await _settleAsync(tester);
  }

  group('CreateEditTaskSheet states, validation & rules', () {
    testWidgets(
      'default Fixed without time shows suggestion hint, validates empty name, '
      'and still allows saving without a time',
      (tester) async {
        var savedCalled = false;
        await pumpSheet(
          tester,
          args: const TaskFormLaunchArgs.create(),
          onSaved: () => savedCalled = true,
        );

        expect(find.text('Create a New Task'), findsOneWidget);
        expect(find.text('Fixed tasks work best with a time'), findsOneWidget);
        expect(find.text('Set a start time to add a reminder'), findsOneWidget);

        // Empty title -> calm validation error.
        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        expect(find.text('Give this task a name.'), findsOneWidget);
        expect(savedCalled, isFalse);

        // Enter title and save without setting a time -> allowed!
        await tester.enterText(find.byType(TextField), 'Call clinic');
        await tester.pump();
        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);

        expect(savedCalled, isTrue);
        final saved = await tester.runAsync(() => taskRepo.getDay(today));
        expect(saved, hasLength(1));
        expect(saved!.single.title, 'Call clinic');
        expect(saved.single.kind, TaskKind.fixed);
        expect(saved.single.startMinute, isNull);
        expect(saved.single.remindOffsetMin, isNull);

        expect(analytics.events, hasLength(1));
        expect(analytics.events.single.event, 'task_created');
        expect(analytics.events.single.properties['kind'], 'fixed');
        expect(analytics.events.single.properties['has_time'], isFalse);
        expect(
          analytics.events.single.properties.containsKey('title'),
          isFalse,
        );
      },
    );

    testWidgets(
      'Flexible untimed shows Anytime copy, disables reminder, and saves '
      'correctly',
      (tester) async {
        var saved = false;
        await pumpSheet(
          tester,
          args: const TaskFormLaunchArgs.create(),
          onSaved: () => saved = true,
        );

        await tester.enterText(find.byType(TextField), 'Read 30 pages');
        await tester.tap(find.text('Flexible'));
        await _settleAsync(tester);

        expect(find.text('Anytime'), findsOneWidget);
        expect(find.text('Fixed tasks work best with a time'), findsNothing);
        expect(find.textContaining('Anytime today'), findsOneWidget);

        // Pick 45m duration preset.
        await tester.tap(find.text('1h'));
        await _settleAsync(tester);
        await tester.tap(find.text('45m'));
        await tester.pump();
        await tester.tap(find.text('Set 45m'));
        await _settleAsync(tester);

        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);

        expect(saved, isTrue);
        final rows = await tester.runAsync(() => taskRepo.getDay(today));
        expect(rows!.single.kind, TaskKind.flexible);
        expect(rows.single.durationMin, 45);
        expect(rows.single.startMinute, isNull);
        expect(rows.single.remindOffsetMin, isNull);
      },
    );

    testWidgets(
      'Fixed conflict names clashing task, blocks save, and quick-fix chips '
      'resolve it',
      (tester) async {
        await tester.runAsync(
          () => taskRepo.createTask(
            userId: userId,
            title: 'Travel',
            kind: TaskKind.fixed,
            date: today,
            startMinute: 630, // 10:30 AM - 11:00 AM
            durationMin: 30,
          ),
        );

        var saved = false;
        await pumpSheet(
          tester,
          args: const TaskFormLaunchArgs.create(
            date: '2026-12-15',
            startMinute: 630,
            durationMin: 60,
            title: 'Team call',
          ),
          onSaved: () => saved = true,
        );

        expect(find.text('Overlaps a Fixed task'), findsOneWidget);
        expect(find.textContaining('Travel'), findsOneWidget);
        expect(find.text('Clashes'), findsOneWidget);
        expect(find.text('Start at 11 AM'), findsOneWidget);
        expect(find.text('Make it Flexible'), findsOneWidget);

        // Tapping disabled Add Task does not save while conflicted.
        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        expect(saved, isFalse);

        // Tap "Start at 11 AM" quick-fix -> resolves conflict!
        await tester.tap(find.text('Start at 11 AM'));
        await _settleAsync(tester);

        expect(find.text('Overlaps a Fixed task'), findsNothing);
        expect(find.text('11 AM'), findsOneWidget);

        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        expect(saved, isTrue);

        final dayTasks = await tester.runAsync(() => taskRepo.getDay(today));
        expect(dayTasks, hasLength(2));
        final teamCall = dayTasks!.firstWhere((t) => t.title == 'Team call');
        expect(teamCall.startMinute, 660);
        expect(teamCall.remindOffsetMin, 10); // Default Fixed timed reminder!
      },
    );

    testWidgets(
      'midnight-crossing task shows Counts toward next day and stores '
      'negative startMinute on end day',
      (tester) async {
        var saved = false;
        await pumpSheet(
          tester,
          args: const TaskFormLaunchArgs.create(
            date: '2026-12-15',
            startMinute: 23 * 60,
            durationMin: 8 * 60,
            title: 'Sleep',
          ),
          onSaved: () => saved = true,
        );

        expect(find.text('Counts toward Wed, 16 Dec'), findsOneWidget);
        expect(
          find.textContaining('11 PM \u2013 7 AM crosses midnight'),
          findsOneWidget,
        );

        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        expect(saved, isTrue);

        final wedTasks = await tester.runAsync(
          () => taskRepo.getDay(addDays(today, 1)),
        );
        expect(wedTasks, hasLength(1));
        expect(wedTasks!.single.startMinute, -60);
        expect(wedTasks.single.durationMin, 480);
      },
    );

    testWidgets(
      'label picker creates a new label inline and repeat/custom repeat '
      'and reminder pickers persist accurately',
      (tester) async {
        var saved = false;
        await pumpSheet(
          tester,
          args: const TaskFormLaunchArgs.create(
            date: '2026-12-15',
            startMinute: 18 * 60,
            durationMin: 60,
            title: 'Gym',
          ),
          onSaved: () => saved = true,
        );

        final formScroll = find
            .descendant(
              of: find.byKey(const Key('create_task_form_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        // Open Label picker and create a new label inline.
        await tester.scrollUntilVisible(
          find.text('No label'),
          150,
          scrollable: formScroll,
        );
        await tester.tap(find.text('No label'));
        await _settleAsync(tester);
        expect(
          find.text('One label per task. The label sets the colour.'),
          findsOneWidget,
        );
        await tester.tap(find.text('New label'));
        await _settleAsync(tester);
        await tester.enterText(
          find.widgetWithText(TextField, 'Label name'),
          'Health',
        );
        await tester.tap(find.bySemanticsLabel('Pink colour'));
        await tester.tap(find.text('Create label'));
        await _settleAsync(tester);
        await tester.runAsync(syncStreamsFromDb);
        await tester.pump();
        expect(find.text('Health'), findsOneWidget);

        // Open Repeat picker and pick Chosen weekdays (Mon, Wed, Fri).
        await tester.scrollUntilVisible(
          find.text('Does not repeat'),
          150,
          scrollable: formScroll,
        );
        await tester.tap(find.text('Does not repeat'));
        await _settleAsync(tester);
        await tester.tap(find.text('Chosen weekdays'));
        await _settleAsync(tester);
        await tester.tap(find.bySemanticsLabel('Monday'));
        await tester.tap(find.bySemanticsLabel('Wednesday'));
        await tester.tap(find.bySemanticsLabel('Friday'));
        await tester.tap(find.bySemanticsLabel('Tuesday')); // deselect default
        await tester.tap(find.text('Done'));
        await _settleAsync(tester);
        expect(find.text('Mon, Wed, Fri'), findsOneWidget);

        // Open Remind me picker and select 30 min before.
        await tester.scrollUntilVisible(
          find.text('10 min before'),
          150,
          scrollable: formScroll,
        );
        await tester.tap(find.text('10 min before'));
        await _settleAsync(tester);
        await tester.tap(find.text('30 min before'));
        await _settleAsync(tester);
        expect(find.text('30 min before'), findsOneWidget);

        // Save -> persists task_series with label and 30 min reminder.
        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        expect(saved, isTrue);

        final seriesRows = await tester.runAsync(
          () => db.getAll('SELECT * FROM task_series WHERE deleted_at IS NULL'),
        );
        expect(seriesRows, hasLength(1));
        expect(seriesRows!.single['title'], 'Gym');
        expect(seriesRows.single['remind_offset_min'], 30);
        expect(seriesRows.single['rrule'], contains('MO,WE,FR'));
        expect(seriesRows.single['label_id'], isNotNull);
      },
    );

    testWidgets(
      'Enter key submits form and converting dump task clears & links it',
      (tester) async {
        final dump = await tester.runAsync(
          () =>
              dumpRepo.createDumpTask(userId: userId, title: 'Renew passport'),
        );

        var saved = false;
        await pumpSheet(
          tester,
          args: TaskFormLaunchArgs.create(
            date: '2026-12-15',
            fromDumpId: dump!.id,
          ),
          onSaved: () => saved = true,
        );

        expect(find.text('Renew passport'), findsOneWidget);

        // Press Enter on keyboard to submit.
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await _settleAsync(tester);
        expect(saved, isTrue);

        final updatedDump = await tester.runAsync(
          () => dumpRepo.getDumpTask(dump.id),
        );
        expect(updatedDump!.isCleared, isTrue);
        expect(updatedDump.clearedTaskId, isNotNull);
        expect(analytics.events.map((e) => e.event).toList(), [
          'task_created',
          'dump_converted',
        ]);
        expect(analytics.events.first.properties['from_dump'], isTrue);
      },
    );

    testWidgets('scales cleanly to 200% text size without overflow', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        args: const TaskFormLaunchArgs.create(
          date: '2026-12-15',
          startMinute: 23 * 60,
          durationMin: 480,
          title: 'Sleep',
        ),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Home integration: free-slot prefill & repeating edit scopes', () {
    testWidgets(
      'tapping Add New Task free slot on Home pre-fills date, start, and '
      'duration and saving updates Home instantly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.runAsync(() async {
          await taskRepo.createTask(
            userId: userId,
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: today,
            startMinute: 0,
            durationMin: 480, // 12 AM - 8 AM
          );
          await syncStreamsFromDb();
        });

        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides().cast(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await _settleAsync(tester);

        // Scroll to the "Add New Task" free slot (8 AM - 12 AM, 16H) and tap!
        final homeScroll = find.descendant(
          of: find.byKey(const PageStorageKey<String>('home_tab_scroll')),
          matching: find.byType(Scrollable),
        );
        await tester.dragUntilVisible(
          find.text('Add New Task'),
          homeScroll,
          const Offset(0, -160),
        );
        await _settleAsync(tester);
        await tester.tap(find.text('Add New Task'));
        await _settleAsync(tester);

        // Pre-filled date (Tue, 15 Dec 2026), start (8 AM), duration (16h).
        expect(find.text('Create a New Task'), findsOneWidget);
        expect(find.text('Tue, 15 Dec 2026'), findsOneWidget);
        expect(find.text('8 AM'), findsOneWidget);
        expect(find.text('16h'), findsOneWidget);

        // Change duration to 2h, enter name, save -> Home updates live!
        await tester.tap(find.text('16h'));
        await _settleAsync(tester);
        await tester.tap(find.text('2h'));
        await tester.pump();
        await tester.tap(find.text('Set 2h'));
        await _settleAsync(tester);

        await tester.enterText(find.byType(TextField), 'Deep Work');
        await tester.tap(find.text('Add Task'));
        await _settleAsync(tester);
        await tester.runAsync(syncStreamsFromDb);
        await _settleAsync(tester);

        // Back on Home and Deep Work is visible immediately!
        expect(find.text('Create a New Task'), findsNothing);
        expect(find.text('Deep Work'), findsOneWidget);
      },
    );

    testWidgets(
      'editing a repeating task opens Edit Scope Sheet and updates Home '
      'instantly for This task, This and following, and All tasks',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final series = await tester.runAsync(() async {
          final s = await seriesRepo.createTaskSeries(
            userId: userId,
            title: 'Standup',
            kind: TaskKind.fixed,
            startMinute: 540,
            durationMin: 30,
            rrule: 'FREQ=DAILY',
            startsOn: addDays(today, -2),
          );
          await syncStreamsFromDb();
          return s;
        });

        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides().cast(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await _settleAsync(tester);

        final occId = DayTask.virtualOccurrenceId(series!.id, today);

        // 1. Edit "This task" -> Home shows "Today Standup", tomorrow stays
        // "Standup".
        unawaited(router.push('/task/$occId/edit?date=2026-12-15'));
        await _settleAsync(tester);

        expect(find.text('Edit Task'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Today Standup');
        await tester.tap(find.text('Save Changes'));
        await _settleAsync(tester);

        expect(find.text('Edit repeating task'), findsOneWidget);
        expect(find.text('This task'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await _settleAsync(tester);
        await tester.runAsync(syncStreamsFromDb);
        await _settleAsync(tester);

        expect(find.text('Today Standup'), findsOneWidget);
        final tomorrowAfterThis = await tester.runAsync(
          () => taskRepo.getDay(addDays(today, 1)),
        );
        expect(tomorrowAfterThis!.single.title, 'Standup');

        // 2. Edit "This and following tasks" -> splits series from today
        // onwards.
        final todayTask = (await tester.runAsync(() => taskRepo.getDay(today)))!
            .single;
        unawaited(router.push('/task/${todayTask.id}/edit?date=2026-12-15'));
        await _settleAsync(tester);

        await tester.enterText(find.byType(TextField), 'Team Sync');
        await tester.tap(find.text('Save Changes'));
        await _settleAsync(tester);
        await tester.tap(find.text('This and following tasks'));
        await tester.pump();
        await tester.tap(find.text('Continue'));
        await _settleAsync(tester);
        await tester.runAsync(syncStreamsFromDb);
        await _settleAsync(tester);

        expect(find.text('Team Sync'), findsOneWidget);
        final yesterdayTasks = await tester.runAsync(
          () => taskRepo.getDay(addDays(today, -1)),
        );
        final tomorrowTasks = await tester.runAsync(
          () => taskRepo.getDay(addDays(today, 1)),
        );
        expect(yesterdayTasks!.single.title, 'Standup');
        expect(tomorrowTasks!.single.title, 'Team Sync');

        // 3. Edit "All tasks" on the new series -> updates today & tomorrow.
        final newTodayTask = (await tester.runAsync(
          () => taskRepo.getDay(today),
        ))!.single;
        unawaited(router.push('/task/${newTodayTask.id}/edit?date=2026-12-15'));
        await _settleAsync(tester);

        await tester.enterText(find.byType(TextField), 'Daily Sync');
        await tester.tap(find.text('Save Changes'));
        await _settleAsync(tester);
        await tester.tap(find.text('All tasks'));
        await tester.pump();
        await tester.tap(find.text('Continue'));
        await _settleAsync(tester);
        await tester.runAsync(syncStreamsFromDb);
        await _settleAsync(tester);

        expect(find.text('Daily Sync'), findsOneWidget);
        final tomorrowFinal = await tester.runAsync(
          () => taskRepo.getDay(addDays(today, 1)),
        );
        expect(tomorrowFinal!.single.title, 'Daily Sync');
      },
    );
  });
}
