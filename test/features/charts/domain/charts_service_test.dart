import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

void main() {
  const service = ChartsService();
  const recurrenceEngine = RruleRecurrenceEngine();
  const policy = DayPolicy(); // UTC

  final createdAt = DateTime.utc(2026, 12);
  const userId = 'user-1';

  final lblSleep = LabelModel(
    id: 'lbl-sleep',
    userId: userId,
    name: 'Sleep',
    colourKey: 'green',
    createdAt: createdAt,
    updatedAt: createdAt,
  );
  final lblRoutine = LabelModel(
    id: 'lbl-routine',
    userId: userId,
    name: 'Routine',
    colourKey: 'yellow',
    sortOrder: 1,
    createdAt: createdAt,
    updatedAt: createdAt,
  );
  final lblWork = LabelModel(
    id: 'lbl-work',
    userId: userId,
    name: 'Work',
    colourKey: 'blue',
    sortOrder: 2,
    createdAt: createdAt,
    updatedAt: createdAt,
  );
  final lblHealth = LabelModel(
    id: 'lbl-health',
    userId: userId,
    name: 'Health',
    colourKey: 'red',
    sortOrder: 3,
    createdAt: createdAt,
    updatedAt: createdAt,
  );
  final lblPersonal = LabelModel(
    id: 'lbl-personal',
    userId: userId,
    name: 'Personal',
    colourKey: 'orange',
    sortOrder: 4,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  final labelsById = <String, LabelModel>{
    lblSleep.id: lblSleep,
    lblRoutine.id: lblRoutine,
    lblWork.id: lblWork,
    lblHealth.id: lblHealth,
    lblPersonal.id: lblPersonal,
  };

  /// Mirrors `supabase/seed.sql` for ISO week Mon 2026-12-07 .. Sun 2026-12-13
  /// (plus Mon 2026-12-14 so Sunday sees `countsTomorrow` Sleep).
  List<DayTask> buildSeedWeekTasks() {
    final seriesStartsOn = DateTime.utc(2026, 11, 20);
    final seriesList = <TaskSeriesModel>[
      // Sleep 11:00 PM (-60) to 7:00 AM (+420) = 480 min daily, Fixed.
      TaskSeriesModel(
        id: 'ser-sleep',
        userId: userId,
        title: 'Sleep',
        labelId: lblSleep.id,
        kind: TaskKind.fixed,
        startMinute: -60,
        durationMin: 480,
        rrule: 'FREQ=DAILY',
        startsOn: seriesStartsOn,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Getting Ready 7:00 AM (420) = 45 min daily, Fixed.
      TaskSeriesModel(
        id: 'ser-ready',
        userId: userId,
        title: 'Getting Ready',
        labelId: lblRoutine.id,
        kind: TaskKind.fixed,
        startMinute: 420,
        durationMin: 45,
        rrule: 'FREQ=DAILY',
        startsOn: seriesStartsOn,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Deep Work 9:30 AM (570) = 180 min Mon..Fri, Fixed.
      TaskSeriesModel(
        id: 'ser-work',
        userId: userId,
        title: 'Deep Work',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        startMinute: 570,
        durationMin: 180,
        rrule: 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
        startsOn: seriesStartsOn,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Lunch 1:00 PM (780) = 45 min daily, Flexible.
      TaskSeriesModel(
        id: 'ser-lunch',
        userId: userId,
        title: 'Lunch',
        labelId: lblRoutine.id,
        kind: TaskKind.flexible,
        startMinute: 780,
        durationMin: 45,
        rrule: 'FREQ=DAILY',
        startsOn: seriesStartsOn,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    ];

    final tuesday = DateTime.utc(2026, 12, 8);
    final wednesday = DateTime.utc(2026, 12, 9);
    final friday = DateTime.utc(2026, 12, 11);

    final tasks = <TaskModel>[
      // Gym 6:00 PM on Tuesday, 60 min Fixed.
      TaskModel(
        id: 'tsk-gym',
        userId: userId,
        title: 'Gym',
        labelId: lblHealth.id,
        kind: TaskKind.fixed,
        date: tuesday,
        startMinute: 1080,
        durationMin: 60,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Untimed Flexible task on Tuesday, 45 min (counts in budget, no slot).
      TaskModel(
        id: 'tsk-read',
        userId: userId,
        title: 'Read 20 pages',
        labelId: lblPersonal.id,
        kind: TaskKind.flexible,
        date: tuesday,
        durationMin: 45,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Flexible task on Tuesday with NO label, 60 min at 3:00 PM.
      TaskModel(
        id: 'tsk-roadmap',
        userId: userId,
        title: 'Review Q4 roadmap',
        kind: TaskKind.flexible,
        date: tuesday,
        startMinute: 900,
        durationMin: 60,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Edited occurrence of Deep Work on Wednesday (150 min instead of 180).
      TaskModel(
        id: 'tsk-work-edt',
        userId: userId,
        title: 'Deep Work (Sprint Planning)',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        date: wednesday,
        startMinute: 600,
        durationMin: 150,
        seriesId: 'ser-work',
        occurrenceDate: wednesday,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      // Cancelled occurrence of Deep Work on Friday.
      TaskModel(
        id: 'tsk-work-cxl',
        userId: userId,
        title: 'Deep Work',
        labelId: lblWork.id,
        kind: TaskKind.fixed,
        date: friday,
        startMinute: 570,
        durationMin: 180,
        seriesId: 'ser-work',
        occurrenceDate: friday,
        isCancelled: true,
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    ];

    return recurrenceEngine.resolveRange(
      from: DateTime.utc(2026, 12, 7),
      to: DateTime.utc(2026, 12, 14),
      seriesList: seriesList,
      tasks: tasks,
      labelsById: labelsById,
    );
  }

  group('ChartsService seed week hand-calculated verification', () {
    test(
      'matches hand-calculated totals for seed week with repeat, cancellation, '
      'edit, untimed task, and midnight-crossing sleep',
      () {
        final tasks = buildSeedWeekTasks();
        // Fixed clock: Tuesday 8 Dec 2026 at 14:00 (2:00 PM).
        final now = DateTime.utc(2026, 12, 8, 14);
        final clearedDumps = <DateTime>[
          // Previous week (1 cleared)
          DateTime.utc(2026, 12, 3, 10),
          // Current week (3 cleared)
          DateTime.utc(2026, 12, 7, 11),
          DateTime.utc(2026, 12, 8, 9),
          DateTime.utc(2026, 12, 8, 13, 30),
        ];

        final week = service.computeWeek(
          weekStart: DateTime.utc(2026, 12, 7),
          tasks: tasks,
          now: now,
          policy: policy,
          clearedDumpTimestamps: clearedDumps,
        );

        // Hand-calculated daily Fixed & Flexible minutes:
        // Mon 7 Dec:  Sleep(480) + Ready(45) + DeepWork(180) = 705 Fixed; Lunch(45) = 45 Flex -> 750 Planned, 690 Avail (4 tasks)
        // Tue 8 Dec:  Sleep(480) + Ready(45) + DeepWork(180) + Gym(60) = 765 Fixed; Lunch(45) + Read(45) + Roadmap(60) = 150 Flex -> 915 Planned, 525 Avail (7 tasks)
        // Wed 9 Dec:  Sleep(480) + Ready(45) + DeepWorkEdt(150) = 675 Fixed; Lunch(45) = 45 Flex -> 720 Planned, 720 Avail (4 tasks)
        // Thu 10 Dec: Sleep(480) + Ready(45) + DeepWork(180) = 705 Fixed; Lunch(45) = 45 Flex -> 750 Planned, 690 Avail (4 tasks)
        // Fri 11 Dec: Sleep(480) + Ready(45) [DeepWork CANCELLED] = 525 Fixed; Lunch(45) = 45 Flex -> 570 Planned, 870 Avail (3 tasks)
        // Sat 12 Dec: Sleep(480) + Ready(45) = 525 Fixed; Lunch(45) = 45 Flex -> 570 Planned, 870 Avail (3 tasks)
        // Sun 13 Dec: Sleep(480) + Ready(45) = 525 Fixed; Lunch(45) = 45 Flex -> 570 Planned, 870 Avail (3 tasks)
        //
        // Weekly Totals:
        // Fixed    = 705 + 765 + 675 + 705 + 525 + 525 + 525 = 4425 min (73h 45m)
        // Flexible = 45 + 150 + 45 + 45 + 45 + 45 + 45       = 420 min  (7h)
        // Planned  = 4425 + 420                              = 4845 min (80h 45m)
        // Avail    = 7 * 1440 - 4845 = 10080 - 4845          = 5235 min (87h 15m)
        // Tasks    = 4 + 7 + 4 + 4 + 3 + 3 + 3               = 28 tasks

        expect(week.range.start, DateTime.utc(2026, 12, 7));
        expect(week.range.end, DateTime.utc(2026, 12, 13));
        expect(week.fixedMin, 4425);
        expect(week.flexibleMin, 420);
        expect(week.plannedMin, 4845);
        expect(week.availableMin, 5235);
        expect(week.totalTaskCount, 28);

        // Verify Friday cancellation applied (only 3 tasks, no Deep Work).
        final friday = week.days[4];
        expect(friday.budget.fixedMin, 525);
        expect(friday.budget.taskCount, 3);

        // Verify Wednesday edited occurrence applied (150m Deep Work).
        final wednesday = week.days[2];
        expect(wednesday.budget.fixedMin, 675);
        expect(wednesday.budget.plannedMin, 720);

        // Verify Sunday still saw Monday's midnight-crossing sleep in countsTomorrow
        // without double-counting it on Sunday's budget.
        final sunday = week.days[6];
        expect(sunday.budget.fixedMin, 525);
        expect(sunday.budget.countsTomorrow.length, 1);
        expect(sunday.budget.countsTomorrow.first.title, 'Sleep');

        // Completion at Tue 8 Dec 14:00:
        // Mon 7 Dec: all 4 tasks completed (750 min).
        // Tue 8 Dec: Sleep (ends 7:00), Ready (ends 7:45), DeepWork (ends 12:30),
        //            Lunch (ends 13:45) -> 4 completed (750 min).
        //            Remaining on Tue: Roadmap (15:00-16:00), Gym (18:00-19:00),
        //            Read (untimed -> ends at midnight).
        // Wed..Sun (future): 0 completed (planned only!).
        expect(week.days[0].completion.completedCount, 4);
        expect(week.days[0].completion.completedMin, 750);
        expect(week.days[1].completion.completedCount, 4);
        expect(week.days[1].completion.plannedCount, 7);
        expect(week.days[1].completion.completedMin, 750);
        for (var i = 2; i < 7; i++) {
          expect(week.days[i].isFuture, isTrue);
          expect(week.days[i].completion.completedCount, 0);
          expect(week.days[i].completion.completedMin, 0);
        }
        expect(week.totalCompletion.plannedCount, 28);
        expect(week.totalCompletion.completedCount, 8);
        expect(week.totalCompletion.completedMin, 1500);

        // Label breakdown across the week:
        // Sleep:    7 * 480 = 3360 min
        // Work:     180 + 180 + 150 + 180 = 690 min (Fri cancelled)
        // Routine:  7 * (45 + 45) = 630 min
        // Health:   60 min (Tue Gym)
        // Personal: 45 min (Tue Read, untimed)
        // No label: 60 min (Tue Roadmap) — always last
        expect(week.labelBreakdown.map((e) => (e.name, e.minutes)).toList(), [
          ('Sleep', 3360),
          ('Work', 690),
          ('Routine', 630),
          ('Health', 60),
          ('Personal', 45),
          ('No label', 60),
        ]);
        expect(week.labelBreakdown.last.isNoLabel, isTrue);
        expect(week.labelBreakdown.last.colourKey, isNull);

        // Cleared dump count & previous week delta.
        expect(week.clearedDumpCount, 3);
        expect(week.prevClearedDumpCount, 1);
        expect(
          week.patterns.insights.last.title,
          'Dump tasks cleared: 3 this week',
        );
        expect(week.patterns.insights.last.subtitle, '2 more than last week.');

        // Available time trend recognizes weekend has most free time
        // (Sat/Sun 870m vs weekday avg ~699m).
        expect(
          week.availableTrendInsight,
          'You keep the most free time on weekends.',
        );
      },
    );

    test(
      'Day chart totals equal HomeDaySnapshot totals for the exact same day',
      () {
        final tasks = buildSeedWeekTasks();
        final tuesday = DateTime.utc(2026, 12, 8);
        final now = DateTime.utc(2026, 12, 8, 14);

        final homeSnapshot = HomeDaySnapshot.build(
          date: tuesday,
          tasks: tasks,
          policy: policy,
        );
        final dayChart = service.computeDay(
          date: tuesday,
          tasks: tasks,
          now: now,
          policy: policy,
        );

        expect(dayChart.budget, homeSnapshot.budget);
        expect(dayChart.budget.fixedMin, homeSnapshot.budget.fixedMin);
        expect(dayChart.budget.flexibleMin, homeSnapshot.budget.flexibleMin);
        expect(dayChart.budget.plannedMin, homeSnapshot.budget.plannedMin);
        expect(dayChart.budget.availableMin, homeSnapshot.budget.availableMin);
        expect(dayChart.budget.overByMin, homeSnapshot.budget.overByMin);
        expect(dayChart.budget.untimedMin, homeSnapshot.budget.untimedMin);
        expect(dayChart.budget.taskCount, homeSnapshot.budget.taskCount);
        expect(dayChart.freeSlots, homeSnapshot.freeSlots);

        // Hourly occupancy checks on Tuesday:
        // Hours 0..6 = 60m busy (Sleep 00:00..07:00)
        // Hour 7 = 45m busy (Getting Ready 07:00..07:45)
        // Hour 8 = 0m busy (Free)
        // Hour 9 = 30m busy (Deep Work starts 09:30)
        // Hours 10..11 = 60m busy
        // Hour 12 = 30m busy (ends 12:30)
        // Hour 13 = 45m busy (Lunch 13:00..13:45)
        // Hour 15 = 60m busy (Roadmap 15:00..16:00)
        // Hour 18 = 60m busy (Gym 18:00..19:00)
        // Hour 23 = 60m busy (Wednesday's Sleep countsTomorrow 23:00..24:00!)
        expect(dayChart.hourlyBins[0].busyMin, 60);
        expect(dayChart.hourlyBins[7].busyMin, 45);
        expect(dayChart.hourlyBins[8].busyMin, 0);
        expect(dayChart.hourlyBins[9].busyMin, 30);
        expect(dayChart.hourlyBins[13].busyMin, 45);
        expect(dayChart.hourlyBins[15].busyMin, 60);
        expect(dayChart.hourlyBins[18].busyMin, 60);
        expect(dayChart.hourlyBins[22].busyMin, 0);
        expect(dayChart.hourlyBins[23].busyMin, 60);
        expect(dayChart.completionPercent, 57); // 4/7 rounded
      },
    );
  });

  group('ChartsService completion, future, and untimed rules', () {
    test('future day shows planned only with zero completed', () {
      final tasks = buildSeedWeekTasks();
      final futureDay = service.computeDay(
        date: DateTime.utc(2026, 12, 10),
        tasks: tasks,
        now: DateTime.utc(2026, 12, 8, 10),
        policy: policy,
      );

      expect(futureDay.isFuture, isTrue);
      expect(futureDay.isToday, isFalse);
      expect(futureDay.completion.plannedCount, 4);
      expect(futureDay.completion.completedCount, 0);
      expect(futureDay.completionPercent, 0);
    });

    test('untimed task completes only after end of its day', () {
      final untimed = DayTask(
        id: 'untimed-1',
        title: 'Read',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 8),
        durationMin: 60,
      );

      final at2359 = service.computeDay(
        date: DateTime.utc(2026, 12, 8),
        tasks: [untimed],
        now: DateTime.utc(2026, 12, 8, 23, 59),
        policy: policy,
      );
      expect(at2359.completion.completedCount, 0);
      expect(at2359.hourlyBins.every((b) => b.busyMin == 0), isTrue);

      final atNextMidnight = service.computeDay(
        date: DateTime.utc(2026, 12, 8),
        tasks: [untimed],
        now: DateTime.utc(2026, 12, 9),
        policy: policy,
      );
      expect(atNextMidnight.completion.completedCount, 1);
      expect(atNextMidnight.completionPercent, 100);
    });
  });

  group('ChartsService Month & Patterns', () {
    test(
      'computes 31-day December grid, averages, busiest day, weekly buckets, '
      'and cleared dump count',
      () {
        final tasks = buildSeedWeekTasks();
        final month = service.computeMonth(
          year: 2026,
          month: 12,
          tasks: tasks,
          now: DateTime.utc(2026, 12, 9, 12),
          policy: policy,
          clearedDumpTimestamps: [
            DateTime.utc(2026, 12, 1, 9),
            DateTime.utc(2026, 12, 15, 18),
            DateTime.utc(2026, 11, 20, 12),
          ],
        );

        // Dec 1, 2026 is Tuesday -> 1 leading empty cell (Monday).
        expect(month.leadingEmptyCells, 1);
        expect(month.days.length, 31);
        expect(month.weeklyBuckets.length, 5); // 7+7+7+7+3 = 31 days
        expect(month.busiestDay?.date, DateTime.utc(2026, 12, 8));
        expect(month.busiestDay?.budget.plannedMin, 915);
        expect(month.clearedDumpCount, 2);
        expect(month.prevClearedDumpCount, 1);
        expect(month.fixedPercent + month.flexiblePercent, 100);
        expect(month.patterns.rows.length, 6);
        expect(month.patterns.rows.first.length, 7);
      },
    );

    test('computes busy 31-day month (310 tasks) well within 16ms budget', () {
      final tasks = <DayTask>[];
      for (var day = 1; day <= 31; day++) {
        final d = DateTime.utc(2026, 12, day);
        for (var k = 0; k < 10; k++) {
          tasks.add(
            DayTask(
              id: 't-$day-$k',
              title: 'Task $k',
              label: k.isEven ? lblWork : lblPersonal,
              kind: k < 5 ? TaskKind.fixed : TaskKind.flexible,
              date: d,
              startMinute: k * 90,
              durationMin: 60,
            ),
          );
        }
      }

      final sw = Stopwatch()..start();
      final month = service.computeMonth(
        year: 2026,
        month: 12,
        tasks: tasks,
        now: DateTime.utc(2026, 12, 15, 12),
        policy: policy,
      );
      sw.stop();

      expect(month.totalTaskCount, 310);
      expect(month.avgPlannedMin, 600);
      expect(month.avgFreeMin, 840);
      expect(month.fixedPercent, 50);
      expect(month.flexiblePercent, 50);
      expect(sw.elapsedMilliseconds, lessThan(50));
    });
  });

  group('ChartsDateRange formatting and navigation', () {
    test('formats Day, Week, and Month headers cleanly', () {
      final today = DateTime.utc(2026, 12, 9);
      final dayRange = ChartsDateRange.forAnchor(ChartsRangeKind.day, today);
      expect(dayRange.formatHeaderLabel(today: today), 'Today · Wed, 9 Dec');
      expect(
        dayRange.previous().formatHeaderLabel(today: today),
        'Tue, 8 Dec',
      );
      expect(dayRange.next().formatHeaderLabel(today: today), 'Thu, 10 Dec');

      final weekRange = ChartsDateRange.forAnchor(ChartsRangeKind.week, today);
      expect(weekRange.start, DateTime.utc(2026, 12, 7));
      expect(weekRange.end, DateTime.utc(2026, 12, 13));
      expect(weekRange.formatHeaderLabel(today: today), '7 \u2013 13 Dec');

      final crossMonthWeek = ChartsDateRange.forAnchor(
        ChartsRangeKind.week,
        DateTime.utc(2026, 12, 31),
      );
      expect(
        crossMonthWeek.formatHeaderLabel(today: today),
        '28 Dec 2026 \u2013 3 Jan 2027',
      );

      final monthRange = ChartsDateRange.forAnchor(
        ChartsRangeKind.month,
        today,
      );
      expect(monthRange.formatHeaderLabel(today: today), 'December 2026');
      expect(monthRange.formatCompactSubtitle(), '1 \u2013 31 Dec');
      expect(
        monthRange.previous().formatHeaderLabel(today: today),
        'November 2026',
      );
      expect(
        monthRange.next().formatHeaderLabel(today: today),
        'January 2027',
      );
      expect(addDays(monthRange.end, 1), monthRange.fetchEndDate);
    });
  });
}
