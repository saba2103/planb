@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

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

ProfileModel _profile() {
  final ts = DateTime.utc(2026, 12, 13);
  return ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  final today = DateTime.utc(2026, 12, 15);
  final tomorrow = DateTime.utc(2026, 12, 16);
  // 16.78639 hours left today (07:12:49 UTC) -> crisp decimal display.
  final goldenClock = FixedClock(DateTime.utc(2026, 12, 15, 7, 12, 49));

  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblRoutine = _label('l-routine', 'Routine', 'yellow');
  final lblTravel = _label('l-travel', 'Travel', 'red');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblFood = _label('l-food', 'Meals', 'orange');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  final normalTasks = <DayTask>[
    DayTask(
      id: 'g-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: today,
      startMinute: 0,
      durationMin: 480,
    ),
    DayTask(
      id: 'g-ready',
      title: 'Getting Ready',
      label: lblRoutine,
      kind: TaskKind.flexible,
      date: today,
      startMinute: 480,
      durationMin: 150,
    ),
    DayTask(
      id: 'g-travel-1',
      title: 'Travel',
      label: lblTravel,
      kind: TaskKind.fixed,
      date: today,
      startMinute: 630,
      durationMin: 30,
    ),
    DayTask(
      id: 'g-work',
      title: 'Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: today,
      startMinute: 660,
      durationMin: 180,
    ),
    DayTask(
      id: 'g-lunch',
      title: 'Lunch',
      label: lblFood,
      kind: TaskKind.flexible,
      date: today,
      startMinute: 840,
      durationMin: 60,
    ),
    DayTask(
      id: 'g-dinner',
      title: 'Dinner',
      label: lblFood,
      kind: TaskKind.flexible,
      date: today,
      startMinute: 1260,
      durationMin: 60,
    ),
  ];

  final untimedTasks = <DayTask>[
    ...normalTasks,
    DayTask(
      id: 'g-read',
      title: 'Read 30 pages',
      label: lblChill,
      kind: TaskKind.flexible,
      date: today,
      durationMin: 45,
    ),
    DayTask(
      id: 'g-call',
      title: 'Call Mom',
      kind: TaskKind.flexible,
      date: today,
      durationMin: 30,
    ),
    DayTask(
      id: 'g-groceries',
      title: 'Groceries',
      label: lblFood,
      kind: TaskKind.flexible,
      date: today,
      durationMin: 45,
    ),
    DayTask(
      id: 'g-sleep-tonight',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: tomorrow,
      startMinute: -60,
      durationMin: 480,
    ),
  ];

  final over24hTasks = <DayTask>[
    DayTask(
      id: 'o-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: today,
      startMinute: 0,
      durationMin: 480,
    ),
    DayTask(
      id: 'o-work',
      title: 'Deep Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: today,
      startMinute: 480,
      durationMin: 720,
    ),
    DayTask(
      id: 'o-ready',
      title: 'Getting Ready',
      label: lblRoutine,
      kind: TaskKind.flexible,
      date: today,
      startMinute: 1200,
      durationMin: 150,
    ),
    DayTask(
      id: 'o-chill',
      title: 'Chill',
      label: lblChill,
      kind: TaskKind.flexible,
      date: today,
      startMinute: 1350,
      durationMin: 90,
    ),
    DayTask(
      id: 'o-gym',
      title: 'Gym',
      label: lblTravel,
      kind: TaskKind.flexible,
      date: today,
      durationMin: 90,
    ),
  ];

  final scenarios = <String, ({List<DayTask> tasks, Size size})>{
    'empty': (tasks: const <DayTask>[], size: const Size(390, 960)),
    'normal': (tasks: normalTasks, size: const Size(390, 1280)),
    'untimed': (tasks: untimedTasks, size: const Size(390, 1680)),
    'over24h': (tasks: over24hTasks, size: const Size(390, 1480)),
  };

  for (final entry in scenarios.entries) {
    for (final themeMode in const <ThemeMode>[
      ThemeMode.light,
      ThemeMode.dark,
    ]) {
      final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
      testWidgets('P05a Home golden ${entry.key} ($themeName)', (tester) async {
        tester.view.physicalSize = entry.value.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        addTearDown(router.dispose);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(goldenClock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(_profile()),
            ),
            homeDayTasksProvider.overrideWith(
              (ref) => Stream<List<DayTask>>.value(entry.value.tasks),
            ),
            activeDumpTaskCountProvider.overrideWith(
              (ref) => Stream<int>.value(6),
            ),
          ],
        );
        addTearDown(container.dispose);
        container
            .read(themeModeControllerProvider.notifier)
            .setThemeMode(themeMode);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(PlanBApp),
          matchesGoldenFile('p05a/home_${entry.key}_$themeName.png'),
        );
      });
    }
  }
}
