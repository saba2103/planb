import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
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

Future<void> _settle(WidgetTester tester, {int rounds = 5}) async {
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
  final tomorrow = addDays(today, 1);
  final clock = FixedClock(DateTime.utc(2026, 12, 15, 9));

  group('TaskEditPrefill query round-trip', () {
    test('writes and reads duration and date, never a title', () {
      final prefill = TaskEditPrefill(durationMin: 120, date: tomorrow);
      final query = prefill.toQueryParameters();
      expect(query, {'prefillDuration': '120', 'prefillDate': '2026-12-16'});
      expect(TaskEditPrefill.fromQueryParameters(query), prefill);
    });

    test('ignores missing or invalid values', () {
      expect(TaskEditPrefill.fromQueryParameters(const {}), isNull);
      expect(
        TaskEditPrefill.fromQueryParameters(const {
          'prefillDuration': '0',
          'prefillDate': 'nope',
        }),
        isNull,
      );
    });
  });

  group('Slack suggestions open Edit Task (Q30)', () {
    late PowerSyncDatabase db;
    late _SeqIds ids;
    late TaskRepository taskRepo;
    late TaskSeriesRepository seriesRepo;
    late ProfileModel profile;
    late StreamController<List<DayTask>> homeTasks;
    late List<DayTask> latest;
    late RecordingPlanBAnalytics analytics;
    late String chillId;
    late String gymSeriesId;

    setUp(() async {
      db = await _openInMemoryDb();
      ids = _SeqIds();
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      profile = await ProfileRepository(database: db, clock: clock)
          .upsertProfile(
            userId: userId,
            displayName: 'Saba',
            onboardingDone: true,
          );
      homeTasks = StreamController<List<DayTask>>.broadcast();
      analytics = RecordingPlanBAnalytics();

      // 23.5h planned → 30m of slack. Chill is shortened, Gym is moved.
      await taskRepo.createTask(
        userId: userId,
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: today,
        startMinute: 0,
        durationMin: 480,
      );
      await taskRepo.createTask(
        userId: userId,
        title: 'Work',
        kind: TaskKind.fixed,
        date: today,
        startMinute: 540,
        durationMin: 720,
      );
      chillId = (await taskRepo.createTask(
        userId: userId,
        title: 'Chill',
        kind: TaskKind.flexible,
        date: today,
        startMinute: 1290,
        durationMin: 150,
      )).id;
      gymSeriesId = (await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Gym',
        kind: TaskKind.flexible,
        startMinute: 1260,
        durationMin: 60,
        rrule: 'FREQ=DAILY',
        startsOn: addDays(today, -3),
      )).id;
      latest = await taskRepo.getRange(today, tomorrow);
    });

    tearDown(() async {
      await homeTasks.close();
      if (!db.closed) {
        await db.close().timeout(const Duration(seconds: 2), onTimeout: () {});
      }
    });

    Future<GoRouter> pumpHome(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 850);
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
            idGeneratorProvider.overrideWithValue(ids),
            activePowerSyncDatabaseProvider.overrideWithValue(db),
            taskRepositoryProvider.overrideWithValue(taskRepo),
            taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
            planBAnalyticsProvider.overrideWithValue(analytics),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            authUserStreamProvider.overrideWith(
              (ref) => Stream<AuthUser?>.value(
                const AuthUser(id: userId, email: 'saba@planb.app'),
              ),
            ),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(profile),
            ),
            labelsStreamProvider.overrideWith(
              (ref) => Stream<List<LabelModel>>.value(const []),
            ),
            homeDayTasksProvider.overrideWith((ref) async* {
              yield latest;
              yield* homeTasks.stream;
            }),
            homeWeekTasksProvider.overrideWith((ref) async* {
              yield latest;
              yield* homeTasks.stream;
            }),
            homeTodayCheckinsProvider.overrideWith(
              (ref) => Stream<List<TaskCheckinModel>>.value(const []),
            ),
            homeActiveDumpTasksProvider.overrideWith(
              (ref) => Stream<List<DumpTaskModel>>.value(const []),
            ),
            activeDumpTaskCountProvider.overrideWith(
              (ref) => Stream<int>.value(0),
            ),
            freshStartStoreProvider.overrideWithValue(
              InMemoryFreshStartStore(),
            ),
          ],
          child: PlanBApp(routerOverride: router),
        ),
      );
      await _settle(tester);
      return router;
    }

    Finder inSheet(String text) => find.descendant(
      of: find.byType(CreateEditTaskSheet),
      matching: find.text(text),
    );

    Future<void> tapChip(WidgetTester tester, String key) async {
      final chip = find.byKey(ValueKey<String>(key));
      await tester.ensureVisible(chip);
      await tester.pump();
      await tester.tap(chip);
      await _settle(tester);
    }

    Future<void> closeSheet(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('Close').first);
      await _settle(tester);
    }

    testWidgets('Shorten opens Edit Task with the shorter duration; '
        'cancel writes nothing, save writes it', (tester) async {
      await pumpHome(tester);
      final chipKey = 'home_slack_shorten_$chillId';
      expect(find.byKey(const Key('home_slack_note_card')), findsOneWidget);

      await tapChip(tester, chipKey);
      expect(find.text('Edit Task'), findsOneWidget);
      expect(inSheet('2h'), findsOneWidget); // 2h 30m → 2h
      expect(inSheet('Tue, 15 Dec 2026'), findsOneWidget);
      final uri = GoRouterState.of(
        tester.element(find.byType(CreateEditTaskSheet)),
      ).uri;
      expect(uri.queryParameters['prefillDuration'], '120');
      expect(uri.toString(), isNot(contains('Chill')));
      expect(find.byType(SnackBar), findsNothing);

      // Cancel → unchanged.
      await closeSheet(tester);
      expect(find.text('Edit Task'), findsNothing);
      final afterCancel = await tester.runAsync(
        () => taskRepo.getTask(chillId),
      );
      expect(afterCancel!.durationMin, 150);

      // Save → shortened, date unchanged.
      await tapChip(tester, chipKey);
      await tester.tap(find.text('Save Changes'));
      await _settle(tester);
      final afterSave = await tester.runAsync(() => taskRepo.getTask(chillId));
      expect(afterSave!.durationMin, 120);
      expect(afterSave.date, today);
      expect(afterSave.startMinute, 1290);
      expect(find.byType(SnackBar), findsNothing);

      final tapped = analytics.events.where(
        (e) => e.event == 'home_card_tapped',
      );
      expect(tapped.first.properties['action'], 'shorten_flexible');
      expect(tapped.toString(), isNot(contains('Chill')));
    });

    testWidgets('Move to tomorrow opens Edit Task with tomorrow; a repeating '
        'task asks This task / following / all, and only then saves', (
      tester,
    ) async {
      await pumpHome(tester);
      final occId = DayTask.virtualOccurrenceId(gymSeriesId, today);
      final chipKey = 'home_slack_moveToTomorrow_$occId';

      await tapChip(tester, chipKey);
      expect(find.text('Edit Task'), findsOneWidget);
      expect(inSheet('Wed, 16 Dec 2026'), findsOneWidget);
      expect(inSheet('1h'), findsOneWidget);

      // Cancel → today's Gym still there.
      await closeSheet(tester);
      var todayGyms = (await tester.runAsync(() => taskRepo.getDay(today)))!
          .where((t) => t.seriesId == gymSeriesId);
      expect(todayGyms, hasLength(1));

      // Save → scope choice first, nothing written yet.
      await tapChip(tester, chipKey);
      await tester.tap(find.text('Save Changes'));
      await _settle(tester);
      expect(find.text('Edit repeating task'), findsOneWidget);
      expect(find.text('This task'), findsOneWidget);
      expect(find.text('This and following tasks'), findsOneWidget);
      expect(find.text('All tasks'), findsOneWidget);
      todayGyms = (await tester.runAsync(() => taskRepo.getDay(today)))!
          .where((t) => t.seriesId == gymSeriesId);
      expect(todayGyms, hasLength(1));

      await tester.tap(find.text('Continue')); // "This task" is the default.
      await _settle(tester);
      todayGyms = (await tester.runAsync(() => taskRepo.getDay(today)))!
          .where((t) => t.seriesId == gymSeriesId);
      final tomorrowGyms = (await tester.runAsync(
        () => taskRepo.getDay(tomorrow),
      ))!.where((t) => t.seriesId == gymSeriesId);
      expect(todayGyms, isEmpty);
      expect(tomorrowGyms, hasLength(2));
    });

    testWidgets('a refreshed edit URL re-applies the prefill', (tester) async {
      final router = await pumpHome(tester);
      router.go('/task/$chillId/edit?date=2026-12-15&prefillDuration=90');
      await _settle(tester);
      expect(find.text('Edit Task'), findsOneWidget);
      expect(inSheet('1h 30m'), findsOneWidget);
    });
  });
}
