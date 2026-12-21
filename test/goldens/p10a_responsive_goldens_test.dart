@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';

const _viewports = <String, Size>{
  '834': Size(834, 1194),
  '1440': Size(1440, 1024),
};

void main() {
  final nowUtc = DateTime.utc(2026, 12, 15, 15, 20);
  final today = DateTime.utc(2026, 12, 15);
  final created = DateTime.utc(2026, 12, 1, 8);

  final workLabel = LabelModel(
    id: 'lbl-work',
    userId: 'u1',
    name: 'Work',
    colourKey: 'blue',
    createdAt: created,
    updatedAt: created,
  );
  final sleepLabel = LabelModel(
    id: 'lbl-sleep',
    userId: 'u1',
    name: 'Sleep',
    colourKey: 'green',
    sortOrder: 1,
    createdAt: created,
    updatedAt: created,
  );
  final travelLabel = LabelModel(
    id: 'lbl-travel',
    userId: 'u1',
    name: 'Travel',
    colourKey: 'red',
    sortOrder: 2,
    createdAt: created,
    updatedAt: created,
  );
  final mealsLabel = LabelModel(
    id: 'lbl-meals',
    userId: 'u1',
    name: 'Meals',
    colourKey: 'orange',
    sortOrder: 3,
    createdAt: created,
    updatedAt: created,
  );
  final healthLabel = LabelModel(
    id: 'lbl-health',
    userId: 'u1',
    name: 'Health',
    colourKey: 'pink',
    sortOrder: 4,
    createdAt: created,
    updatedAt: created,
  );
  final essentialsLabel = LabelModel(
    id: 'lbl-essentials',
    userId: 'u1',
    name: 'Essentials',
    colourKey: 'yellow',
    sortOrder: 5,
    createdAt: created,
    updatedAt: created,
  );
  final allLabels = <LabelModel>[
    workLabel,
    sleepLabel,
    travelLabel,
    mealsLabel,
    healthLabel,
    essentialsLabel,
  ];

  List<DayTask> buildTasksForDay(DateTime day) {
    final iso = formatIsoDate(day);
    return <DayTask>[
      DayTask(
        id: 'sleep-$iso',
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: day,
        startMinute: -60,
        durationMin: 480,
        label: sleepLabel,
      ),
      DayTask(
        id: 'ready-$iso',
        title: 'Getting Ready',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 7 * 60,
        durationMin: 60,
        label: essentialsLabel,
      ),
      DayTask(
        id: 'commute-am-$iso',
        title: 'Commute',
        kind: TaskKind.fixed,
        date: day,
        startMinute: 8 * 60,
        durationMin: 60,
        label: travelLabel,
      ),
      DayTask(
        id: 'deep-$iso',
        title: 'Deep work',
        kind: TaskKind.fixed,
        date: day,
        startMinute: 9 * 60,
        durationMin: 240,
        label: workLabel,
      ),
      DayTask(
        id: 'lunch-$iso',
        title: 'Lunch',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 13 * 60,
        durationMin: 60,
        label: mealsLabel,
      ),
      DayTask(
        id: 'calls-$iso',
        title: 'Client calls',
        kind: TaskKind.fixed,
        date: day,
        startMinute: 14 * 60,
        durationMin: 120,
        label: workLabel,
      ),
      DayTask(
        id: 'prs-$iso',
        title: 'Review PRs',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 16 * 60,
        durationMin: 90,
        label: workLabel,
      ),
      DayTask(
        id: 'gym-$iso',
        title: 'Gym',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 19 * 60,
        durationMin: 60,
        label: healthLabel,
      ),
      DayTask(
        id: 'dinner-$iso',
        title: 'Dinner',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 20 * 60 + 30,
        durationMin: 60,
        label: mealsLabel,
      ),
    ];
  }

  final weekMonday = DateTime.utc(2026, 12, 14);
  final weekTasks = <DayTask>[
    for (var i = 0; i < 8; i++) ...buildTasksForDay(addDays(weekMonday, i)),
  ];

  final todos = <TodoModel>[
    TodoModel(
      id: 'td-overdue-1',
      userId: 'u1',
      title: 'Pay electricity bill',
      date: DateTime.utc(2026, 12, 13),
      createdAt: created,
      updatedAt: created,
    ),
    TodoModel(
      id: 'td-overdue-2',
      userId: 'u1',
      title: 'Reply to landlord',
      date: DateTime.utc(2026, 12, 12),
      sortOrder: 1,
      createdAt: created,
      updatedAt: created,
    ),
    TodoModel(
      id: 'td-today-1',
      userId: 'u1',
      title: 'Buy groceries',
      date: today,
      createdAt: created,
      updatedAt: created,
    ),
    TodoModel(
      id: 'td-today-2',
      userId: 'u1',
      title: 'Call mom',
      date: today,
      sortOrder: 1,
      createdAt: created,
      updatedAt: created,
    ),
    TodoModel(
      id: 'td-today-3',
      userId: 'u1',
      title: 'Pick up dry cleaning',
      date: today,
      doneAt: nowUtc,
      sortOrder: 2,
      createdAt: created,
      updatedAt: created,
    ),
    TodoModel(
      id: 'td-tomorrow-1',
      userId: 'u1',
      title: 'Send invoice to client',
      date: addDays(today, 1),
      createdAt: created,
      updatedAt: created,
    ),
  ];

  final dumpActive = <DumpTaskModel>[
    DumpTaskModel(
      id: 'dmp-1',
      userId: 'u1',
      title: 'Book dentist appointment',
      createdAt: DateTime.utc(2026, 12, 12, 10),
      updatedAt: DateTime.utc(2026, 12, 12, 10),
    ),
    DumpTaskModel(
      id: 'dmp-2',
      userId: 'u1',
      title: 'Renew car insurance',
      sortOrder: 1,
      createdAt: DateTime.utc(2026, 12, 13, 10),
      updatedAt: DateTime.utc(2026, 12, 13, 10),
    ),
    DumpTaskModel(
      id: 'dmp-3',
      userId: 'u1',
      title: 'Plan Goa trip with friends',
      source: DumpTaskSource.voice,
      sortOrder: 2,
      createdAt: DateTime.utc(2026, 12, 14, 10),
      updatedAt: DateTime.utc(2026, 12, 14, 10),
    ),
  ];

  final dumpCleared = <ClearedDumpEntry>[
    ClearedDumpEntry(
      dumpTask: DumpTaskModel(
        id: 'dmp-cleared-1',
        userId: 'u1',
        title: 'Pay rent',
        clearedAt: DateTime.utc(2026, 12, 14, 9),
        clearedTaskId: 'task-rent',
        createdAt: DateTime.utc(2026, 12, 10, 9),
        updatedAt: DateTime.utc(2026, 12, 14, 9),
      ),
    ),
  ];

  final testProfile = ProfileModel(
    id: 'u1',
    userId: 'u1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: created,
    updatedAt: created,
  );
  const testAuthUser = AuthUser(
    id: 'u1',
    email: 'saba@planb.app',
    displayName: 'Saba',
    provider: 'google',
  );

  ProviderContainer buildSeededContainer(ThemeMode themeMode) {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(nowUtc)),
        homeLiveTickerEnabledProvider.overrideWithValue(false),
        currentProfileProvider.overrideWith(
          (ref) => Stream<ProfileModel?>.value(testProfile),
        ),
        authUserStreamProvider.overrideWith(
          (ref) => Stream<AuthUser?>.value(testAuthUser),
        ),
        labelsStreamProvider.overrideWith(
          (ref) => Stream<List<LabelModel>>.value(allLabels),
        ),
        labelsWithCountsProvider.overrideWith(
          (ref) => AsyncValue<List<LabelWithCount>>.data(<LabelWithCount>[
            LabelWithCount(label: workLabel, taskCount: 12),
            LabelWithCount(label: sleepLabel, taskCount: 7),
            LabelWithCount(label: travelLabel, taskCount: 10),
            LabelWithCount(label: mealsLabel, taskCount: 14),
            LabelWithCount(label: healthLabel, taskCount: 5),
            LabelWithCount(label: essentialsLabel, taskCount: 7),
          ]),
        ),
        homeDayTasksProvider.overrideWith(
          (ref) => Stream<List<DayTask>>.value(weekTasks),
        ),
        calendarDayTasksProvider.overrideWith(
          (ref, isoDate) => Stream<List<DayTask>>.value(weekTasks),
        ),
        calendarWeekTasksProvider.overrideWith(
          (ref, mondayIso) => Stream<List<DayTask>>.value(weekTasks),
        ),
        chartsRangeTasksProvider.overrideWith(
          (ref) => Stream<List<DayTask>>.value(weekTasks),
        ),
        chartsClearedDumpTimestampsProvider.overrideWith(
          (ref) => Stream<List<DateTime>>.value(<DateTime>[
            DateTime.utc(2026, 12, 14, 9),
          ]),
        ),
        todoStreamProvider.overrideWith(
          (ref) => Stream<List<TodoModel>>.value(todos),
        ),
        activeDumpTaskCountProvider.overrideWith(
          (ref) => Stream<int>.value(dumpActive.length),
        ),
        dumpListSnapshotProvider.overrideWith(
          (ref) => Stream<DumpListSnapshot>.value(
            DumpListSnapshot(
              activeItems: dumpActive,
              clearedItems: dumpCleared,
            ),
          ),
        ),
        voiceAvailableProvider.overrideWithValue(true),
      ],
    );
    container
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(themeMode);
    // Default Charts to Week view matching Figma Responsive Charts frames.
    container
        .read(chartsFilterControllerProvider.notifier)
        .setRangeKind(ChartsRangeKind.week);
    return container;
  }

  const routes = <String, String>{
    'home': '/home',
    'calendar': '/calendar',
    'charts': '/charts',
    'todo': '/todo',
    'dump': '/dump',
    'settings': '/settings',
  };

  for (final routeEntry in routes.entries) {
    for (final themeMode in const <ThemeMode>[
      ThemeMode.light,
      ThemeMode.dark,
    ]) {
      final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
      for (final viewportEntry in _viewports.entries) {
        final widthLabel = viewportEntry.key;
        final size = viewportEntry.value;

        testWidgets(
          'P10a golden ${routeEntry.key} ($themeName, ${widthLabel}w)',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final router = createAppRouter(initialLocation: routeEntry.value);
            addTearDown(router.dispose);

            final container = buildSeededContainer(themeMode);
            addTearDown(container.dispose);

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: PlanBApp(routerOverride: router),
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));
            await tester.pump(const Duration(milliseconds: 250));

            await expectLater(
              find.byType(PlanBApp),
              matchesGoldenFile(
                'p10a/${routeEntry.key}_${themeName}_${widthLabel}w.png',
              ),
            );
          },
        );
      }
    }
  }

  // Desktop Create Task centered dialog over Home (matching Figma 2186:75834).
  for (final themeMode in const <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
    testWidgets('P10a golden create_task_dialog ($themeName, 1440w)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter();
      addTearDown(router.dispose);

      final container = buildSeededContainer(themeMode);
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: PlanBApp(routerOverride: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      unawaited(router.push('/task/new?date=2026-12-16&start=600&duration=30'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      await expectLater(
        find.byType(PlanBApp),
        matchesGoldenFile('p10a/create_task_dialog_${themeName}_1440w.png'),
      );
    });
  }
}
