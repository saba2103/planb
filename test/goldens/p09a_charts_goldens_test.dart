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
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12);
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
  final ts = DateTime.utc(2026, 12);
  return ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: ts,
    updatedAt: ts,
  );
}

/// Deterministic rich month of realistic data matching Figma Charts frames.
List<DayTask> _buildGoldenMonthTasks() {
  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblEssentials = _label('l-essentials', 'Essentials', 'yellow');
  final lblTravel = _label('l-travel', 'Travel', 'red');
  final lblMeals = _label('l-meals', 'Meals', 'orange');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  final tasks = <DayTask>[];
  for (var day = 1; day <= 31; day++) {
    final date = DateTime.utc(2026, 12, day);
    final isWeekend =
        date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    // Sleep 11 PM - 7 AM (8h Fixed) + Essentials morning routine (Fixed)
    tasks
      ..add(
        DayTask(
          id: 'sleep-$day',
          title: 'Sleep',
          label: lblSleep,
          kind: TaskKind.fixed,
          date: date,
          startMinute: -60,
          durationMin: 480,
        ),
      )
      ..add(
        DayTask(
          id: 'ess-$day',
          title: 'Essentials',
          label: lblEssentials,
          kind: TaskKind.fixed,
          date: date,
          startMinute: 450,
          durationMin: isWeekend ? 60 : 90,
        ),
      );
    if (!isWeekend) {
      // Work 9:30 AM - 1:30 PM (4h Fixed) + Commute 8:30 - 9:30 AM (1h Flex)
      final workMin = date.weekday == DateTime.thursday ? 300 : 240;
      tasks
        ..add(
          DayTask(
            id: 'work-$day',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: date,
            startMinute: 570,
            durationMin: workMin,
          ),
        )
        ..add(
          DayTask(
            id: 'travel-$day',
            title: 'Travel',
            label: lblTravel,
            kind: TaskKind.flexible,
            date: date,
            startMinute: 510,
            durationMin: 60,
          ),
        );
    }
    // Meals 1:30 - 2:30 PM + 7:00 - 8:00 PM (2h Flexible)
    tasks
      ..add(
        DayTask(
          id: 'lunch-$day',
          title: 'Lunch',
          label: lblMeals,
          kind: TaskKind.flexible,
          date: date,
          startMinute: 810,
          durationMin: 60,
        ),
      )
      ..add(
        DayTask(
          id: 'dinner-$day',
          title: 'Dinner',
          label: lblMeals,
          kind: TaskKind.flexible,
          date: date,
          startMinute: 1140,
          durationMin: 60,
        ),
      )
      // Chill 8:00 - 9:00 PM (1h Flexible, less on Wednesday)
      ..add(
        DayTask(
          id: 'chill-$day',
          title: 'Chill',
          label: lblChill,
          kind: TaskKind.flexible,
          date: date,
          startMinute: 1200,
          durationMin: date.weekday == DateTime.wednesday ? 30 : 90,
        ),
      );

    // Unlabeled Flexible errand twice a week so "No label" grey appears.
    if (date.weekday == DateTime.tuesday || date.weekday == DateTime.friday) {
      tasks.add(
        DayTask(
          id: 'errand-$day',
          title: 'Quick errands',
          kind: TaskKind.flexible,
          date: date,
          startMinute: 1080,
          durationMin: 60,
        ),
      );
    }
  }
  return tasks;
}

void main() {
  // Tue 2026-12-09 14:30 UTC (midday during week 7-13 Dec).
  final goldenClock = FixedClock(DateTime.utc(2026, 12, 9, 14, 30));
  final goldenTasks = _buildGoldenMonthTasks();
  final goldenClearedDumps = <DateTime>[
    DateTime.utc(2026, 12, 2, 11),
    DateTime.utc(2026, 12, 4, 16),
    DateTime.utc(2026, 12, 7, 10),
    DateTime.utc(2026, 12, 8, 12),
    DateTime.utc(2026, 12, 8, 17),
    DateTime.utc(2026, 12, 9, 9),
    DateTime.utc(2026, 12, 9, 11),
    DateTime.utc(2026, 12, 9, 13),
  ];

  final scenarios =
      <
        ({
          String name,
          ChartsRangeKind rangeKind,
          ChartsSubView subView,
          bool empty,
          Size size,
        })
      >[
        (
          name: 'day',
          rangeKind: ChartsRangeKind.day,
          subView: ChartsSubView.overview,
          empty: false,
          size: const Size(390, 1460),
        ),
        (
          name: 'week',
          rangeKind: ChartsRangeKind.week,
          subView: ChartsSubView.overview,
          empty: false,
          size: const Size(390, 1320),
        ),
        (
          name: 'month',
          rangeKind: ChartsRangeKind.month,
          subView: ChartsSubView.overview,
          empty: false,
          size: const Size(390, 1220),
        ),
        (
          name: 'by_label',
          rangeKind: ChartsRangeKind.week,
          subView: ChartsSubView.byLabel,
          empty: false,
          size: const Size(390, 1060),
        ),
        (
          name: 'patterns',
          rangeKind: ChartsRangeKind.week,
          subView: ChartsSubView.patterns,
          empty: false,
          size: const Size(390, 1020),
        ),
        (
          name: 'empty',
          rangeKind: ChartsRangeKind.day,
          subView: ChartsSubView.overview,
          empty: true,
          size: const Size(390, 850),
        ),
      ];

  for (final scenario in scenarios) {
    for (final themeMode in const [ThemeMode.light, ThemeMode.dark]) {
      final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';

      testWidgets('golden charts ${scenario.name} ($themeName)', (
        tester,
      ) async {
        tester.view.physicalSize = scenario.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/charts');
        addTearDown(router.dispose);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(goldenClock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(_profile()),
            ),
            chartsRangeTasksProvider.overrideWith(
              (ref) => Stream<List<DayTask>>.value(
                scenario.empty ? const <DayTask>[] : goldenTasks,
              ),
            ),
            chartsClearedDumpTimestampsProvider.overrideWith(
              (ref) => Stream<List<DateTime>>.value(
                scenario.empty ? const <DateTime>[] : goldenClearedDumps,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        container
            .read(themeModeControllerProvider.notifier)
            .setThemeMode(themeMode);
        container
            .read(chartsFilterControllerProvider.notifier)
            .setRangeKind(scenario.rangeKind);
        container
            .read(chartsFilterControllerProvider.notifier)
            .setSubView(scenario.subView);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 120));

        await expectLater(
          find.byType(PlanBApp),
          matchesGoldenFile('p09a/charts_${scenario.name}_$themeName.png'),
        );
      });
    }
  }
}
