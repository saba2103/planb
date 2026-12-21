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
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';

const _viewports = <String, Size>{
  'phone': Size(390, 1120),
  'tablet': Size(834, 1194),
  'desktop': Size(1440, 1024),
};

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

class _GoldenScenario {
  const _GoldenScenario({
    required this.name,
    required this.clock,
    required this.tasks,
    this.weekTasks,
    this.dumpTasks = const <DumpTaskModel>[],
  });

  final String name;
  final FixedClock clock;
  final List<DayTask> tasks;
  final List<DayTask>? weekTasks;
  final List<DumpTaskModel> dumpTasks;
}

void main() {
  final tuesday = DateTime.utc(2026, 12, 15);
  final wednesday = DateTime.utc(2026, 12, 16);
  final monday = DateTime.utc(2026, 12, 14);
  final ts = DateTime.utc(2026, 12, 10);

  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblRoutine = _label('l-routine', 'Routine', 'yellow');
  final lblTravel = _label('l-travel', 'Travel', 'red');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblMeals = _label('l-meals', 'Meals', 'orange');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  final baseDayTasks = <DayTask>[
    DayTask(
      id: 'g-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: -60,
      durationMin: 480, // ends 7:00 AM
    ),
    DayTask(
      id: 'g-ready',
      title: 'Getting Ready',
      label: lblRoutine,
      kind: TaskKind.flexible,
      date: tuesday,
      startMinute: 480, // 8:00 AM - 10:30 AM
      durationMin: 150,
    ),
    DayTask(
      id: 'g-travel',
      title: 'Travel',
      label: lblTravel,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 630, // 10:30 AM - 11:00 AM
      durationMin: 30,
    ),
    DayTask(
      id: 'g-work',
      title: 'Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 660, // 11:00 AM - 3:00 PM (4h)
      durationMin: 240,
    ),
    DayTask(
      id: 'g-lunch',
      title: 'Lunch',
      label: lblMeals,
      kind: TaskKind.flexible,
      date: tuesday,
      startMinute: 900, // 3:00 PM - 4:00 PM
      durationMin: 60,
    ),
  ];

  // 480 + 740 + 90 + 90 = 1400m -> 40m slack left today.
  final slackTasks = <DayTask>[
    DayTask(
      id: 's-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 0,
      durationMin: 480,
    ),
    DayTask(
      id: 's-work',
      title: 'Deep Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 540,
      durationMin: 740,
    ),
    DayTask(
      id: 's-chill',
      title: 'Chill',
      label: lblChill,
      kind: TaskKind.flexible,
      date: tuesday,
      startMinute: 1280,
      durationMin: 90,
    ),
    DayTask(
      id: 's-gym',
      title: 'Gym',
      label: lblRoutine,
      kind: TaskKind.flexible,
      date: tuesday,
      durationMin: 90,
    ),
  ];

  // Last Fixed task ends at 9 PM; tomorrow's Sleep crosses midnight.
  final windDownTasks = <DayTask>[
    DayTask(
      id: 'w-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: -60,
      durationMin: 480,
    ),
    DayTask(
      id: 'w-work',
      title: 'Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 660,
      durationMin: 240,
    ),
    DayTask(
      id: 'w-travel',
      title: 'Travel',
      label: lblTravel,
      kind: TaskKind.fixed,
      date: tuesday,
      startMinute: 1230, // 8:30 PM - 9:00 PM
      durationMin: 30,
    ),
    DayTask(
      id: 'w-sleep-tomorrow',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: wednesday,
      startMinute: -60,
      durationMin: 480,
    ),
  ];

  final mondayTasks = <DayTask>[
    DayTask(
      id: 'm-sleep',
      title: 'Sleep',
      label: lblSleep,
      kind: TaskKind.fixed,
      date: monday,
      startMinute: -60,
      durationMin: 480,
    ),
    DayTask(
      id: 'm-work',
      title: 'Work',
      label: lblWork,
      kind: TaskKind.fixed,
      date: monday,
      startMinute: 660,
      durationMin: 240,
    ),
  ];

  final freshWeekHistory = <DayTask>[
    ...mondayTasks,
    DayTask(
      id: 'h-gym',
      title: 'Gym',
      kind: TaskKind.flexible,
      date: tuesday,
      startMinute: 1080,
      durationMin: 60,
    ),
    DayTask(
      id: 'h-read',
      title: 'Read',
      kind: TaskKind.flexible,
      date: wednesday,
      startMinute: 1200,
      durationMin: 30,
    ),
  ];

  final freshDumpTasks = <DumpTaskModel>[
    DumpTaskModel(
      id: 'd1',
      userId: 'user-1',
      title: 'Gym',
      createdAt: ts,
      updatedAt: ts,
    ),
    DumpTaskModel(
      id: 'd2',
      userId: 'user-1',
      title: 'Read',
      createdAt: ts,
      updatedAt: ts,
    ),
    DumpTaskModel(
      id: 'd3',
      userId: 'user-1',
      title: 'Book dentist',
      createdAt: ts,
      updatedAt: ts,
    ),
  ];

  final scenarios = <_GoldenScenario>[
    _GoldenScenario(
      name: 'countdown_payoff',
      // 8:15 AM -> 4h Work ahead, Next Fixed Travel 10:30 AM in 2h 15m.
      clock: FixedClock(DateTime.utc(2026, 12, 15, 8, 15)),
      tasks: baseDayTasks,
    ),
    _GoldenScenario(
      name: 'slack_warning',
      // 8:15 AM -> 40m slack left today.
      clock: FixedClock(DateTime.utc(2026, 12, 15, 8, 15)),
      tasks: slackTasks,
    ),
    _GoldenScenario(
      name: 'wind_down',
      // 9:35:03 PM -> 2.41583 hours left · day is done.
      clock: FixedClock(DateTime.utc(2026, 12, 15, 21, 35, 3)),
      tasks: windDownTasks,
    ),
    _GoldenScenario(
      name: 'past_checkin',
      // 11:30 AM -> Getting Ready (Flexible) ended at 10:30 AM.
      clock: FixedClock(DateTime.utc(2026, 12, 15, 11, 30)),
      tasks: baseDayTasks,
    ),
    _GoldenScenario(
      name: 'monday_fresh_start',
      // Monday 8:15 AM -> A fresh week card with 3 waiting, 2 fit.
      clock: FixedClock(DateTime.utc(2026, 12, 14, 8, 15)),
      tasks: mondayTasks,
      weekTasks: freshWeekHistory,
      dumpTasks: freshDumpTasks,
    ),
  ];

  for (final scenario in scenarios) {
    for (final viewportEntry in _viewports.entries) {
      for (final mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
        final modeName = mode == ThemeMode.light ? 'light' : 'dark';
        testWidgets(
          'P12a golden ${scenario.name} ${viewportEntry.key} $modeName',
          (tester) async {
            final size = viewportEntry.value;
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final router = createAppRouter(
              enableDevGallery: false,
              enableDevSync: false,
            );
            addTearDown(router.dispose);

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  clockProvider.overrideWithValue(scenario.clock),
                  homeLiveTickerEnabledProvider.overrideWithValue(false),
                  currentProfileProvider.overrideWith(
                    (_) => Stream<ProfileModel?>.value(_profile()),
                  ),
                  authUserStreamProvider.overrideWith(
                    (_) => Stream<AuthUser?>.value(
                      const AuthUser(
                        id: 'user-1',
                        email: 'saba@planb.app',
                        displayName: 'Saba',
                      ),
                    ),
                  ),
                  homeDayTasksProvider.overrideWith(
                    (_) => Stream<List<DayTask>>.value(scenario.tasks),
                  ),
                  homeTodayCheckinsProvider.overrideWith(
                    (_) => Stream<List<TaskCheckinModel>>.value(
                      const <TaskCheckinModel>[],
                    ),
                  ),
                  homeActiveDumpTasksProvider.overrideWith(
                    (_) =>
                        Stream<List<DumpTaskModel>>.value(scenario.dumpTasks),
                  ),
                  activeDumpTaskCountProvider.overrideWith(
                    (_) => Stream<int>.value(scenario.dumpTasks.length),
                  ),
                  homeWeekTasksProvider.overrideWith(
                    (_) => Stream<List<DayTask>>.value(
                      scenario.weekTasks ?? scenario.tasks,
                    ),
                  ),
                  todoStreamProvider.overrideWith(
                    (_) => Stream<List<TodoModel>>.value(const <TodoModel>[]),
                  ),
                  freshStartStoreProvider.overrideWithValue(
                    InMemoryFreshStartStore(),
                  ),
                ],
                child: _ThemeModeBootstrap(
                  mode: mode,
                  child: PlanBApp(routerOverride: router),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));
            await tester.pump(const Duration(milliseconds: 250));

            await expectLater(
              find.byType(PlanBApp),
              matchesGoldenFile(
                'p12a/${scenario.name}_${viewportEntry.key}_$modeName.png',
              ),
            );
          },
        );
      }
    }
  }
}

class _ThemeModeBootstrap extends ConsumerStatefulWidget {
  const _ThemeModeBootstrap({required this.mode, required this.child});

  final ThemeMode mode;
  final Widget child;

  @override
  ConsumerState<_ThemeModeBootstrap> createState() =>
      _ThemeModeBootstrapState();
}

class _ThemeModeBootstrapState extends ConsumerState<_ThemeModeBootstrap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(themeModeControllerProvider.notifier).setThemeMode(widget.mode);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
