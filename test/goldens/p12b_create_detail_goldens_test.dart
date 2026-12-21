@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_detail_providers.dart';
import 'package:planb/features/tasks/presentation/task_detail_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

class _SeqIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12, 2);
  return LabelModel(
    id: id,
    userId: 'user-1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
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

void main() {
  final today = DateTime.utc(2026, 12, 9); // Wed, 9 Dec 2026
  const todayIso = '2026-12-09';
  final clock = FixedClock(DateTime.utc(2026, 12, 9, 12, 34));
  const userId = 'user-1';

  final labels = <LabelModel>[
    _label('l-health', 'Health', 'pink'),
    _label('l-chill', 'Chill', 'grey'),
    _label('l-essentials', 'Essentials', 'yellow'),
  ];
  final profile = ProfileModel(
    id: userId,
    userId: userId,
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: today,
    updatedAt: today,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> pumpCreate(
    WidgetTester tester, {
    required Brightness brightness,
    required TaskFormLaunchArgs args,
    required String labelId,
    bool seedHistory = false,
  }) async {
    tester.view.physicalSize = const Size(390, 1040);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ids = _SeqIds();
    final db = (await tester.runAsync(_openInMemoryDb))!;
    addTearDown(() => tester.runAsync(db.close));
    final taskRepo = TaskRepository(
      database: db,
      clock: clock,
      idGenerator: ids,
    );
    final checkinRepo = CheckinRepository(
      database: db,
      clock: clock,
      idGenerator: ids,
    );
    if (seedHistory) {
      await tester.runAsync(() async {
        for (var i = 1; i <= 6; i++) {
          final day = addDays(today, -i);
          final task = await taskRepo.createTask(
            userId: userId,
            title: 'Gym',
            kind: TaskKind.fixed,
            date: day,
            startMinute: 7 * 60,
            durationMin: 60,
          );
          final dayTasks = await taskRepo.getDay(day);
          await checkinRepo.recordCheckin(
            userId: userId,
            task: dayTasks.firstWhere((t) => t.id == task.id),
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 80,
          );
        }
      });
    }

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          clockProvider.overrideWithValue(clock),
          idGeneratorProvider.overrideWithValue(ids),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(profile),
          ),
          labelsStreamProvider.overrideWith(
            (ref) => Stream<List<LabelModel>>.value(labels),
          ),
          taskRepositoryProvider.overrideWithValue(taskRepo),
          checkinRepositoryProvider.overrideWithValue(checkinRepo),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(brightness),
          home: Scaffold(
            body: SafeArea(child: CreateEditTaskSheet(launchArgs: args)),
          ),
        ),
      ),
    );
    await settle(tester);
    ProviderScope.containerOf(tester.element(find.byType(CreateEditTaskSheet)))
        .read(taskFormControllerProvider(args).notifier)
        .setLabelId(labelId);
    await settle(tester);
  }

  final gettingReady = DayTask(
    id: 'getting-ready',
    title: 'Getting Ready',
    kind: TaskKind.flexible,
    date: today,
    startMinute: 8 * 60,
    durationMin: 150,
    label: labels[2],
  );
  final dayTasks = <DayTask>[
    DayTask(
      id: 'sleep',
      title: 'Sleep',
      kind: TaskKind.fixed,
      date: today,
      startMinute: -60,
      durationMin: 480,
      label: _label('l-sleep', 'Sleep', 'green'),
    ),
    gettingReady,
    DayTask(
      id: 'gym',
      title: 'Gym',
      kind: TaskKind.flexible,
      date: today,
      startMinute: 17 * 60,
      durationMin: 60,
      label: labels[0],
    ),
  ];
  final checkin = TaskCheckinModel(
    id: 'c1',
    userId: userId,
    outcome: CheckinOutcome.asPlanned,
    taskId: gettingReady.id,
    occurrenceDate: today,
    createdAt: today,
    updatedAt: today,
  );

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('create · Fixed time nudge + usually takes · $mode', (
      tester,
    ) async {
      await pumpCreate(
        tester,
        brightness: brightness,
        seedHistory: true,
        labelId: 'l-health',
        args: const TaskFormLaunchArgs.create(
          date: todayIso,
          title: 'Gym',
          durationMin: 60,
        ),
      );
      expect(find.text('Your Gym tasks usually run 1h 20m'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p12b/create_fixed_nudge_$mode.png'),
      );
    });

    testWidgets('create · Leisure = Anytime · $mode', (tester) async {
      await pumpCreate(
        tester,
        brightness: brightness,
        labelId: 'l-chill',
        args: const TaskFormLaunchArgs.create(
          date: todayIso,
          title: 'Watch a film',
          durationMin: 120,
          initialKind: TaskKind.flexible,
        ),
      );
      expect(find.text('Leisure = Anytime'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p12b/create_leisure_anytime_$mode.png'),
      );
    });

    testWidgets('task detail · How did it go · $mode', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            clockProvider.overrideWithValue(clock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(profile),
            ),
            calendarDayTasksProvider(todayIso)
                .overrideWith((ref) => Stream<List<DayTask>>.value(dayTasks)),
            taskDetailCheckinProvider(
              gettingReady,
            ).overrideWith((ref) => Stream<TaskCheckinModel?>.value(checkin)),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildPlanBThemeData(brightness),
            home: const Scaffold(
              body: TaskDetailSheet(
                taskId: 'getting-ready',
                occurrenceDate: todayIso,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('How did it go?'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p12b/task_detail_checkin_$mode.png'),
      );
    });
  }
}
