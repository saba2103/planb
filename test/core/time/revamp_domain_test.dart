import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
final _ts = DateTime.utc(2026, 12, 15, 10);

DayTask _task({
  required String id,
  required String title,
  required DateTime date,
  required int durationMin,
  TaskKind kind = TaskKind.flexible,
  int? startMinute,
  String? seriesId,
  DateTime? occurrenceDate,
  bool isException = false,
}) {
  return DayTask(
    id: id,
    title: title,
    kind: kind,
    date: date,
    startMinute: startMinute,
    durationMin: durationMin,
    seriesId: seriesId,
    occurrenceDate: occurrenceDate,
    isException: isException,
  );
}

TaskCheckinModel _checkin({
  required String id,
  required CheckinOutcome outcome,
  String? taskId,
  String? seriesId,
  DateTime? occurrenceDate,
  int? actualDurationMin,
  DateTime? updatedAt,
  DateTime? deletedAt,
}) {
  return TaskCheckinModel(
    id: id,
    userId: _userId,
    taskId: taskId,
    seriesId: seriesId,
    occurrenceDate: occurrenceDate,
    outcome: outcome,
    actualDurationMin: actualDurationMin,
    createdAt: updatedAt ?? _ts,
    updatedAt: updatedAt ?? _ts,
    deletedAt: deletedAt,
  );
}

DumpTaskModel _dump({
  required String id,
  required String title,
  DateTime? clearedAt,
  DateTime? deletedAt,
}) {
  return DumpTaskModel(
    id: id,
    userId: _userId,
    title: title,
    clearedAt: clearedAt,
    deletedAt: deletedAt,
    createdAt: _ts,
    updatedAt: _ts,
  );
}

void main() {
  group('Completion stats & skipped-task completion rule', () {
    test('skipped task does not count as completed while no check-in, '
        'as_planned, and ran_over do (single, series, untimed, midnight)', () {
      final day = DateTime.utc(2026, 12, 15);
      final yesterday = DateTime.utc(2026, 12, 14);
      const gymSeries = 'series-gym';
      const sleepSeries = 'series-sleep';

      final sleep = _task(
        id: DayTask.virtualOccurrenceId(sleepSeries, day),
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: day,
        startMinute: -60, // 11 PM yesterday -> 7 AM today
        durationMin: 480,
        seriesId: sleepSeries,
        occurrenceDate: day,
      );
      final gym = _task(
        id: DayTask.virtualOccurrenceId(gymSeries, day),
        title: 'Gym',
        date: day,
        startMinute: 480, // 8 AM - 9 AM
        durationMin: 60,
        seriesId: gymSeries,
        occurrenceDate: day,
      );
      final walk = _task(
        id: 'task-walk',
        title: 'Walk',
        date: day,
        startMinute: 600, // 10 AM - 10:30 AM
        durationMin: 30,
      );
      final journal = _task(
        id: 'task-journal',
        title: 'Journal',
        date: day,
        startMinute: 720, // 12 PM - 12:30 PM
        durationMin: 30,
      );
      final eveningCall = _task(
        id: 'task-evening',
        title: 'Evening call',
        date: day,
        startMinute: 1140, // 7 PM - 8 PM (upcoming at 3 PM)
        durationMin: 60,
      );
      final untimedYesterday = _task(
        id: 'task-untimed-yest',
        title: 'Untimed yesterday',
        date: yesterday,
        durationMin: 45,
      );

      final tasks = <DayTask>[
        untimedYesterday,
        sleep,
        gym,
        walk,
        journal,
        eveningCall,
      ];

      final checkins = <TaskCheckinModel>[
        _checkin(
          id: 'c-gym',
          seriesId: gymSeries,
          occurrenceDate: day,
          outcome: CheckinOutcome.ranOver,
          actualDurationMin: 80,
        ),
        _checkin(
          id: 'c-walk',
          taskId: 'task-walk',
          outcome: CheckinOutcome.skipped,
        ),
        _checkin(
          id: 'c-journal',
          taskId: 'task-journal',
          outcome: CheckinOutcome.asPlanned,
        ),
        // Soft-deleted skipped check-in must be ignored (counts as completed).
        _checkin(
          id: 'c-sleep-deleted',
          seriesId: sleepSeries,
          occurrenceDate: day,
          outcome: CheckinOutcome.skipped,
          deletedAt: _ts,
        ),
      ];

      // Evaluate at 3:00 PM on 2026-12-15 using a fake clock.
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 15));
      final index = CheckinIndex.fromCheckins(checkins);

      expect(
        isTaskCompletedAt(sleep, clock: clock, checkin: index.forTask(sleep)),
        isTrue,
      );
      expect(
        isTaskCompletedAt(gym, clock: clock, checkin: index.forTask(gym)),
        isTrue,
      );
      expect(
        isTaskCompletedAt(walk, clock: clock, checkin: index.forTask(walk)),
        isFalse,
      );
      expect(
        isTaskCompletedAt(
          journal,
          clock: clock,
          checkin: index.forTask(journal),
        ),
        isTrue,
      );
      expect(
        isTaskCompletedAt(
          eveningCall,
          clock: clock,
          checkin: index.forTask(eveningCall),
        ),
        isFalse,
      );

      // Midnight-crossing Sleep is NOT completed at 6:59 AM, completed at 7 AM.
      expect(isTaskCompleted(sleep, DateTime(2026, 12, 15, 6, 59)), isFalse);
      expect(isTaskCompleted(sleep, DateTime(2026, 12, 15, 7)), isTrue);
      expect(
        isTaskCompleted(
          sleep,
          DateTime(2026, 12, 15, 7),
          checkin: _checkin(
            id: 'c-sleep-skip',
            seriesId: sleepSeries,
            occurrenceDate: day,
            outcome: CheckinOutcome.skipped,
          ),
        ),
        isFalse,
      );

      final stats = computeCheckinCompletionStatsAt(
        tasks: tasks,
        checkins: checkins,
        clock: clock,
        from: yesterday,
        to: day,
      );

      // Ended tasks: untimedYesterday (no check-in), sleep (no active),
      // gym (ran_over), walk (skipped), journal (as_planned).
      // Upcoming: eveningCall.
      expect(stats.asPlannedCount, 1);
      expect(stats.ranOverCount, 1);
      expect(stats.skippedCount, 1);
      expect(stats.noCheckinCount, 2);
      expect(stats.upcomingCount, 1);
      expect(stats.completedCount, 4);
      expect(stats.endedCount, 5);
      expect(stats.totalCount, 6);
      expect(stats.ranOverPlannedMin, 60);
      expect(stats.ranOverActualMin, 80);
      expect(stats.totalOverrunMin, 20);
      expect(stats.skippedMin, 30);

      // ChartsService excludes skipped task from completedMin/completedCount
      // and exposes checkinStats on Day, Week, and Month views.
      const chartsService = ChartsService();
      final dayCharts = chartsService.computeDay(
        date: day,
        tasks: tasks,
        now: clock.now(),
        checkins: checkins,
      );
      // On day: sleep (480) + gym (60) + walk (30, skipped) + journal (30) +
      // eveningCall (60, upcoming) = 660 planned; completed = 480+60+30 = 570.
      expect(dayCharts.completion.plannedMin, 660);
      expect(dayCharts.completion.completedMin, 570);
      expect(dayCharts.completion.completedCount, 3);
      expect(dayCharts.checkinStats.asPlannedCount, 1);
      expect(dayCharts.checkinStats.ranOverCount, 1);
      expect(dayCharts.checkinStats.skippedCount, 1);
      expect(dayCharts.checkinStats.noCheckinCount, 1);
      expect(dayCharts.checkinStats.upcomingCount, 1);

      final weekCharts = chartsService.computeWeek(
        weekStart: DateTime.utc(2026, 12, 14),
        tasks: tasks,
        now: clock.now(),
        checkins: checkins,
      );
      expect(weekCharts.totalCompletion.completedCount, 4);
      expect(weekCharts.checkinStats.skippedCount, 1);

      final monthCharts = chartsService.computeMonth(
        year: 2026,
        month: 12,
        tasks: tasks,
        now: clock.now(),
        checkins: checkins,
      );
      expect(monthCharts.checkinStats.skippedCount, 1);
      expect(monthCharts.checkinStats.ranOverCount, 1);
      expect(
        chartsService
            .compute(
              range: ChartsDateRange.forAnchor(ChartsRangeKind.day, day),
              tasks: tasks,
              now: clock.now(),
              checkins: checkins,
            )
            .day!
            .checkinStats
            .skippedCount,
        1,
      );
    });
  });

  group('DurationHintCalculator', () {
    test('requires at least 3 non-skipped check-ins and >= 10 min diff', () {
      const gymSeries = 'series-gym';
      final day1 = DateTime.utc(2026, 12);
      final day2 = DateTime.utc(2026, 12, 3);
      final day3 = DateTime.utc(2026, 12, 5);
      final day4 = DateTime.utc(2026, 12, 7);

      final twoSamples = <DurationHintSample>[
        DurationHintSample(
          title: 'Gym',
          seriesId: gymSeries,
          occurrenceDate: day1,
          plannedDurationMin: 60,
          checkin: _checkin(
            id: 'c1',
            seriesId: gymSeries,
            occurrenceDate: day1,
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 80,
          ),
        ),
        DurationHintSample(
          title: 'Gym',
          seriesId: gymSeries,
          occurrenceDate: day2,
          plannedDurationMin: 60,
          checkin: _checkin(
            id: 'c2',
            seriesId: gymSeries,
            occurrenceDate: day2,
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 80,
          ),
        ),
        // Skipped sample does NOT count toward minimum 3.
        DurationHintSample(
          title: 'Gym',
          seriesId: gymSeries,
          occurrenceDate: day3,
          plannedDurationMin: 60,
          checkin: _checkin(
            id: 'c3-skip',
            seriesId: gymSeries,
            occurrenceDate: day3,
            outcome: CheckinOutcome.skipped,
          ),
        ),
      ];

      expect(
        DurationHintCalculator.compute(
          title: 'gym',
          plannedDurationMin: 60,
          samples: twoSamples,
        ),
        isNull,
      );

      // Adding a 3rd valid sample triggers the hint (case-insensitive title).
      final threeSamples = <DurationHintSample>[
        ...twoSamples,
        DurationHintSample(
          title: '  GYM ',
          seriesId: gymSeries,
          occurrenceDate: day4,
          plannedDurationMin: 60,
          checkin: _checkin(
            id: 'c4',
            seriesId: gymSeries,
            occurrenceDate: day4,
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 73,
          ),
        ),
      ];

      // Values [73, 80, 80] -> median 80, diff 20 >= 10.
      final hint = DurationHintCalculator.compute(
        title: 'gym',
        plannedDurationMin: 60,
        samples: threeSamples,
      );
      expect(hint, isNotNull);
      expect(hint!.typicalMin, 80);
      expect(hint.sampleCount, 3);
      expect(hint.ranOverCount, 3);
      expect(hint.runsLonger, isTrue);

      // Diff < 10 min (planned 75 vs typical 80 -> diff 5) suppresses hint.
      expect(
        DurationHintCalculator.compute(
          title: 'gym',
          plannedDurationMin: 75,
          samples: threeSamples,
        ),
        isNull,
      );
      // Diff == 10 min (planned 70 vs typical 80 -> diff 10) shows hint.
      expect(
        DurationHintCalculator.compute(
          title: 'gym',
          plannedDurationMin: 70,
          samples: threeSamples,
        )?.typicalMin,
        80,
      );
    });

    test(
      'uses median rounded to 5 from only the last 10 occurrences and matches '
      'by seriesId even when renamed',
      () {
        const seriesId = 'series-run';
        final samples = <DurationHintSample>[];
        // 5 older occurrences at 120 min (must be dropped when 10 newer exist).
        for (var i = 0; i < 5; i++) {
          final d = DateTime.utc(2026, 11, 1 + i);
          samples.add(
            DurationHintSample(
              title: 'Old name',
              seriesId: seriesId,
              occurrenceDate: d,
              plannedDurationMin: 60,
              checkin: _checkin(
                id: 'old-$i',
                seriesId: seriesId,
                occurrenceDate: d,
                outcome: CheckinOutcome.ranOver,
                actualDurationMin: 120,
              ),
            ),
          );
        }
        // 10 most recent: 5 at 72 min, 5 at 74 min -> median 73 -> 75.
        for (var i = 0; i < 10; i++) {
          final d = DateTime.utc(2026, 12, 1 + i);
          samples.add(
            DurationHintSample(
              title: 'Morning run',
              seriesId: seriesId,
              occurrenceDate: d,
              plannedDurationMin: 60,
              checkin: _checkin(
                id: 'new-$i',
                seriesId: seriesId,
                occurrenceDate: d,
                outcome: CheckinOutcome.ranOver,
                actualDurationMin: i < 5 ? 72 : 74,
              ),
            ),
          );
        }

        final hint = DurationHintCalculator.compute(
          title: 'Completely different title',
          seriesId: seriesId,
          plannedDurationMin: 60,
          samples: samples,
        );
        expect(hint, isNotNull);
        expect(hint!.sampleCount, 10);
        expect(hint.typicalMin, 75);
      },
    );

    test('computeFromTasks handles midnight-crossing series occurrences', () {
      const seriesId = 'series-night-study';
      final tasks = <DayTask>[];
      final checkins = <TaskCheckinModel>[];
      for (var i = 0; i < 4; i++) {
        final d = DateTime.utc(2026, 12, 10 + i);
        tasks.add(
          _task(
            id: DayTask.virtualOccurrenceId(seriesId, d),
            title: 'Night study',
            date: d,
            startMinute: -30, // 11:30 PM -> 12:30 AM
            durationMin: 60,
            seriesId: seriesId,
            occurrenceDate: d,
          ),
        );
        checkins.add(
          _checkin(
            id: 'c-night-$i',
            seriesId: seriesId,
            occurrenceDate: d,
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 90,
          ),
        );
      }

      final hint = DurationHintCalculator.computeFromTasks(
        title: 'night study',
        plannedDurationMin: 60,
        tasks: tasks,
        checkins: checkins,
      );
      expect(hint, isNotNull);
      expect(hint!.typicalMin, 90);
      expect(hint.sampleCount, 4);
    });
  });

  group('SlackCalculator', () {
    test('flags slack low strictly under 60m '
        'only when day has planned tasks', () {
      final today = DateTime.utc(2026, 12, 15);
      final tomorrow = DateTime.utc(2026, 12, 16);
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 8, 15));

      // Empty day -> never slack low.
      final empty = SlackCalculator.evaluate(
        tasks: const <DayTask>[],
        clock: clock,
      );
      expect(empty.hasPlannedTasks, isFalse);
      expect(empty.availableMin, 1440);
      expect(empty.isSlackLow, isFalse);
      expect(empty.shouldShowSlackNote, isFalse);

      // Exactly 60m available (23h planned) -> NOT under 60.
      final at60 = SlackCalculator.evaluate(
        tasks: <DayTask>[
          _task(
            id: 'sleep',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: today,
            startMinute: -60,
            durationMin: 480, // 8h
          ),
          _task(
            id: 'day',
            title: 'Day block',
            kind: TaskKind.fixed,
            date: today,
            startMinute: 420,
            durationMin: 900, // 15h
          ),
          // Tomorrow's midnight-crossing Sleep must NOT count against today.
          _task(
            id: 'sleep-tomorrow',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: tomorrow,
            startMinute: -60,
            durationMin: 480,
          ),
        ],
        clock: clock,
      );
      expect(at60.availableMin, 60);
      expect(at60.isSlackLow, isFalse);

      // 40m available (23h 20m planned including untimed task) -> slack low!
      final at40 = SlackCalculator.evaluate(
        tasks: <DayTask>[
          _task(
            id: 'sleep',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: today,
            startMinute: -60,
            durationMin: 480,
          ),
          _task(
            id: 'day',
            title: 'Day block',
            kind: TaskKind.fixed,
            date: today,
            startMinute: 420,
            durationMin: 900,
          ),
          _task(id: 'untimed', title: 'Read', date: today, durationMin: 20),
        ],
        clock: clock,
      );
      expect(at40.availableMin, 40);
      expect(at40.isSlackLow, isTrue);
      expect(at40.shouldShowSlackNote, isTrue);

      // Over 24h -> slack is low (0m) AND over budget (Over-by takes priority).
      final over = SlackCalculator.evaluate(
        tasks: <DayTask>[
          _task(
            id: 'all-day',
            title: 'Full day',
            date: today,
            durationMin: 1500,
          ),
        ],
        clock: clock,
      );
      expect(over.availableMin, 0);
      expect(over.isSlackLow, isTrue);
      expect(over.isOverBudget, isTrue);
      expect(over.shouldShowSlackNote, isFalse);
    });
  });

  group('DayPhaseCalculator', () {
    test("enters wind-down once today's last Fixed task ends and ignores "
        "tomorrow's midnight-crossing Fixed task", () {
      final today = DateTime.utc(2026, 12, 15);
      final tomorrow = DateTime.utc(2026, 12, 16);
      final tasks = <DayTask>[
        _task(
          id: 'sleep-today',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: today,
          startMinute: -60, // 11 PM -> 7 AM
          durationMin: 480,
        ),
        _task(
          id: 'dinner',
          title: 'Dinner',
          kind: TaskKind.fixed,
          date: today,
          startMinute: 1200, // 8 PM -> 9 PM (endMinute 1260)
          durationMin: 60,
        ),
        _task(
          id: 'late-flex',
          title: 'Chill',
          date: today,
          startMinute: 1290, // 9:30 PM -> 10:30 PM (Flexible)
          durationMin: 60,
        ),
        _task(
          id: 'sleep-tomorrow',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: tomorrow,
          startMinute: -60, // 11 PM tonight -> 7 AM tomorrow
          durationMin: 480,
        ),
      ];

      // 8:59 PM -> still active.
      final before = DayPhaseCalculator.evaluate(
        tasks: tasks,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 20, 59)),
      );
      expect(before.phase, DayPhase.active);
      expect(before.isWindDown, isFalse);
      expect(before.lastFixedEndMinute, 1260);

      // 9:00 PM -> wind-down!
      final exact = DayPhaseCalculator.evaluate(
        tasks: tasks,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 21)),
      );
      expect(exact.phase, DayPhase.windDown);
      expect(exact.isWindDown, isTrue);
      expect(exact.lastFixedTask?.id, 'dinner');

      // 9:35 PM -> still wind-down even though Chill (Flexible) is active
      // and tomorrow's Sleep starts at 11 PM.
      final late = DayPhaseCalculator.evaluate(
        tasks: tasks,
        clock: FixedClock(DateTime.utc(2026, 12, 15, 21, 35)),
      );
      expect(late.isWindDown, isTrue);

      // No Fixed tasks -> active.
      final flexOnly = DayPhaseCalculator.evaluate(
        tasks: <DayTask>[tasks[2]],
        clock: FixedClock(DateTime.utc(2026, 12, 15, 23)),
      );
      expect(flexOnly.isWindDown, isFalse);
      expect(flexOnly.fixedTaskCount, 0);

      // Untimed Fixed task today -> stays active until midnight.
      final withUntimedFixed = DayPhaseCalculator.evaluate(
        tasks: <DayTask>[
          tasks[1],
          _task(
            id: 'fixed-anytime',
            title: 'Submit report',
            kind: TaskKind.fixed,
            date: today,
            durationMin: 60,
          ),
        ],
        clock: FixedClock(DateTime.utc(2026, 12, 15, 22)),
      );
      expect(withUntimedFixed.isWindDown, isFalse);
      expect(withUntimedFixed.hasUntimedFixedTask, isTrue);
    });

    group('leaves Sleep out (Q27, Q59)', () {
      final sunday = DateTime.utc(2026, 12, 20);
      DayTask sleep({String title = 'Sleep', bool flagged = true}) => _task(
        id: 'sleep',
        title: title,
        kind: TaskKind.fixed,
        date: sunday,
        startMinute: -60, // 11 PM -> 7 AM
        durationMin: 480,
      ).copyWith(isSleep: flagged);
      final work = _task(
        id: 'work',
        title: 'Work',
        kind: TaskKind.fixed,
        date: sunday,
        startMinute: 540, // 9 AM -> 6 PM
        durationMin: 540,
      );
      DayPhaseSnapshot at(
        List<DayTask> tasks,
        int hour, {
        bool flagInUse = true,
      }) => DayPhaseCalculator.evaluateAt(
        date: sunday,
        tasks: tasks,
        now: DateTime(2026, 12, 20, hour),
        sleepFlagInUse: flagInUse,
      );

      test('a Sleep-only day matches a day with no Fixed tasks', () {
        for (final hour in [7, 12, 22]) {
          final phase = at([sleep(title: 'Night rest')], hour);
          expect(phase, at(const [], hour), reason: '$hour:00');
          expect(phase.isWindDown, isFalse);
        }
      });

      test('a workday still winds down when Work ends', () {
        expect(at([sleep(), work], 7).isWindDown, isFalse);
        expect(at([sleep(), work], 17).isWindDown, isFalse);
        final evening = at([sleep(), work], 18);
        expect(evening.isWindDown, isTrue);
        expect(evening.lastFixedTask?.id, 'work');
        expect(evening.fixedTaskCount, 1);
      });

      test('an unflagged "Sleep" counts as sleep only for users without the '
          'flag', () {
        final legacy = [sleep(flagged: false)];
        expect(at(legacy, 12, flagInUse: false).isWindDown, isFalse);
        expect(at(legacy, 12).isWindDown, isTrue);
      });
    });
  });

  group('FreshStartCalculator', () {
    test('fires once per period on week_start (Monday/Sunday) and 1st of month', () async {
      final store = InMemoryFreshStartStore();

      // Monday 2026-12-14 -> first open true, second open false.
      final monClock = FixedClock(DateTime.utc(2026, 12, 14, 9));
      final firstMon = await FreshStartCalculator.checkAndConsume(
        clock: monClock,
        store: store,
      );
      expect(firstMon.shouldShow, isTrue);
      expect(firstMon.trigger, FreshStartTrigger.newWeek);

      final secondMon = await FreshStartCalculator.checkAndConsume(
        clock: monClock,
        store: store,
      );
      expect(secondMon.shouldShow, isFalse);

      // Tuesday 2026-12-15 -> false.
      final tue = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
        store: store,
      );
      expect(tue.shouldShow, isFalse);
      expect(tue.trigger, isNull);

      // Sunday 2026-12-20 with WeekStart.monday -> false.
      final sunMon = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2026, 12, 20, 9)),
        store: store,
      );
      expect(sunMon.shouldShow, isFalse);

      // Sunday 2026-12-20 with WeekStart.sunday -> true once!
      final sunSun1 = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2026, 12, 20, 9)),
        store: store,
        weekStart: WeekStart.sunday,
      );
      expect(sunSun1.shouldShow, isTrue);
      expect(sunSun1.trigger, FreshStartTrigger.newWeek);
      final sunSun2 = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2026, 12, 20, 18)),
        store: store,
        weekStart: WeekStart.sunday,
      );
      expect(sunSun2.shouldShow, isFalse);

      // Friday 2027-01-01 (1st of month) -> true once!
      final jan1First = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2027, 1, 1, 8)),
        store: store,
      );
      expect(jan1First.shouldShow, isTrue);
      expect(jan1First.trigger, FreshStartTrigger.newMonth);
      final jan1Second = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2027, 1, 1, 20)),
        store: store,
      );
      expect(jan1Second.shouldShow, isFalse);

      // Monday 2027-02-01 (BOTH Monday and 1st of month) -> fires once!
      final feb1First = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2027, 2, 1, 8)),
        store: store,
      );
      expect(feb1First.shouldShow, isTrue);
      expect(feb1First.trigger, FreshStartTrigger.newWeekAndMonth);
      expect(feb1First.activePeriodKeys, hasLength(2));
      final feb1Second = await FreshStartCalculator.checkAndConsume(
        clock: FixedClock(DateTime.utc(2027, 2, 1, 14)),
        store: store,
      );
      expect(feb1Second.shouldShow, isFalse);

      // Respects enabled = false (profiles.new_week_prompt_enabled).
      final disabled = FreshStartCalculator.evaluate(
        clock: FixedClock(DateTime.utc(2027, 2, 8, 8)),
        enabled: false,
      );
      expect(disabled.shouldShow, isFalse);

      // Timezone aware: 2026-12-20 19:00 UTC is 2026-12-21 00:30 IST (Monday!).
      final istMonday = FreshStartCalculator.evaluate(
        clock: FixedClock(DateTime.utc(2026, 12, 20, 19)),
        policy: const DayPolicy(timeZone: 'Asia/Kolkata'),
      );
      expect(istMonday.date, DateTime.utc(2026, 12, 21));
      expect(istMonday.shouldShow, isTrue);
      expect(istMonday.trigger, FreshStartTrigger.newWeek);
    });
  });

  group('DumpFit', () {
    test('matches timed waiting dump tasks into free blocks, lists untimed '
        'without counting them, and ignores cleared/deleted dump tasks', () {
      const block = FreeSlot(startMinute: 900, endMinute: 990); // 90 min
      final dumps = <DumpTaskModel>[
        _dump(id: 'd1', title: 'Quick email'), // 30m -> fits
        _dump(id: 'd2', title: 'Gym'), // 90m -> exact fit
        _dump(id: 'd3', title: 'Deep refactor'), // 120m -> too long
        _dump(id: 'd4', title: 'Untimed idea'), // null -> listed, not counted
        _dump(id: 'd5', title: 'Already scheduled', clearedAt: _ts),
        _dump(id: 'd6', title: 'Soft deleted', deletedAt: _ts),
      ];

      final durations = <String, int>{'d1': 30, 'd2': 90, 'd3': 120};

      final result = DumpFit.forFreeBlock(
        freeBlock: block,
        dumpTasks: dumps,
        durationResolver: (d) => durations[d.id],
      );

      expect(result.waitingCount, 4);
      expect(result.fittingCount, 2);
      expect(result.fittingTasks.map((m) => m.dumpTask.id), ['d1', 'd2']);
      expect(result.untimedTasks.map((d) => d.id), ['d4']);
      expect(result.tooLongTasks.map((m) => m.dumpTask.id), ['d3']);
      expect(result.listedTasks.map((d) => d.id), ['d1', 'd2', 'd4']);
    });

    test('uses FreeSlots.compute for day & date range (including midnight '
        'countsTomorrow spillover) and durationResolverFromHistory', () {
      final day = DateTime.utc(2026, 12, 15);
      final tomorrow = DateTime.utc(2026, 12, 16);

      // Busy 12 AM - 10 PM, and tomorrow's Sleep occupies 11 PM - 12 AM
      // -> single 60-minute free slot 10 PM - 11 PM (1320..1380).
      final dayTasks = <DayTask>[
        _task(
          id: 'busy',
          title: 'Busy block',
          kind: TaskKind.fixed,
          date: day,
          startMinute: 0,
          durationMin: 1320,
        ),
        _task(
          id: 'sleep-next',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: tomorrow,
          startMinute: -60,
          durationMin: 480,
        ),
      ];

      // History: Gym ran over to 80 min (3 check-ins -> typical 80m > 60m),
      // Review took 45 min once (<3 check-ins -> falls back to planned 45m).
      final historyTasks = <DayTask>[
        for (var i = 0; i < 3; i++)
          _task(
            id: 'hist-gym-$i',
            title: 'Gym',
            date: DateTime.utc(2026, 12, 1 + i),
            durationMin: 60,
          ),
        _task(
          id: 'hist-review',
          title: 'Review roadmap',
          date: DateTime.utc(2026, 12, 10),
          durationMin: 45,
        ),
      ];
      final historyCheckins = <TaskCheckinModel>[
        for (var i = 0; i < 3; i++)
          _checkin(
            id: 'hc-gym-$i',
            taskId: 'hist-gym-$i',
            occurrenceDate: DateTime.utc(2026, 12, 1 + i),
            outcome: CheckinOutcome.ranOver,
            actualDurationMin: 80,
          ),
      ];

      final resolver = DumpFit.durationResolverFromHistory(
        tasks: historyTasks,
        checkins: historyCheckins,
      );

      final dumps = <DumpTaskModel>[
        _dump(id: 'd-review', title: 'review roadmap'), // 45m -> fits 60m slot
        _dump(id: 'd-gym', title: 'gym'), // typical 80m -> too long for 60m
        _dump(id: 'd-new', title: 'Brand new idea'), // unknown -> untimed
      ];

      final dayFit = DumpFit.forDay(
        date: day,
        tasks: dayTasks,
        dumpTasks: dumps,
        durationResolver: resolver,
      );
      expect(dayFit.freeBlocks, const <FreeSlot>[
        FreeSlot(startMinute: 1320, endMinute: 1380),
      ]);
      expect(dayFit.largestFreeBlock?.durationMin, 60);
      expect(dayFit.fittingCount, 1);
      expect(dayFit.fittingTasks.single.dumpTask.id, 'd-review');
      expect(dayFit.tooLongTasks.single.dumpTask.id, 'd-gym');
      expect(dayFit.tooLongTasks.single.estimatedDurationMin, 80);
      expect(dayFit.untimedTasks.single.id, 'd-new');

      // Across a 2-day range (day + tomorrow which has large free blocks),
      // both Review (45m) and Gym (80m) fit!
      final rangeFit = DumpFit.forDateRange(
        from: day,
        to: tomorrow,
        tasks: dayTasks,
        dumpTasks: dumps,
        durationResolver: resolver,
      );
      expect(rangeFit.fittingCount, 2);
      expect(rangeFit.untimedTasks.single.id, 'd-new');
    });
  });
}
