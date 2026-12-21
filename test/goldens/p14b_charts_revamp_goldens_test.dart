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
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

final _ts = DateTime.utc(2026, 12);

LabelModel _label(String id, String name, String colourKey) => LabelModel(
  id: id,
  userId: 'u1',
  name: name,
  colourKey: colourKey,
  createdAt: _ts,
  updatedAt: _ts,
);

ProfileModel _profile() => ProfileModel(
  id: 'u1',
  userId: 'u1',
  displayName: 'Saba',
  onboardingDone: true,
  createdAt: _ts,
  updatedAt: _ts,
);

DateTime _d(int day) => DateTime.utc(2026, 12, day);

/// Three weeks shaped like the R6 frames: Sleep, Work, Essentials, Meals,
/// Travel, a Gym repeat and Chill.
List<DayTask> _tasks() {
  final sleep = _label('l-sleep', 'Sleep', 'green');
  final work = _label('l-work', 'Work', 'blue');
  final ess = _label('l-ess', 'Essentials', 'yellow');
  final meals = _label('l-meals', 'Meals', 'orange');
  final travel = _label('l-travel', 'Travel', 'red');
  final chill = _label('l-chill', 'Chill', 'pink');
  final tasks = <DayTask>[];
  for (var day = 1; day <= 22; day++) {
    final date = _d(day);
    final weekend = date.weekday >= DateTime.saturday;
    DayTask t(
      String id,
      String title,
      LabelModel label,
      TaskKind kind,
      int? start,
      int duration, {
      String? seriesId,
    }) => DayTask(
      id: '$id-$day',
      title: title,
      label: label,
      kind: kind,
      date: date,
      startMinute: start,
      durationMin: duration,
      seriesId: seriesId,
      occurrenceDate: seriesId == null ? null : date,
    );
    tasks
      ..add(t('sleep', 'Sleep', sleep, TaskKind.fixed, -60, 480))
      ..add(t('ready', 'Get ready', ess, TaskKind.fixed, 420, 60))
      ..add(t('lunch', 'Lunch', meals, TaskKind.flexible, 780, 60))
      ..add(t('dinner', 'Dinner', meals, TaskKind.flexible, 1200, 60))
      ..add(
        t(
          'gym',
          'Gym',
          chill,
          TaskKind.flexible,
          1080,
          60,
          seriesId: 'ser_gym',
        ),
      );
    if (!weekend) {
      tasks
        ..add(t('work', 'Deep Work', work, TaskKind.fixed, 540, 240))
        ..add(t('commute', 'Commute', travel, TaskKind.fixed, 480, 60))
        ..add(t('review', 'Review', work, TaskKind.flexible, 840, 120));
    } else {
      tasks.add(t('walk', 'Long walk', chill, TaskKind.flexible, 600, 120));
    }
  }
  return tasks;
}

TaskCheckinModel _checkin(int day, CheckinOutcome outcome, {int? actual}) =>
    TaskCheckinModel(
      id: 'c$day',
      userId: 'u1',
      seriesId: 'ser_gym',
      occurrenceDate: _d(day),
      outcome: outcome,
      actualDurationMin: actual,
      createdAt: _ts,
      updatedAt: _ts,
    );

final _checkins = <TaskCheckinModel>[
  _checkin(7, CheckinOutcome.asPlanned),
  _checkin(8, CheckinOutcome.ranOver, actual: 80),
  _checkin(9, CheckinOutcome.skipped),
  _checkin(10, CheckinOutcome.asPlanned),
  _checkin(11, CheckinOutcome.ranOver, actual: 80),
  _checkin(12, CheckinOutcome.ranOver, actual: 85),
  _checkin(13, CheckinOutcome.asPlanned),
  _checkin(14, CheckinOutcome.ranOver, actual: 80),
];

void main() {
  final scenarios =
      <({String name, ChartsRangeKind kind, DateTime now, double height})>[
        (
          name: 'day',
          kind: ChartsRangeKind.day,
          // Tue 15 Dec 12:30 PM.
          now: DateTime.utc(2026, 12, 15, 12, 30),
          height: 1750,
        ),
        (
          name: 'week',
          kind: ChartsRangeKind.week,
          now: DateTime.utc(2026, 12, 15, 12, 30),
          height: 2000,
        ),
        (
          name: 'weekly_review',
          kind: ChartsRangeKind.week,
          // Mon 14 Dec 9 AM.
          now: DateTime.utc(2026, 12, 14, 9),
          height: 2900,
        ),
      ];
  const viewports = <String, double>{
    'phone': 390,
    'tablet': 834,
    'desktop': 1440,
  };

  for (final scenario in scenarios) {
    for (final viewport in viewports.entries) {
      for (final themeMode in const [ThemeMode.light, ThemeMode.dark]) {
        final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
        final height = viewport.key == 'phone'
            ? scenario.height
            : scenario.height * 0.75;
        testWidgets(
          'golden P14b ${scenario.name} ${viewport.key} ($themeName)',
          (tester) async {
            tester.view.physicalSize = Size(viewport.value, height);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final router = createAppRouter(initialLocation: '/charts');
            addTearDown(router.dispose);

            final container = ProviderContainer(
              overrides: [
                clockProvider.overrideWithValue(FixedClock(scenario.now)),
                homeLiveTickerEnabledProvider.overrideWithValue(false),
                currentProfileProvider.overrideWith(
                  (ref) => Stream<ProfileModel?>.value(_profile()),
                ),
                chartsRangeTasksProvider.overrideWith(
                  (ref) => Stream<List<DayTask>>.value(_tasks()),
                ),
                chartsRangeCheckinsProvider.overrideWith(
                  (ref) => Stream<List<TaskCheckinModel>>.value(_checkins),
                ),
                chartsClearedDumpTimestampsProvider.overrideWith(
                  (ref) => Stream<List<DateTime>>.value([
                    DateTime.utc(2026, 12, 3, 10),
                    DateTime.utc(2026, 12, 8, 10),
                    DateTime.utc(2026, 12, 10, 10),
                    DateTime.utc(2026, 12, 11, 10),
                  ]),
                ),
                chartsWaitingDumpCountProvider.overrideWith(
                  (ref) => Stream<int>.value(4),
                ),
              ],
            );
            addTearDown(container.dispose);
            container
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(themeMode);
            container
                .read(chartsFilterControllerProvider.notifier)
                .setRangeKind(scenario.kind);

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: PlanBApp(routerOverride: router),
              ),
            );
            await tester.pump(const Duration(milliseconds: 120));
            await tester.pump(const Duration(milliseconds: 120));
            await tester.pump(const Duration(milliseconds: 120));

            await expectLater(
              find.byType(PlanBApp),
              matchesGoldenFile(
                'p14b/${scenario.name}_${viewport.key}_$themeName.png',
              ),
            );
          },
        );
      }
    }
  }
}
