import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/settings/data/label_model.dart';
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

void main() {
  final today = DateTime.utc(2026, 12, 15); // Tuesday
  final tomorrow = DateTime.utc(2026, 12, 16); // Wednesday

  final sleepLabel = _label('lbl-sleep', 'Sleep', 'grey');
  final routineLabel = _label('lbl-routine', 'Routine', 'light');
  final workLabel = _label('lbl-work', 'Work', 'blue');
  final healthLabel = _label('lbl-health', 'Health', 'green');
  final personalLabel = _label('lbl-personal', 'Personal', 'orange');

  group('HomeDaySnapshot', () {
    test('empty day produces 0h Planned and single 24H free slot', () {
      final snapshot = HomeDaySnapshot.build(
        date: today,
        tasks: const <DayTask>[],
        activeDumpTaskCount: 3,
      );

      expect(snapshot.isEmpty, isTrue);
      expect(snapshot.isOverBudget, isFalse);
      expect(snapshot.budget.plannedMin, 0);
      expect(snapshot.budget.availableMin, 1440);
      expect(snapshot.freeSlots, const <FreeSlot>[
        FreeSlot(startMinute: 0, endMinute: 1440),
      ]);
      expect(snapshot.timelineEntries, const <HomeListEntry>[
        HomeFreeSlotListEntry(FreeSlot(startMinute: 0, endMinute: 1440)),
      ]);
      expect(snapshot.timelineSegments, isEmpty);

      final planned = snapshot.donutCenterData(HomeDonutSelection.initial);
      expect(planned.title, 'Planned');
      expect(planned.durationMin, 0);
      expect(planned.subtitle, '0 Tasks');
      expect(planned.unplacedLabel, isNull);

      final available = snapshot.donutCenterData(
        const HomeDonutSummarySelection(HomeDonutMode.available),
      );
      expect(available.title, 'Available');
      expect(available.durationMin, 1440);
      expect(available.subtitle, '3 in Task Dump');
      expect(available.isSubtitleEmphasized, isTrue);
    });

    test('seed-like weekday matches DayBudget, FreeSlots, and donut states', () {
      final tasks = <DayTask>[
        // Sleep ending today (11 PM yesterday - 7 AM today, counts on today).
        DayTask(
          id: 'sleep-today',
          title: 'Sleep',
          label: sleepLabel,
          kind: TaskKind.fixed,
          date: today,
          startMinute: -60,
          durationMin: 480,
        ),
        // Tonight's Sleep crossing midnight into tomorrow (counts tomorrow!).
        DayTask(
          id: 'sleep-tomorrow',
          title: 'Sleep',
          label: sleepLabel,
          kind: TaskKind.fixed,
          date: tomorrow,
          startMinute: -60,
          durationMin: 480,
        ),
        DayTask(
          id: 'ready',
          title: 'Getting Ready',
          label: routineLabel,
          kind: TaskKind.fixed,
          date: today,
          startMinute: 420,
          durationMin: 45,
        ),
        DayTask(
          id: 'deep-work',
          title: 'Deep Work',
          label: workLabel,
          kind: TaskKind.fixed,
          date: today,
          startMinute: 570,
          durationMin: 180,
        ),
        DayTask(
          id: 'lunch',
          title: 'Lunch',
          label: routineLabel,
          kind: TaskKind.flexible,
          date: today,
          startMinute: 780,
          durationMin: 45,
        ),
        DayTask(
          id: 'roadmap',
          title: 'Review Q4 roadmap',
          label: workLabel,
          kind: TaskKind.flexible,
          date: today,
          startMinute: 900,
          durationMin: 60,
        ),
        DayTask(
          id: 'gym',
          title: 'Gym',
          label: healthLabel,
          kind: TaskKind.fixed,
          date: today,
          startMinute: 1080,
          durationMin: 60,
        ),
        // Untimed flexible task.
        DayTask(
          id: 'read',
          title: 'Read 20 pages',
          label: personalLabel,
          kind: TaskKind.flexible,
          date: today,
          durationMin: 45,
        ),
      ];

      final expectedBudget = DayBudget.compute(date: today, tasks: tasks);
      final snapshot = HomeDaySnapshot.build(
        date: today,
        tasks: tasks,
        activeDumpTaskCount: 2,
      );

      expect(snapshot.budget, expectedBudget);
      expect(snapshot.budget.fixedMin, 765); // 480 + 45 + 180 + 60
      expect(snapshot.budget.flexibleMin, 150); // 45 + 60 + 45
      expect(snapshot.budget.plannedMin, 915);
      expect(snapshot.budget.availableMin, 525);
      expect(snapshot.budget.untimedMin, 45);
      expect(snapshot.budget.taskCount, 7);
      expect(snapshot.fixedTaskCount, 4);
      expect(snapshot.flexibleTaskCount, 3);
      expect(snapshot.countsTomorrow.map((t) => t.id), ['sleep-tomorrow']);
      expect(snapshot.untimedTasks.map((t) => t.id), ['read']);

      // Free slots stop at 11 PM because tonight's Sleep blocks 11 PM - 12 AM.
      expect(snapshot.freeSlots, const <FreeSlot>[
        FreeSlot(startMinute: 465, endMinute: 570), // 7:45 AM - 9:30 AM (1h 45m)
        FreeSlot(startMinute: 750, endMinute: 780), // 12:30 PM - 1 PM (30m)
        FreeSlot(startMinute: 825, endMinute: 900), // 1:45 PM - 3 PM (1h 15m)
        FreeSlot(startMinute: 960, endMinute: 1080), // 4 PM - 6 PM (2h)
        FreeSlot(startMinute: 1140, endMinute: 1380), // 7 PM - 11 PM (4h)
      ]);

      // Timeline segments include clamped today sleep (0..420) and faded
      // countsTomorrow sleep (1380..1440).
      final tomorrowSeg = snapshot.timelineSegments.firstWhere(
        (s) => s.isCountsTomorrow,
      );
      expect(tomorrowSeg.startMinute, 1380);
      expect(tomorrowSeg.endMinute, 1440);
      expect(tomorrowSeg.task.id, 'sleep-tomorrow');

      final todaySleepSeg = snapshot.timelineSegments.firstWhere(
        (s) => s.task.id == 'sleep-today',
      );
      expect(todaySleepSeg.startMinute, 0);
      expect(todaySleepSeg.endMinute, 420);
      expect(todaySleepSeg.isCountsTomorrow, isFalse);

      // Planned donut centre includes unplaced untimed indicator.
      final plannedCenter = snapshot.donutCenterData(
        HomeDonutSelection.initial,
      );
      expect(plannedCenter.durationMin, 915);
      expect(plannedCenter.subtitle, '7 Tasks');
      expect(plannedCenter.unplacedLabel, '45m unplaced');

      // Tapping Deep Work arc shows Work label total (180 + 60 = 240 min) and
      // Deep Work's clock range.
      final workHit = snapshot.hitTestRingMinute(600);
      expect(workHit, isA<HomeDonutTaskSelection>());
      final workCenter = snapshot.donutCenterData(workHit!);
      expect(workCenter.title, 'Work');
      expect(workCenter.labelColourKey, 'blue');
      expect(workCenter.durationMin, 240);
      expect(workCenter.subtitle, '9:30 AM \u2013 12:30 PM');

      // Tapping a free arc shows its length and range.
      final freeHit = snapshot.hitTestRingMinute(1000); // inside 4 PM - 6 PM
      expect(freeHit, isA<HomeDonutFreeSlotSelection>());
      final freeCenter = snapshot.donutCenterData(freeHit!);
      expect(freeCenter.title, 'Available');
      expect(freeCenter.durationMin, 120);
      expect(freeCenter.subtitle, '4 PM \u2013 6 PM');

      // Tapping faded countsTomorrow segment (11:30 PM = 1410) does not select
      // a today task or free slot.
      expect(snapshot.hitTestRingMinute(1410), isNull);
    });

    test('over-24h day sets Available to 0 and lists Flexible tasks', () {
      final tasks = <DayTask>[
        DayTask(
          id: 'sleep',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: today,
          startMinute: 0,
          durationMin: 480,
        ),
        DayTask(
          id: 'work',
          title: 'Work Marathon',
          kind: TaskKind.fixed,
          date: today,
          startMinute: 480,
          durationMin: 720,
        ),
        DayTask(
          id: 'flex-1',
          title: 'Chill',
          kind: TaskKind.flexible,
          date: today,
          startMinute: 1200,
          durationMin: 210,
        ),
        DayTask(
          id: 'flex-2',
          title: 'Gym',
          kind: TaskKind.flexible,
          date: today,
          durationMin: 120,
        ),
      ];

      final snapshot = HomeDaySnapshot.build(date: today, tasks: tasks);
      expect(snapshot.isOverBudget, isTrue);
      expect(snapshot.budget.plannedMin, 1530); // 25h 30m
      expect(snapshot.budget.availableMin, 0);
      expect(snapshot.budget.overByMin, 90); // 1h 30m
      expect(snapshot.flexibleTasks.map((t) => t.title), ['Chill', 'Gym']);
    });

    test('donut mode cycling and toggle semantics work as specified', () {
      var sel = HomeDonutSelection.initial;
      expect(sel, const HomeDonutSummarySelection(HomeDonutMode.planned));
      sel = sel.onCenterTap();
      expect(sel, const HomeDonutSummarySelection(HomeDonutMode.available));
      sel = sel.onCenterTap();
      expect(sel, const HomeDonutSummarySelection(HomeDonutMode.fixed));
      sel = sel.onCenterTap();
      expect(sel, const HomeDonutSummarySelection(HomeDonutMode.flexible));
      sel = sel.onCenterTap();
      expect(sel, const HomeDonutSummarySelection(HomeDonutMode.planned));

      final task = DayTask(
        id: 't1',
        title: 'Solo Task',
        kind: TaskKind.flexible,
        date: today,
        startMinute: 600,
        durationMin: 60,
      );
      sel = sel.onTaskArcTap(task);
      expect(sel, HomeDonutTaskSelection(task));
      // Tapping same arc again returns to Planned.
      expect(sel.onTaskArcTap(task), HomeDonutSelection.initial);
      // Tapping centre while inspecting an arc returns to Planned.
      expect(sel.onCenterTap(), HomeDonutSelection.initial);

      const slot = FreeSlot(startMinute: 0, endMinute: 600);
      final freeSel = HomeDonutSelection.initial.onFreeArcTap(slot);
      expect(freeSel, const HomeDonutFreeSlotSelection(slot));
      expect(freeSel.onFreeArcTap(slot), HomeDonutSelection.initial);
      expect(freeSel.onCenterTap(), HomeDonutSelection.initial);
    });

    test('date and weekday formatters match Figma copy', () {
      expect(formatHomeDate(DateTime.utc(2024, 12, 28)), '28 December, 2024');
      expect(homeWeekdayName(DateTime.utc(2026, 12, 16)), 'Wednesday');
      expect(formatTaskCount(0), '0 Tasks');
      expect(formatTaskCount(1), '1 Task');
      expect(formatTaskCount(12), '12 Tasks');
    });
  });
}
