import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/settings/data/label_model.dart';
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

final LabelModel _sleepLabel = _label('l-sleep', 'Sleep', 'green');
final LabelModel _fitLabel = _label('l-fit', 'Fitness', 'orange');

DayTask _sleep(DateTime date) => DayTask(
  id: 'ser_sleep_${formatIsoDate(date)}',
  title: 'Sleep',
  label: _sleepLabel,
  kind: TaskKind.fixed,
  date: date,
  startMinute: -60,
  durationMin: 480,
  seriesId: 'ser_sleep',
  occurrenceDate: date,
);

DayTask _gym(DateTime date, {int durationMin = 60, String id = 'ser_gym'}) =>
    DayTask(
      id: '${id}_${formatIsoDate(date)}',
      title: 'Gym',
      label: _fitLabel,
      kind: TaskKind.flexible,
      date: date,
      startMinute: 1080,
      durationMin: durationMin,
      seriesId: id,
      occurrenceDate: date,
    );

TaskCheckinModel _checkin(
  DateTime date,
  CheckinOutcome outcome, {
  int? actual,
  String seriesId = 'ser_gym',
}) => TaskCheckinModel(
  id: 'c_${formatIsoDate(date)}_$seriesId',
  userId: 'u1',
  seriesId: seriesId,
  occurrenceDate: date,
  outcome: outcome,
  actualDurationMin: actual,
  createdAt: _ts,
  updatedAt: _ts,
);

DateTime _d(int day) => DateTime.utc(2026, 12, day);

void main() {
  group('formatDecimalHours', () {
    test('formats whole and decimal hours', () {
      expect(formatDecimalHours(690), '11.5h');
      expect(formatDecimalHours(480), '8h');
      expect(formatDecimalHours(0), '0h');
      expect(formatDecimalHours(1440), '24h');
    });
  });

  group('Day radial', () {
    test('clamps midnight crossings, adds tomorrow evening, skips untimed', () {
      final today = _d(15);
      final radial = computeDayRadial(
        dayTasks: [
          _sleep(today),
          _gym(today),
          DayTask(
            id: 'read',
            title: 'Read',
            kind: TaskKind.flexible,
            date: today,
            durationMin: 45,
          ),
        ],
        tomorrowTasks: [_sleep(_d(16))],
        isToday: true,
        // Fake clock: 12:30 PM wall clock.
        now: DateTime.utc(2026, 12, 15, 12, 30),
      );

      expect(radial.slices, hasLength(3));
      final first = radial.slices.first;
      expect(first.startMinute, 0);
      expect(first.endMinute, 420);
      expect(first.timeRangeLabel, '11 PM – 7 AM');
      final evening = radial.slices.last;
      expect(evening.countsTomorrow, isTrue);
      expect(evening.startMinute, 1380);
      expect(evening.endMinute, 1440);
      expect(radial.untimedCount, 1);
      expect(radial.untimedMin, 45);
      expect(radial.nowMinute, 750);
      expect(radial.centreMin, 690);
      expect(formatDecimalHours(radial.centreMin), '11.5h');
      expect(radial.freeMin, 1440 - 420 - 60 - 60);
      expect(radial.sliceAt(1100)!.task.title, 'Gym');
      expect(radial.sliceAt(800), isNull);
    });

    test('past day shows planned time and no inner ring', () {
      final radial = computeDayRadial(
        dayTasks: [_sleep(_d(10)), _gym(_d(10))],
        tomorrowTasks: const [],
        isToday: false,
        now: DateTime.utc(2026, 12, 15, 9),
      );
      expect(radial.isToday, isFalse);
      expect(radial.nowMinute, isNull);
      expect(radial.centreMin, 540);
    });

    test('overlapping slices: the later one is picked', () {
      final day = _d(15);
      final radial = computeDayRadial(
        dayTasks: [
          DayTask(
            id: 'work',
            title: 'Work',
            kind: TaskKind.fixed,
            date: day,
            startMinute: 540,
            durationMin: 240,
          ),
          DayTask(
            id: 'call',
            title: 'Call',
            kind: TaskKind.flexible,
            date: day,
            startMinute: 600,
            durationMin: 30,
          ),
        ],
        tomorrowTasks: const [],
        isToday: false,
        now: DateTime.utc(2026, 12, 15),
      );
      expect(radial.sliceAt(610)!.task.title, 'Call');
      expect(radial.sliceAt(700)!.task.title, 'Work');
    });
  });

  group('Week intensity', () {
    test('3-hour rows by layer with midnight crossing and free time', () {
      final dates = [for (var i = 0; i < 7; i++) _d(14 + i)];
      final tasks = <DayTask>[
        for (var i = 0; i < 8; i++) _sleep(_d(14 + i)),
        _gym(_d(14)),
        // Flexible overlapping a Fixed block still counts as Flexible.
        DayTask(
          id: 'work',
          title: 'Work',
          kind: TaskKind.fixed,
          date: _d(15),
          startMinute: 540,
          durationMin: 180,
        ),
        DayTask(
          id: 'call',
          title: 'Call',
          kind: TaskKind.flexible,
          date: _d(15),
          startMinute: 600,
          durationMin: 60,
        ),
      ];
      final byDate = <DateTime, List<DayTask>>{};
      for (final t in tasks) {
        byDate.putIfAbsent(t.date, () => []).add(t);
      }
      final data = computeWeekIntensity(dates: dates, tasksByDate: byDate);

      // Mon 14: Sleep 0..420 Fixed; evening of Tue's Sleep 1380..1440.
      expect(data.value(IntensityLayer.fixed, 0, 0), 1.0);
      expect(data.value(IntensityLayer.fixed, 1, 0), 1.0);
      expect(data.value(IntensityLayer.fixed, 2, 0), closeTo(60 / 180, 1e-9));
      expect(data.value(IntensityLayer.fixed, 7, 0), closeTo(60 / 180, 1e-9));
      expect(
        data.value(IntensityLayer.flexible, 6, 0),
        closeTo(60 / 180, 1e-9),
      );
      expect(data.value(IntensityLayer.free, 6, 0), closeTo(120 / 180, 1e-9));
      expect(data.value(IntensityLayer.free, 0, 0), 0.0);
      // Tue 15: Work 9..12 Fixed, Call 10..11 Flexible on top.
      expect(data.value(IntensityLayer.fixed, 3, 1), 1.0);
      expect(
        data.value(IntensityLayer.flexible, 3, 1),
        closeTo(60 / 180, 1e-9),
      );
      expect(data.value(IntensityLayer.free, 3, 1), 0.0);
      // Totals and insights.
      expect(data.dayTotal(IntensityLayer.fixed, 0), 480);
      expect(data.dayTotal(IntensityLayer.free, 0), 1440 - 480 - 60);
      expect(
        data.insightFor(IntensityLayer.flexible),
        'Wednesday has almost no Flexible time.',
      );
      expect(
        data.insightFor(IntensityLayer.fixed),
        'Tuesday has the most Fixed time.',
      );
      expect(WeekIntensityData.rowLabel(0), '12 AM');
      expect(WeekIntensityData.rowLabel(7), '9 PM');
    });
  });

  group('Plan realism and weekly review (fake clock)', () {
    // Tue 15 Dec 2026, 2 PM. Viewed week: Mon 14 – Sun 20.
    final now = DateTime.utc(2026, 12, 15, 14);
    final tasks = <DayTask>[
      for (var day = 1; day <= 21; day++) _sleep(_d(day)),
      for (var day = 1; day <= 21; day++) _gym(_d(day)),
    ];
    final checkins = <TaskCheckinModel>[
      // Last week (7–13).
      _checkin(_d(7), CheckinOutcome.asPlanned),
      _checkin(_d(8), CheckinOutcome.ranOver, actual: 80),
      _checkin(_d(9), CheckinOutcome.skipped),
      // 10: no check-in (still counts as completed and kept).
      _checkin(_d(11), CheckinOutcome.ranOver, actual: 80),
      _checkin(_d(12), CheckinOutcome.ranOver, actual: 85),
      // 13: no check-in.
      // This week.
      _checkin(_d(14), CheckinOutcome.ranOver, actual: 80),
    ];
    final cleared = <DateTime>[
      DateTime.utc(2026, 12, 3, 10),
      DateTime.utc(2026, 12, 8, 10),
      DateTime.utc(2026, 12, 10, 10),
    ];

    WeekChartData compute() => const ChartsService().computeWeek(
      weekStart: _d(14),
      tasks: tasks,
      now: now,
      checkins: checkins,
      clearedDumpTimestamps: cleared,
    );

    test('this week: share as planned and the most over-running repeat', () {
      final week = compute();
      final realism = week.realism!;
      expect(realism.checkedCount, 1);
      expect(realism.asPlannedPercent, 0);
      final repeat = realism.overrunRepeat!;
      expect(repeat.seriesId, 'ser_gym');
      expect(repeat.headline, 'Gym ran over 1 of 1 time');
      expect(repeat.plannedMin, 60);
      // Median of [60, 80, 80, 80, 85] from history = 80.
      expect(repeat.typicalMin, 80);
      expect(repeat.detail, 'Usually 1h 20m, planned as 1h');
      // Today's Gym (6 PM) hasn't ended: not completed, not counted.
      expect(week.checkinStats.upcomingCount, greaterThan(0));
    });

    test('no typical length when history is thin', () {
      final realism = const ChartsService()
          .computeWeek(
            weekStart: _d(14),
            tasks: tasks,
            now: now,
            checkins: [_checkin(_d(14), CheckinOutcome.ranOver, actual: 90)],
          )
          .realism!;
      expect(realism.overrunRepeat!.typicalMin, isNull);
      expect(
        realism.overrunRepeat!.detail,
        'Not enough check-ins yet to suggest a new length.',
      );
    });

    test('weekly review of last week: three numbers, repeats, insights', () {
      final review = compute().weeklyReview!;
      expect(review.range.start, _d(7));
      // 7 × (8h Sleep + 1h Gym) = 63h.
      expect(review.plannedMin, 63 * 60);
      expect(review.dumpPlacedCount, 2);
      // Checked = as planned 1 + ran over 3 + skipped 1 = 5.
      expect(review.realism.checkedCount, 5);
      expect(review.asPlannedPercent, 20);
      // Last week's most over-running repeat uses history up to Sun 13.
      expect(review.realism.overrunRepeat!.ranOverCount, 3);
      expect(review.realism.overrunRepeat!.typicalMin, 80);

      // Only the Flexible repeat (Gym); Fixed Sleep is left out.
      expect(review.repeats, hasLength(1));
      final gym = review.repeats.single;
      expect(gym.kept, [true, true, false, true, true, true, true]);
      expect(gym.keptCount, 6);
      expect(gym.skippedCount, 1);
      expect(gym.subtitle, '6 of 7 · 1 miss forgiven');

      final dump = review.insights.singleWhere(
        (i) => i.kind == PatternInsightKind.dumpCleared,
      );
      expect(dump.title, 'Dump tasks cleared: 2 last week');
      expect(dump.subtitle, '1 more than the week before.');
    });

    test('skipped is not completed, no check-in still is', () {
      final review = compute();
      final prevStats = computeCheckinCompletionStats(
        tasks: tasks,
        now: now,
        checkins: checkins,
        from: _d(7),
        to: _d(13),
      );
      expect(prevStats.skippedCount, 1);
      expect(prevStats.noCheckinCount, 7 + 2); // 7 Sleep + 2 Gym.
      expect(prevStats.completedCount, 13);
      expect(review.weeklyReview!.repeats.single.subtitle, contains('6 of 7'));
    });

    test('repeat row with nothing skipped says all kept', () {
      final row = RepeatKeptRow(
        seriesId: 's',
        title: 'Read',
        kept: const [true, true, true],
      );
      expect(row.subtitle, '3 of 3 · all kept');
    });

    test('week range loads 12 weeks of history', () {
      final range = ChartsDateRange.forAnchor(ChartsRangeKind.week, _d(16));
      expect(range.fetchStartDate, _d(14).subtract(const Duration(days: 84)));
      final day = ChartsDateRange.forAnchor(ChartsRangeKind.day, _d(16));
      expect(day.fetchStartDate, _d(16));
    });
  });

  group('Performance', () {
    test('day, week and month compute in under 300 ms for 90 days', () {
      final start = DateTime.utc(2026, 9, 22);
      final tasks = <DayTask>[];
      final checkins = <TaskCheckinModel>[];
      for (var i = 0; i < 91; i++) {
        final date = addDays(start, i);
        tasks
          ..add(_sleep(date))
          ..add(_gym(date));
        for (var k = 0; k < 10; k++) {
          tasks.add(
            DayTask(
              id: 'b-$i-$k',
              title: 'Block $k',
              kind: k.isEven ? TaskKind.fixed : TaskKind.flexible,
              date: date,
              startMinute: 420 + k * 80,
              durationMin: 60,
            ),
          );
        }
        if (i.isEven) {
          checkins.add(
            _checkin(
              date,
              i % 4 == 0 ? CheckinOutcome.ranOver : CheckinOutcome.asPlanned,
              actual: 75,
            ),
          );
        }
      }
      final now = DateTime.utc(2026, 12, 21, 12);
      const service = ChartsService();
      final sw = Stopwatch()..start();
      for (final kind in ChartsRangeKind.values) {
        service.compute(
          range: ChartsDateRange.forAnchor(kind, _d(21)),
          tasks: tasks,
          now: now,
          checkins: checkins,
        );
      }
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(300));
    });
  });
}
