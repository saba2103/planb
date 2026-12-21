@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_screen.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/presentation/pickers/task_delete_scope_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_edit_scope_sheet.dart';
import 'package:planb/features/tasks/presentation/task_detail_providers.dart';
import 'package:planb/features/tasks/presentation/task_detail_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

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

void main() {
  final anchorDay = DateTime.utc(2026, 12, 15); // Tue, 15 Dec 2026
  final tomorrow = DateTime.utc(2026, 12, 16);
  const anchorIso = '2026-12-15';
  // 12:34 PM UTC -> matches Figma's 12:34 PM now marker.
  final goldenClock = FixedClock(DateTime.utc(2026, 12, 15, 12, 34));

  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblRoutine = _label('l-routine', 'Routine', 'yellow');
  final lblTravel = _label('l-travel', 'Travel', 'red');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblMeals = _label('l-meals', 'Meals', 'orange');
  final lblHealth = _label('l-health', 'Health', 'pink');

  final sampleProfile = ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: anchorDay,
    updatedAt: anchorDay,
  );

  final workSeries = TaskSeriesModel(
    id: 'series-work',
    userId: 'user-1',
    title: 'Work',
    labelId: lblWork.id,
    kind: TaskKind.fixed,
    startMinute: 660,
    durationMin: 180,
    rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
    startsOn: DateTime.utc(2026, 12),
    createdAt: anchorDay,
    updatedAt: anchorDay,
  );

  final normalTasks = <DayTask>[
    DayTask(
      id: 'sleep-today',
      title: 'Sleep',
      kind: TaskKind.fixed,
      date: anchorDay,
      startMinute: -60, // 11 PM -> 7 AM
      durationMin: 480,
      label: lblSleep,
    ),
    DayTask(
      id: 'getting-ready',
      title: 'Getting Ready',
      kind: TaskKind.flexible,
      date: anchorDay,
      startMinute: 540, // 9 AM -> 10:30 AM
      durationMin: 90,
      label: lblRoutine,
    ),
    DayTask(
      id: 'travel',
      title: 'Travel',
      kind: TaskKind.flexible,
      date: anchorDay,
      startMinute: 630, // 10:30 AM -> 11 AM
      durationMin: 30,
      label: lblTravel,
    ),
    DayTask(
      id: 'work-am',
      title: 'Work',
      kind: TaskKind.fixed,
      date: anchorDay,
      startMinute: 660, // 11 AM -> 2 PM
      durationMin: 180,
      label: lblWork,
      seriesId: workSeries.id,
      occurrenceDate: anchorDay,
    ),
    DayTask(
      id: 'stretch',
      title: 'Stretch',
      kind: TaskKind.flexible,
      date: anchorDay,
      startMinute: 720, // 12 PM -> 1 PM (overlaps Work -> side by side!)
      durationMin: 60,
      label: lblHealth,
    ),
    DayTask(
      id: 'lunch',
      title: 'Lunch',
      kind: TaskKind.flexible,
      date: anchorDay,
      startMinute: 840, // 2 PM -> 3 PM
      durationMin: 60,
      label: lblMeals,
    ),
    DayTask(
      id: 'sleep-tomorrow',
      title: 'Sleep',
      kind: TaskKind.fixed,
      date: tomorrow,
      startMinute: -60, // 11 PM tonight -> 7 AM tomorrow (faded block)
      durationMin: 480,
      label: lblSleep,
    ),
  ];

  final tasksWithAnytime = <DayTask>[
    ...normalTasks,
    DayTask(
      id: 'anytime-read',
      title: 'Read 30 pages',
      kind: TaskKind.flexible,
      date: anchorDay,
      durationMin: 45,
      label: lblHealth,
    ),
    DayTask(
      id: 'anytime-groceries',
      title: 'Order groceries',
      kind: TaskKind.flexible,
      date: anchorDay,
      durationMin: 30,
      label: lblMeals,
    ),
  ];

  Future<void> pumpGolden(
    WidgetTester tester, {
    required Brightness brightness,
    required Widget child,
    List<DayTask>? dayTasks,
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
          homeLiveTickerEnabledProvider.overrideWithValue(false),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(sampleProfile),
          ),
          calendarDayTasksProvider(anchorIso).overrideWith(
            (ref) => Stream<List<DayTask>>.value(dayTasks ?? normalTasks),
          ),
          taskDetailSeriesProvider(
            workSeries.id,
          ).overrideWith((ref) => Stream<TaskSeriesModel?>.value(workSeries)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(brightness),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('calendar normal · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        dayTasks: normalTasks,
        child: const CalendarScreen(initialDateParam: anchorIso),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/calendar_normal_$mode.png'),
      );
    });

    testWidgets('calendar empty · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        dayTasks: const <DayTask>[],
        child: const CalendarScreen(initialDateParam: anchorIso),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/calendar_empty_$mode.png'),
      );
    });

    testWidgets('calendar with Anytime strip · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        dayTasks: tasksWithAnytime,
        child: const CalendarScreen(initialDateParam: anchorIso),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/calendar_anytime_$mode.png'),
      );
    });

    testWidgets('task detail one-off · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        dayTasks: normalTasks,
        child: const ColoredBox(
          color: Color(0x73000000),
          child: PlanBResponsiveTaskContainer(
            child: TaskDetailSheet(taskId: 'lunch', occurrenceDate: anchorIso),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/task_detail_one_off_$mode.png'),
      );
    });

    testWidgets('task detail repeating · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        dayTasks: normalTasks,
        child: const ColoredBox(
          color: Color(0x73000000),
          child: PlanBResponsiveTaskContainer(
            child: TaskDetailSheet(
              taskId: 'work-am',
              occurrenceDate: anchorIso,
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/task_detail_repeating_$mode.png'),
      );
    });

    testWidgets('edit scope sheet · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        child: ColoredBox(
          color: const Color(0x73000000),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              color: buildPlanBThemeData(brightness).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: TaskEditScopeSheet(
                taskTitle: 'Work',
                repeatSummary: 'Mon \u2013 Fri',
                occurrenceDate: anchorDay,
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/scope_edit_$mode.png'),
      );
    });

    testWidgets('delete scope sheet · $mode', (tester) async {
      await pumpGolden(
        tester,
        brightness: brightness,
        child: ColoredBox(
          color: const Color(0x73000000),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              color: buildPlanBThemeData(brightness).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: TaskDeleteScopeSheet(
                taskTitle: 'Work',
                repeatSummary: 'Mon \u2013 Fri',
                occurrenceDate: anchorDay,
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p06/scope_delete_$mode.png'),
      );
    });
  }
}
