import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/calendar/domain/calendar_week_snapshot.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_filter.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';

const _user = 'u1';

class _SeqIds implements IdGenerator {
  int _n = 0;

  @override
  String nextId() => 'id-${++_n}';
}

void main() {
  final ts = DateTime.utc(2026, 12);

  DumpTaskModel dump(String id, String title, {int? durationMin}) =>
      DumpTaskModel(
        id: id,
        userId: _user,
        title: title,
        durationMin: durationMin,
        createdAt: ts,
        updatedAt: ts,
      );

  DayTask task(
    String id,
    String title,
    DateTime date, {
    int? start,
    int dur = 60,
    bool isSleep = false,
    TaskKind kind = TaskKind.fixed,
  }) => DayTask(
    id: id,
    title: title,
    kind: kind,
    date: date,
    startMinute: start,
    durationMin: dur,
    isSleep: isSleep,
  );

  TaskSeriesModel sleepSeries({String title = 'Sleep', bool isSleep = true}) =>
      TaskSeriesModel(
        id: 'sleep',
        userId: _user,
        title: title,
        kind: TaskKind.fixed,
        startMinute: -60,
        durationMin: 480,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12),
        isSleep: isSleep,
        createdAt: ts,
        updatedAt: ts,
      );

  group('DumpFit durations (Q38, Q28)', () {
    const slot = FreeSlot(startMinute: 15 * 60, endMinute: 16 * 60); // 1h
    // History guess: "Gym" took 45 min, "Paint" took 3h.
    final resolver = DumpFit.durationResolverFromHistory(
      tasks: [
        task('g', 'Gym', DateTime.utc(2026, 12, 10), start: 420, dur: 45),
        task('p', 'Paint', DateTime.utc(2026, 12, 11), start: 600, dur: 180),
      ],
    );

    test('stored duration wins over the history guess', () {
      final result = DumpFit.forFreeBlock(
        freeBlock: slot,
        // Stored 2h beats the 45m guess, so it no longer fits.
        dumpTasks: [dump('a', 'Gym', durationMin: 120)],
        durationResolver: resolver,
      );
      expect(result.fittingCount, 0);
      expect(result.tooLongTasks.single.estimatedDurationMin, 120);
    });

    test('stored short duration fits even if history says it is long', () {
      final result = DumpFit.forFreeBlock(
        freeBlock: slot,
        dumpTasks: [dump('a', 'Paint', durationMin: 30)],
        durationResolver: resolver,
      );
      expect(result.fittingTasks.single.estimatedDurationMin, 30);
    });

    test('falls back to the history guess when nothing is stored', () {
      final result = DumpFit.forFreeBlock(
        freeBlock: slot,
        dumpTasks: [dump('a', 'gym ')],
        durationResolver: resolver,
      );
      expect(result.fittingTasks.single.estimatedDurationMin, 45);
    });

    test('unknown when neither is available', () {
      final result = DumpFit.forFreeBlock(
        freeBlock: slot,
        dumpTasks: [dump('a', 'Call mom')],
        durationResolver: resolver,
      );
      expect(result.fittingCount, 0);
      expect(result.untimedTasks.single.id, 'a');
    });

    test('stored duration works without any resolver', () {
      expect(DumpFit.resolveDumpDuration(dump('a', 'X', durationMin: 25)), 25);
      expect(DumpFit.resolveDumpDuration(dump('a', 'X')), isNull);
    });
  });

  group('Dump duration capture and convert', () {
    test('withDuration sets and clears, other choices keep it', () {
      final hints = DumpCaptureHints.empty.withDuration(30);
      expect(hints.durationMin, 30);
      expect(hints.isEmpty, isFalse);
      expect(hints.withByWhen(DumpByWhen.thisWeek).durationMin, 30);
      expect(hints.withWhen(null).durationMin, 30);
      expect(hints.withDuration(null).isEmpty, isTrue);
      expect(DumpCaptureHints.empty.withDuration(0).durationMin, isNull);
    });

    test('convert link pre-fills the stored duration', () {
      final uri = Uri.parse(
        dumpToTaskLocation(dump('d1', 'Gym', durationMin: 45)),
      );
      expect(uri.path, '/task/new');
      expect(uri.queryParameters['fromDump'], 'd1');
      expect(uri.queryParameters['duration'], '45');
      final plain = Uri.parse(dumpToTaskLocation(dump('d2', 'Call')));
      expect(plain.queryParameters.containsKey('duration'), isFalse);
    });

    test('row subtitle shows the duration when set', () {
      expect(
        dumpRowSubtitle('Added on 12 Mar', dump('a', 'X', durationMin: 90)),
        'Added on 12 Mar · 1h 30m',
      );
      expect(
        dumpRowSubtitle('Added on 12 Mar', dump('a', 'X')),
        'Added on 12 Mar',
      );
    });
  });

  group('Sleep task detection (Q37)', () {
    final tue = DateTime.utc(2026, 12, 15);

    test('a renamed flagged sleep task is still the sleep task', () {
      final tasks = [
        task('rest', 'Rest', tue, start: -60, dur: 480, isSleep: true),
        task('nap', 'Sleep', tue, start: 840, dur: 30),
      ];
      expect(sleepTasks(tasks, flagInUse: true).map((t) => t.id), ['rest']);
      // The flag wins even before the in-use signal loads.
      expect(sleepTasks(tasks).map((t) => t.id), ['rest']);
      final prompts = eveningDumpPrompts(tasks, flagInUse: true);
      expect(prompts.single.sleepStart, DateTime(2026, 12, 14, 23));
      expect(prompts.single.fireAt, DateTime(2026, 12, 14, 22, 30));
    });

    test('falls back to the title or label for users onboarded earlier', () {
      final tasks = [
        task('s', ' sleep ', tue, start: -60, dur: 480),
        task('w', 'Work', tue, start: 540, dur: 480),
      ];
      expect(sleepTasks(tasks).map((t) => t.id), ['s']);
      expect(eveningDumpPrompts(tasks), hasLength(1));
    });

    test('after the flagged task is deleted there is no sleep task', () {
      final tasks = [task('s', 'Sleep', tue, start: -60, dur: 480)];
      expect(sleepTasks(tasks, flagInUse: true), isEmpty);
      expect(eveningDumpPrompts(tasks, flagInUse: true), isEmpty);
    });

    test('series occurrences and their edited exceptions keep the flag', () {
      final series = sleepSeries(title: 'Rest');
      final moved = TaskModel(
        id: 'exc',
        userId: _user,
        title: 'Late night',
        kind: TaskKind.fixed,
        date: tue,
        startMinute: -30,
        durationMin: 450,
        seriesId: 'sleep',
        occurrenceDate: tue,
        createdAt: ts,
        updatedAt: ts,
      );
      final resolved = const RruleRecurrenceEngine().resolveRange(
        from: DateTime.utc(2026, 12, 14),
        to: tue,
        seriesList: [series],
        tasks: [moved],
      );
      expect(resolved, hasLength(2));
      expect(resolved.every((t) => t.isSleep), isTrue);
    });

    test('renaming or retiming "this and following" keeps the flag', () {
      final plan = SeriesEditor.planEdit(
        series: sleepSeries(),
        occurrenceDate: DateTime.utc(2026, 12, 15),
        scope: SeriesEditScope.thisAndFollowing,
        changes: const SeriesTaskChanges(
          title: 'Rest',
          kind: TaskKind.fixed,
          durationMin: 420,
          startMinute: -30,
        ),
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
        idGenerator: _SeqIds(),
      );
      expect(plan.seriesToInsert.single.isSleep, isTrue);
      expect(plan.seriesToInsert.single.title, 'Rest');
      expect(plan.seriesToUpdate.single.isSleep, isTrue);
    });

    test('editing one occurrence writes the flag on the exception row', () {
      final plan = SeriesEditor.planEdit(
        series: sleepSeries(),
        occurrenceDate: DateTime.utc(2026, 12, 15),
        scope: SeriesEditScope.thisTask,
        changes: const SeriesTaskChanges(
          title: 'Early night',
          kind: TaskKind.fixed,
          durationMin: 540,
          startMinute: -120,
        ),
        clock: FixedClock(DateTime.utc(2026, 12, 15, 9)),
        idGenerator: _SeqIds(),
      );
      expect(plan.tasksToInsert.single.isSleep, isTrue);
    });
  });

  group('Week ranges (Q53, Q48)', () {
    test('Monday and Sunday starts across month and year edges', () {
      // Thu 1 Jan 2026.
      final newYear = DateTime.utc(2026);
      expect(WeekStart.monday.startOfWeek(newYear), DateTime.utc(2025, 12, 29));
      expect(WeekStart.sunday.startOfWeek(newYear), DateTime.utc(2025, 12, 28));
      expect(WeekStart.sunday.endOfWeek(newYear), DateTime.utc(2026, 1, 3));
      // Sun 1 Mar 2026: a Sunday week starts that day, a Monday week in Feb.
      final march = DateTime.utc(2026, 3);
      expect(WeekStart.sunday.startOfWeek(march), march);
      expect(WeekStart.monday.startOfWeek(march), DateTime.utc(2026, 2, 23));
      expect(WeekStart.monday.endOfWeek(march), march);
      // Sat 31 Oct 2026 stays in its Sunday week (25–31 Oct).
      expect(
        WeekStart.sunday.startOfWeek(DateTime.utc(2026, 10, 31)),
        DateTime.utc(2026, 10, 25),
      );
    });

    test('Calendar week snapshot starts on the chosen day', () {
      final wed = DateTime.utc(2026, 12, 16);
      expect(calendarWeekStart(wed), DateTime.utc(2026, 12, 14));
      expect(
        calendarWeekStart(wed, WeekStart.sunday),
        DateTime.utc(2026, 12, 13),
      );
      final week = CalendarWeekSnapshot.build(
        anchorDate: wed,
        tasks: const [],
        weekStart: WeekStart.sunday,
      );
      expect(week.firstDay, DateTime.utc(2026, 12, 13));
      expect(week.days.first.date.weekday, DateTime.sunday);
      expect(week.days.last.date, DateTime.utc(2026, 12, 19));
      expect(formatCalendarWeekRange(week.firstDay), '13 – 19 December 2026');
    });

    test('Charts week range follows the setting at a month edge', () {
      final range = ChartsDateRange.forAnchor(
        ChartsRangeKind.week,
        DateTime.utc(2026, 12, 2), // Wednesday
        weekStart: WeekStart.sunday,
      );
      expect(range.start, DateTime.utc(2026, 11, 29));
      expect(range.end, DateTime.utc(2026, 12, 5));
      expect(range.previous().start, DateTime.utc(2026, 11, 22));
    });

    test('Patterns columns start on the week start', () {
      const service = ChartsService();
      final now = DateTime.utc(2026, 12, 31, 12);
      final monday = service.computeMonth(
        year: 2026,
        month: 12,
        tasks: const [],
        now: now,
      );
      final sunday = service.computeMonth(
        year: 2026,
        month: 12,
        tasks: const [],
        now: now,
        weekStart: WeekStart.sunday,
      );
      List<int> cols(MonthChartData m) => [
        for (final c in m.patterns.rows.first) c.weekday,
      ];
      expect(cols(monday), [1, 2, 3, 4, 5, 6, 7]);
      expect(cols(sunday), [7, 1, 2, 3, 4, 5, 6]);
      // 1 Dec 2026 is a Tuesday.
      expect(monday.leadingEmptyCells, 1);
      expect(sunday.leadingEmptyCells, 2);
      expect(sunday.firstWeekday, DateTime.sunday);
    });

    test('Week patterns start on the range start (Sunday)', () {
      final week = const ChartsService().computeWeek(
        weekStart: DateTime.utc(2026, 12, 13),
        tasks: const [],
        now: DateTime.utc(2026, 12, 15, 12),
        includeReview: false,
      );
      expect(week.patterns.rows.first.first.weekday, DateTime.sunday);
    });

    test('Todo "This week" counts the Sunday week', () {
      final tue = DateTime.utc(2026, 12, 15);
      final sun = DateTime.utc(2026, 12, 13);
      final snapshot = TodoListSnapshot.build(
        today: tue,
        todos: [
          TodoModel(
            id: 't1',
            userId: _user,
            title: 'Pay rent',
            date: sun,
            createdAt: ts,
            updatedAt: ts,
          ),
        ],
      );
      int open(WeekStart w) => TodoWeekSummary.fromSnapshot(
        snapshot,
        today: tue,
        weekStart: w,
      ).openCount;
      expect(open(WeekStart.monday), 0);
      expect(open(WeekStart.sunday), 1);
    });
  });
}
