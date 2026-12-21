@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_custom_repeat_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_edit_scope_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_label_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_repeat_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12, 9);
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
  final anchorDate = DateTime.utc(2026, 12, 8); // Tue, 8 Dec 2026
  final goldenClock = FixedClock(DateTime.utc(2026, 12, 8, 8, 15));
  const userId = 'user-1';

  final sampleLabels = <LabelModel>[
    _label('l-work', 'Work', 'blue'),
    _label('l-health', 'Health', 'pink'),
    _label('l-essentials', 'Essentials', 'yellow'),
    _label('l-meals', 'Meals', 'orange'),
    _label('l-travel', 'Travel', 'red'),
    _label('l-sleep', 'Sleep', 'green'),
  ];

  final sampleProfile = ProfileModel(
    id: userId,
    userId: userId,
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: anchorDate,
    updatedAt: anchorDate,
  );

  Future<void> pumpGolden(
    WidgetTester tester, {
    required Brightness brightness,
    required Widget child,
    TaskRepository? taskRepoOverride,
    Size size = const Size(390, 850),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          clockProvider.overrideWithValue(goldenClock),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(sampleProfile),
          ),
          labelsStreamProvider.overrideWith(
            (ref) => Stream<List<LabelModel>>.value(sampleLabels),
          ),
          if (taskRepoOverride != null)
            taskRepositoryProvider.overrideWithValue(taskRepoOverride),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(brightness),
          home: Scaffold(body: SafeArea(child: child)),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('create task default (Fixed without time) · $mode', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        child: const CreateEditTaskSheet(
          launchArgs: TaskFormLaunchArgs.create(
            date: '2026-12-08',
            title: "Doctor's appointment",
            durationMin: 60,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/create_default_$mode.png'),
      );
    });

    testWidgets('create task Flexible untimed · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        child: const CreateEditTaskSheet(
          launchArgs: TaskFormLaunchArgs.create(
            date: '2026-12-08',
            title: 'Read 30 pages',
            durationMin: 45,
            initialKind: TaskKind.flexible,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/create_flexible_$mode.png'),
      );
    });

    testWidgets('label picker sheet · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 620),
        child: TaskLabelPickerSheet(
          selectedLabelId: 'l-health',
          labelsOverride: sampleLabels,
          onCreateLabel: ({required name, required colour}) async =>
              (label: null, error: null),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/label_picker_$mode.png'),
      );
    });

    testWidgets('repeat picker sheet (Chosen weekdays) · $mode', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 640),
        child: TaskRepeatPickerSheet(
          anchorDate: anchorDate,
          initialRepeat: TaskRepeatConfig.chosenWeekdays(
            const <RecurrenceWeekday>{
              RecurrenceWeekday.monday,
              RecurrenceWeekday.wednesday,
              RecurrenceWeekday.friday,
            },
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/repeat_picker_$mode.png'),
      );
    });

    testWidgets('custom repeat sheet · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 680),
        child: TaskCustomRepeatSheet(
          anchorDate: anchorDate,
          initialConfig: TaskRepeatConfig.custom(
            frequency: RecurrenceFrequency.weekly,
            interval: 2,
            weekdays: const <RecurrenceWeekday>{
              RecurrenceWeekday.tuesday,
              RecurrenceWeekday.thursday,
            },
            endType: CustomRepeatEndType.afterCount,
            endDate: DateTime.utc(2027, 3, 31),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/custom_repeat_$mode.png'),
      );
    });

    testWidgets('Fixed conflict state · $mode', (tester) async {
      final db = await tester.runAsync(_openInMemoryDb);
      addTearDown(() async {
        if (db != null && !db.closed) {
          await db.close().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
        }
      });
      final repo = TaskRepository(database: db, clock: goldenClock);
      await tester.runAsync(
        () => repo.createTask(
          userId: userId,
          title: 'Travel',
          kind: TaskKind.fixed,
          date: anchorDate,
          startMinute: 630, // 10:30 AM - 11:00 AM
          durationMin: 30,
        ),
      );

      await pumpGolden(
        tester,
        brightness: brightness,
        taskRepoOverride: repo,
        child: const CreateEditTaskSheet(
          launchArgs: TaskFormLaunchArgs.create(
            date: '2026-12-08',
            title: 'Team call',
            startMinute: 630,
            durationMin: 60,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/create_conflict_$mode.png'),
      );
    });

    testWidgets('crosses midnight state · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        child: const CreateEditTaskSheet(
          launchArgs: TaskFormLaunchArgs.create(
            date: '2026-12-08',
            title: 'Sleep',
            startMinute: 23 * 60,
            durationMin: 8 * 60,
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/create_midnight_$mode.png'),
      );
    });

    testWidgets('edit repeating task scope sheet · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        size: const Size(390, 440),
        child: TaskEditScopeSheet(
          taskTitle: 'Work',
          repeatSummary: 'Mon \u2013 Fri',
          occurrenceDate: anchorDate,
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p05b/edit_scope_$mode.png'),
      );
    });
  }
}
