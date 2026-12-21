import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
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
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/leisure_labels.dart';
import 'package:planb/features/tasks/domain/task_detail_checkin.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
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

Future<T> _pumpUntilDone<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  unawaited(future.whenComplete(() => done = true));
  for (var i = 0; i < 100 && !done; i++) {
    await _pumpStreams(tester, ticks: 1);
  }
  expect(done, isTrue, reason: 'Database call did not finish');
  return await future;
}

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12, 2);
  return LabelModel(
    id: id,
    userId: 'u',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  // Tuesday 2026-12-15 12:34 IST (07:04 UTC).
  final initialUtc = DateTime.utc(2026, 12, 15, 7, 4);
  final today = DateTime.utc(2026, 12, 15);
  const todayIso = '2026-12-15';

  late PowerSyncDatabase db;
  late FixedClock clock;
  late _SeqIds ids;
  late ProfileRepository profileRepo;
  late LabelRepository labelRepo;
  late TaskSeriesRepository seriesRepo;
  late TaskRepository taskRepo;
  late CheckinRepository checkinRepo;
  late DumpTaskRepository dumpRepo;

  setUp(() async {
    db = await _openInMemoryDb();
    clock = FixedClock(initialUtc);
    ids = _SeqIds();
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
    dumpRepo = DumpTaskRepository(database: db, clock: clock, idGenerator: ids);
    await profileRepo.upsertProfile(
      userId: userId,
      displayName: 'Aarav',
      timeZone: 'Asia/Kolkata',
      onboardingDone: true,
    );
  });

  tearDown(() async {
    await db.close();
  });

  List<dynamic> baseOverrides() => [
    clockProvider.overrideWithValue(clock),
    idGeneratorProvider.overrideWithValue(ids),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
    planBAnalyticsProvider.overrideWithValue(RecordingPlanBAnalytics()),
    profileRepositoryProvider.overrideWithValue(profileRepo),
    labelRepositoryProvider.overrideWithValue(labelRepo),
    taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
    taskRepositoryProvider.overrideWithValue(taskRepo),
    checkinRepositoryProvider.overrideWithValue(checkinRepo),
    dumpTaskRepositoryProvider.overrideWithValue(dumpRepo),
    authUserStreamProvider.overrideWith(
      (ref) => Stream<AuthUser?>.value(
        const AuthUser(id: userId, email: 'a@planb.app', displayName: 'Aarav'),
      ),
    ),
  ];

  Future<void> seedGym(int count) async {
    for (var i = 1; i <= count; i++) {
      final task = await taskRepo.createTask(
        userId: userId,
        title: 'Gym',
        kind: TaskKind.flexible,
        date: addDays(today, -i),
        startMinute: 7 * 60,
        durationMin: 60,
      );
      final dayTasks = await taskRepo.getDay(addDays(today, -i));
      await checkinRepo.recordCheckin(
        userId: userId,
        task: dayTasks.firstWhere((t) => t.id == task.id),
        outcome: CheckinOutcome.ranOver,
        actualDurationMin: 80,
      );
    }
  }

  /// Seeds [count] past one-off "Gym" tasks (1h planned) with "ran over"
  /// check-ins of 80 minutes.
  Future<void> seedGymHistory(WidgetTester tester, int count) async {
    await tester.runAsync(() => seedGym(count));
  }

  group('domain', () {
    test('leisure labels are Chill and Hobbies only', () {
      expect(isLeisureLabel(_label('a', 'Chill', 'blue')), isTrue);
      expect(isLeisureLabel(_label('b', ' hobbies ', 'blue')), isTrue);
      expect(isLeisureLabel(_label('c', 'Work', 'blue')), isFalse);
      expect(isLeisureLabel(null), isFalse);
    });

    test('check-in shows only for past Flexible tasks when enabled', () {
      DayTask task(TaskKind kind, int start) => DayTask(
        id: 't',
        title: 'T',
        kind: kind,
        date: today,
        startMinute: start,
        durationMin: 60,
      );
      final now = DateTime.utc(2026, 12, 15, 12, 34);
      expect(
        showTaskDetailCheckin(
          task: task(TaskKind.flexible, 480),
          now: now,
          checkinEnabled: true,
        ),
        isTrue,
      );
      expect(
        showTaskDetailCheckin(
          task: task(TaskKind.fixed, 480),
          now: now,
          checkinEnabled: true,
        ),
        isFalse,
      );
      expect(
        showTaskDetailCheckin(
          task: task(TaskKind.flexible, 18 * 60),
          now: now,
          checkinEnabled: true,
        ),
        isFalse,
      );
      expect(
        showTaskDetailCheckin(
          task: task(TaskKind.flexible, 480),
          now: now,
          checkinEnabled: false,
        ),
        isFalse,
      );
    });
  });

  group('Create Task revamp', () {
    final labels = <LabelModel>[
      _label('l-chill', 'Chill', 'grey'),
      _label('l-work', 'Work', 'blue'),
    ];

    Future<ProviderContainer> pumpSheet(
      WidgetTester tester,
      TaskFormLaunchArgs args,
    ) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            ...baseOverrides().cast(),
            labelsStreamProvider.overrideWith(
              (ref) => Stream<List<LabelModel>>.value(labels),
            ),
          ],
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: Scaffold(body: CreateEditTaskSheet(launchArgs: args)),
          ),
        ),
      );
      await _pumpStreams(tester);
      return ProviderScope.containerOf(
        tester.element(find.byType(CreateEditTaskSheet)),
      );
    }

    testWidgets('Fixed without time shows nudge, remind helper and fit line', (
      tester,
    ) async {
      await pumpSheet(
        tester,
        const TaskFormLaunchArgs.create(date: todayIso, title: 'Call'),
      );
      expect(find.text('Boosts follow-through'), findsOneWidget);
      expect(
        find.text('Default for timed Fixed tasks. Change it per task.'),
        findsOneWidget,
      );
      expect(find.textContaining('Fits your day'), findsOneWidget);
      // Optional: saving without a time is still allowed.
      expect(find.text('Add Task'), findsOneWidget);
    });

    testWidgets('usually-takes hint appears with enough data and applies', (
      tester,
    ) async {
      await seedGymHistory(tester, 4);
      await pumpSheet(tester, const TaskFormLaunchArgs.create(date: todayIso));

      await tester.enterText(find.byType(TextField).first, 'Gym');
      // Debounced: nothing yet right after typing.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('create_task_duration_hint')), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      await _pumpStreams(tester, ticks: 1);

      expect(find.text('Your Gym tasks usually run 1h 20m'), findsOneWidget);
      expect(
        find.text(
          'Based on your last 4 · from “ran over” '
          'check-ins',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('create_task_duration_hint_use')));
      await _pumpStreams(tester, ticks: 1);
      expect(find.text('1h 20m'), findsOneWidget);
      expect(find.byKey(const Key('create_task_duration_hint')), findsNothing);
    });

    testWidgets('no hint with fewer than 3 check-ins', (tester) async {
      await seedGymHistory(tester, 2);
      await pumpSheet(tester, const TaskFormLaunchArgs.create(date: todayIso));
      await tester.enterText(find.byType(TextField).first, 'Gym');
      await tester.pump(const Duration(milliseconds: 500));
      await _pumpStreams(tester, ticks: 1);
      expect(find.byKey(const Key('create_task_duration_hint')), findsNothing);
    });

    testWidgets('leisure Flexible defaults to Anytime; user can add a time', (
      tester,
    ) async {
      const args = TaskFormLaunchArgs.create(
        date: todayIso,
        title: 'Watch a film',
        startMinute: 20 * 60,
        durationMin: 120,
        initialKind: TaskKind.flexible,
      );
      final container = await pumpSheet(tester, args);
      final controller = container.read(
        taskFormControllerProvider(args).notifier,
      );
      expect(find.text('8 PM'), findsOneWidget);

      controller.setLabelId('l-chill');
      await _pumpStreams(tester, ticks: 1);
      expect(find.text('Anytime'), findsOneWidget);
      expect(find.text('Leisure = Anytime'), findsOneWidget);
      expect(
        find.text('Free time doesn’t need a timestamp. You can still add one.'),
        findsOneWidget,
      );
      expect(find.text('Off by default for Flexible tasks.'), findsOneWidget);

      // The user can still pick a time, and it sticks.
      controller
        ..setStartMinute(21 * 60)
        ..setLabelId('l-chill');
      await _pumpStreams(tester, ticks: 1);
      expect(find.text('9 PM'), findsOneWidget);
      expect(find.text('Leisure = Anytime'), findsNothing);
    });

    testWidgets('non-leisure label keeps the pre-filled time', (tester) async {
      const args = TaskFormLaunchArgs.create(
        date: todayIso,
        title: 'Deep work',
        startMinute: 20 * 60,
        initialKind: TaskKind.flexible,
      );
      final container = await pumpSheet(tester, args);
      container
          .read(taskFormControllerProvider(args).notifier)
          .setLabelId('l-work');
      await _pumpStreams(tester, ticks: 1);
      expect(find.text('8 PM'), findsOneWidget);
      expect(find.text('Leisure = Anytime'), findsNothing);
    });
  });

  group('Task Detail check-in', () {
    Future<void> pumpDetail(WidgetTester tester, String location) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = createAppRouter(initialLocation: location);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: baseOverrides().cast(),
          child: PlanBApp(routerOverride: router),
        ),
      );
      await _pumpStreams(tester);
    }

    Future<List<TaskCheckinModel>> activeCheckins(WidgetTester tester) =>
        _pumpUntilDone(tester, checkinRepo.getAllActiveCheckins());

    late String yogaId;
    late String stretchId;
    late String standupId;
    late String walkId;
    late String gymSeriesId;

    setUp(() async {
      Future<String> create(String title, TaskKind kind, int start) async =>
          (await taskRepo.createTask(
            userId: userId,
            title: title,
            kind: kind,
            date: today,
            startMinute: start,
            durationMin: 30,
          )).id;
      yogaId = await create('Yoga', TaskKind.flexible, 8 * 60);
      stretchId = await create('Stretch', TaskKind.flexible, 10 * 60);
      standupId = await create('Standup', TaskKind.fixed, 9 * 60);
      walkId = await create('Walk', TaskKind.flexible, 18 * 60);
      gymSeriesId = (await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Gym',
        kind: TaskKind.flexible,
        startMinute: 7 * 60,
        durationMin: 60,
        rrule: 'FREQ=DAILY',
        startsOn: addDays(today, -7),
      )).id;
      final dayTasks = await taskRepo.getDay(today);
      await checkinRepo.recordCheckin(
        userId: userId,
        task: dayTasks.firstWhere((t) => t.id == stretchId),
        outcome: CheckinOutcome.ranOver,
        actualDurationMin: 80,
      );
    });

    testWidgets('past Flexible task: record, change and clear a check-in', (
      tester,
    ) async {
      Future<TaskCheckinModel?> yogaCheckin() async {
        final rows = await activeCheckins(tester);
        return rows.where((c) => c.taskId == yogaId).firstOrNull;
      }

      await pumpDetail(tester, '/task/$yogaId?date=$todayIso');
      expect(
        find.byKey(const Key('task_detail_checkin_block')),
        findsOneWidget,
      );
      expect(find.text('How did it go?'), findsOneWidget);
      expect(find.byKey(const Key('task_detail_checkin_clear')), findsNothing);

      await tester.tap(find.byKey(const Key('task_detail_checkin_as_planned')));
      await _pumpStreams(tester);
      expect((await yogaCheckin())?.outcome, CheckinOutcome.asPlanned);
      await _pumpStreams(tester);
      expect(
        find.byKey(const Key('task_detail_checkin_clear')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('task_detail_checkin_skipped')));
      await _pumpStreams(tester);
      expect((await yogaCheckin())?.outcome, CheckinOutcome.skipped);

      await _pumpStreams(tester);
      await tester.tap(find.byKey(const Key('task_detail_checkin_clear')));
      await _pumpStreams(tester);
      expect(await yogaCheckin(), isNull);
      await _pumpStreams(tester);
      expect(find.byKey(const Key('task_detail_checkin_clear')), findsNothing);
    });

    testWidgets('shows the current ran-over answer', (tester) async {
      await pumpDetail(tester, '/task/$stretchId?date=$todayIso');
      expect(find.text('Ran over \u00b7 1h 20m'), findsOneWidget);
    });

    testWidgets('hidden for Fixed and future tasks', (tester) async {
      await pumpDetail(tester, '/task/$standupId?date=$todayIso');
      expect(find.byKey(const Key('task_detail_checkin_block')), findsNothing);

      await pumpDetail(tester, '/task/$walkId?date=$todayIso');
      expect(find.byKey(const Key('task_detail_checkin_block')), findsNothing);
    });

    testWidgets('hidden when check-ins are off', (tester) async {
      await pumpDetail(tester, '/task/$yogaId?date=$todayIso');
      expect(
        find.byKey(const Key('task_detail_checkin_block')),
        findsOneWidget,
      );
      await _pumpUntilDone(
        tester,
        profileRepo.updateCheckinEnabled(userId: userId, enabled: false),
      );
      await _pumpStreams(tester);
      expect(find.byKey(const Key('task_detail_checkin_block')), findsNothing);
    });

    testWidgets('series occurrence check-in never edits the series', (
      tester,
    ) async {
      final series = (await _pumpUntilDone(
        tester,
        seriesRepo.getTaskSeries(gymSeriesId),
      ))!;
      final occurrenceId = DayTask.virtualOccurrenceId(series.id, today);
      await pumpDetail(tester, '/task/$occurrenceId?date=$todayIso');
      expect(
        find.byKey(const Key('task_detail_checkin_block')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('task_detail_checkin_as_planned')));
      await _pumpStreams(tester);
      final rows = (await activeCheckins(tester))
          .where((c) => c.seriesId != null)
          .toList();
      expect(rows.single.seriesId, series.id);
      expect(rows.single.taskId, isNull);
      expect(rows.single.occurrenceDate, today);

      final after = await _pumpUntilDone(
        tester,
        seriesRepo.getTaskSeries(series.id),
      );
      expect(after, series);
      final exceptions = await _pumpUntilDone(
        tester,
        taskRepo.getExceptionsForSeries(series.id),
      );
      expect(exceptions, isEmpty);
    });
  });
}
