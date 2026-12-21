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
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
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
  final today = DateTime.utc(2026, 12, 15);
  final clock = FixedClock(DateTime.utc(2026, 12, 15, 9));
  const userId = 'user-1';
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

  Future<void> pumpEdit(
    WidgetTester tester, {
    required Brightness brightness,
    required TaskEditPrefill prefill,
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
    final chill = (await tester.runAsync(
      () => taskRepo.createTask(
        userId: userId,
        title: 'Chill',
        kind: TaskKind.flexible,
        date: today,
        startMinute: 1290,
        durationMin: 150,
      ),
    ))!;
    final args = TaskFormLaunchArgs.edit(
      editId: chill.id,
      date: '2026-12-15',
      prefill: prefill,
    );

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
            (ref) => Stream<List<LabelModel>>.value(const []),
          ),
          taskRepositoryProvider.overrideWithValue(taskRepo),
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
  }

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('edit from slack · shorten · $mode', (tester) async {
      await pumpEdit(
        tester,
        brightness: brightness,
        prefill: const TaskEditPrefill(durationMin: 120),
      );
      expect(find.text('Edit Task'), findsOneWidget);
      expect(find.text('2h'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p12a_fix/edit_from_slack_shorten_$mode.png'),
      );
    });

    testWidgets('edit from slack · move to tomorrow · $mode', (tester) async {
      await pumpEdit(
        tester,
        brightness: brightness,
        prefill: TaskEditPrefill(date: addDays(today, 1)),
      );
      expect(find.text('Wed, 16 Dec 2026'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p12a_fix/edit_from_slack_move_$mode.png'),
      );
    });
  }
}
