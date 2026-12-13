import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
final _ts = DateTime.utc(2026, 12, 1, 8);

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

TaskSeriesModel _series({
  required String id,
  required String rrule,
  required DateTime startsOn,
  String title = 'Deep Work',
  TaskKind kind = TaskKind.fixed,
  String? labelId,
  int? startMinute = 540,
  int durationMin = 120,
  DateTime? endsOn,
  int? remindOffsetMin = 10,
  DateTime? deletedAt,
}) => TaskSeriesModel(
  id: id,
  userId: _userId,
  title: title,
  labelId: labelId,
  kind: kind,
  startMinute: startMinute,
  durationMin: durationMin,
  rrule: rrule,
  startsOn: startsOn,
  endsOn: endsOn,
  remindOffsetMin: remindOffsetMin,
  createdAt: _ts,
  updatedAt: _ts,
  deletedAt: deletedAt,
);

TaskModel _task({
  required String id,
  required DateTime date,
  String title = 'Task',
  TaskKind kind = TaskKind.fixed,
  String? labelId,
  int? startMinute = 540,
  int durationMin = 60,
  String? seriesId,
  DateTime? occurrenceDate,
  bool isCancelled = false,
  DateTime? deletedAt,
}) => TaskModel(
  id: id,
  userId: _userId,
  title: title,
  labelId: labelId,
  kind: kind,
  date: date,
  startMinute: startMinute,
  durationMin: durationMin,
  seriesId: seriesId,
  occurrenceDate: occurrenceDate,
  isCancelled: isCancelled,
  createdAt: _ts,
  updatedAt: _ts,
  deletedAt: deletedAt,
);

void main() {
  const engine = RruleRecurrenceEngine();

  group('RecurrenceSpec & RRULE building/parsing', () {
    test('builds and round-trips every supported repeat type', () {
      final cases =
          <({String name, RecurrenceSpec spec, String expectedRrule})>[
            (
              name: 'daily',
              spec: RecurrenceSpec.daily(),
              expectedRrule: 'FREQ=DAILY',
            ),
            (
              name: 'daily every 3 days with count',
              spec: RecurrenceSpec.daily(interval: 3, count: 5),
              expectedRrule: 'FREQ=DAILY;COUNT=5;INTERVAL=3',
            ),
            (
              name: 'weekly',
              spec: RecurrenceSpec.weekly(),
              expectedRrule: 'FREQ=WEEKLY',
            ),
            (
              name: 'chosen weekdays (canonical order)',
              spec: RecurrenceSpec.weekdays(const {
                RecurrenceWeekday.friday,
                RecurrenceWeekday.monday,
                RecurrenceWeekday.wednesday,
              }),
              expectedRrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
            ),
            (
              name: 'custom every 2 weeks on Tuesday with until date',
              spec: RecurrenceSpec.weekdays(
                const {RecurrenceWeekday.tuesday},
                interval: 2,
                until: DateTime.utc(2027, 1, 31),
              ),
              expectedRrule:
                  'FREQ=WEEKLY;UNTIL=20270131T235959Z;INTERVAL=2;BYDAY=TU',
            ),
            (
              name: 'monthly by day of month',
              spec: RecurrenceSpec.monthly(dayOfMonth: 15),
              expectedRrule: 'FREQ=MONTHLY;BYMONTHDAY=15',
            ),
            (
              name: 'monthly every 2 months on 3rd with count',
              spec: RecurrenceSpec.monthly(
                dayOfMonth: 3,
                interval: 2,
                count: 6,
              ),
              expectedRrule: 'FREQ=MONTHLY;COUNT=6;INTERVAL=2;BYMONTHDAY=3',
            ),
          ];

      for (final c in cases) {
        final built = engine.buildRrule(c.spec);
        expect(built, c.expectedRrule, reason: c.name);
        expect(engine.isValidRrule(built), isTrue, reason: c.name);
        expect(engine.parseRrule(built), c.spec, reason: c.name);
        // Also accepts RRULE: prefix.
        expect(engine.parseRrule('RRULE:$built'), c.spec, reason: c.name);
      }
    });

    test('validation and value equality helpers', () {
      expect(engine.isValidRrule(''), isFalse);
      expect(engine.isValidRrule('NOT_AN_RRULE'), isFalse);
      expect(engine.isValidRrule('FREQ=YEARLY'), isFalse);
      expect(() => engine.parseRrule(''), throwsFormatException);
      expect(() => engine.parseRrule('FREQ=YEARLY'), throwsFormatException);
      expect(() => RecurrenceSpec.weekdays(const {}), throwsArgumentError);
      expect(
        () => RecurrenceWeekday.fromDateTimeWeekday(99),
        throwsArgumentError,
      );
      expect(
        RecurrenceWeekday.fromDateTimeWeekday(DateTime.sunday),
        RecurrenceWeekday.sunday,
      );

      final a = RecurrenceSpec.weekdays(const {
        RecurrenceWeekday.monday,
        RecurrenceWeekday.wednesday,
      });
      final b = RecurrenceSpec.weekdays(const {
        RecurrenceWeekday.wednesday,
        RecurrenceWeekday.monday,
      });
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('weekly'));
    });

    test('recurrenceEngineProvider provides RruleRecurrenceEngine', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(recurrenceEngineProvider),
        isA<RruleRecurrenceEngine>(),
      );

      final overridden = ProviderContainer(
        overrides: [
          recurrenceEngineProvider.overrideWithValue(
            const RruleRecurrenceEngine(),
          ),
        ],
      );
      addTearDown(overridden.dispose);
      expect(
        overridden.read(recurrenceEngineProvider),
        isA<RruleRecurrenceEngine>(),
      );
    });
  });

  group('RecurrenceEngine expansion (every repeat type + edge cases)', () {
    test('daily, weekly, chosen weekdays, interval, monthly, until, count', () {
      // 1. Daily
      final daily = _series(
        id: 'daily',
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12, 10),
      );
      expect(
        engine.expandOccurrenceDates(
          daily,
          from: DateTime.utc(2026, 12, 8), // before startsOn!
          to: DateTime.utc(2026, 12, 12),
        ),
        [
          DateTime.utc(2026, 12, 10),
          DateTime.utc(2026, 12, 11),
          DateTime.utc(2026, 12, 12),
        ],
      );

      // 2. Weekly
      final weekly = _series(
        id: 'weekly',
        rrule: 'FREQ=WEEKLY',
        startsOn: DateTime.utc(2026, 12, 7), // Monday
      );
      expect(
        engine.expandOccurrenceDates(
          weekly,
          from: DateTime.utc(2026, 12),
          to: DateTime.utc(2026, 12, 22),
        ),
        [
          DateTime.utc(2026, 12, 7),
          DateTime.utc(2026, 12, 14),
          DateTime.utc(2026, 12, 21),
        ],
      );

      // 3. Chosen weekdays (MO, WE, FR)
      final mwf = _series(
        id: 'mwf',
        rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
        startsOn: DateTime.utc(2026, 12, 7), // Monday
      );
      expect(
        engine.expandOccurrenceDates(
          mwf,
          from: DateTime.utc(2026, 12, 7),
          to: DateTime.utc(2026, 12, 13),
        ),
        [
          DateTime.utc(2026, 12, 7),
          DateTime.utc(2026, 12, 9),
          DateTime.utc(2026, 12, 11),
        ],
      );

      // 4. Custom: every 2 weeks on Tuesday
      final biweeklyTue = _series(
        id: 'biweekly',
        rrule: 'FREQ=WEEKLY;INTERVAL=2;BYDAY=TU',
        startsOn: DateTime.utc(2026, 12), // Tuesday
      );
      expect(
        engine.expandOccurrenceDates(
          biweeklyTue,
          from: DateTime.utc(2026, 12),
          to: DateTime.utc(2026, 12, 31),
        ),
        [
          DateTime.utc(2026, 12),
          DateTime.utc(2026, 12, 15),
          DateTime.utc(2026, 12, 29),
        ],
      );

      // 5. Monthly by day-of-month (31st skips February and April)
      final monthly31 = _series(
        id: 'monthly31',
        rrule: 'FREQ=MONTHLY;BYMONTHDAY=31',
        startsOn: DateTime.utc(2026, 1, 31),
      );
      expect(
        engine.expandOccurrenceDates(
          monthly31,
          from: DateTime.utc(2026),
          to: DateTime.utc(2026, 5, 31),
        ),
        [
          DateTime.utc(2026, 1, 31),
          DateTime.utc(2026, 3, 31),
          DateTime.utc(2026, 5, 31),
        ],
      );

      // 6. UNTIL date inside RRULE
      final untilRule = _series(
        id: 'until',
        rrule: engine.buildRrule(
          RecurrenceSpec.daily(until: DateTime.utc(2026, 12, 3)),
        ),
        startsOn: DateTime.utc(2026, 12),
      );
      expect(
        engine.expandOccurrenceDates(
          untilRule,
          from: DateTime.utc(2026, 12),
          to: DateTime.utc(2026, 12, 10),
        ),
        [
          DateTime.utc(2026, 12),
          DateTime.utc(2026, 12, 2),
          DateTime.utc(2026, 12, 3),
        ],
      );

      // 7. COUNT inside RRULE
      final countRule = _series(
        id: 'count',
        rrule: engine.buildRrule(RecurrenceSpec.daily(count: 3)),
        startsOn: DateTime.utc(2026, 12),
      );
      expect(
        engine.expandOccurrenceDates(
          countRule,
          from: DateTime.utc(2026, 12),
          to: DateTime.utc(2026, 12, 10),
        ),
        [
          DateTime.utc(2026, 12),
          DateTime.utc(2026, 12, 2),
          DateTime.utc(2026, 12, 3),
        ],
      );

      // 8. series.endsOn clamps expansion; out-of-range / deleted / inverted return empty
      final bounded = daily.copyWith(endsOn: DateTime.utc(2026, 12, 11));
      expect(
        engine.expandOccurrenceDates(
          bounded,
          from: DateTime.utc(2026, 12, 10),
          to: DateTime.utc(2026, 12, 20),
        ),
        [DateTime.utc(2026, 12, 10), DateTime.utc(2026, 12, 11)],
      );
      expect(
        engine.expandOccurrenceDates(
          bounded,
          from: DateTime.utc(2026, 12, 12),
          to: DateTime.utc(2026, 12, 20),
        ),
        isEmpty,
      );
      expect(
        engine.expandOccurrenceDates(
          daily,
          from: DateTime.utc(2026, 12, 15),
          to: DateTime.utc(2026, 12, 10),
        ),
        isEmpty,
      );
      expect(
        engine.expandOccurrenceDates(
          daily.copyWith(deletedAt: _ts),
          from: DateTime.utc(2026, 12, 10),
          to: DateTime.utc(2026, 12, 12),
        ),
        isEmpty,
      );
    });

    test('exceptions: edited, cancelled, moved to another date, '
        'and resolveRange', () {
      final workLabel = LabelModel(
        id: 'lbl-work',
        userId: _userId,
        name: 'Work',
        colourKey: 'blue',
        createdAt: _ts,
        updatedAt: _ts,
      );
      final labels = {'lbl-work': workLabel};
      final series = _series(
        id: 's-daily',
        title: 'Standup',
        labelId: 'lbl-work',
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12, 10),
        startMinute: 600,
        durationMin: 30,
      );

      final editedDec11 = _task(
        id: 'exc-edit',
        title: 'Extended Standup',
        labelId: 'lbl-work',
        date: DateTime.utc(2026, 12, 11),
        startMinute: 630,
        seriesId: 's-daily',
        occurrenceDate: DateTime.utc(2026, 12, 11),
      );
      final cancelledDec12 = _task(
        id: 'exc-cancel',
        title: 'Standup',
        date: DateTime.utc(2026, 12, 12),
        startMinute: 600,
        durationMin: 30,
        seriesId: 's-daily',
        occurrenceDate: DateTime.utc(2026, 12, 12),
        isCancelled: true,
      );
      // Occurrence on Dec 13 moved to Dec 15.
      final movedDec13To15 = _task(
        id: 'exc-move',
        title: 'Moved Standup',
        labelId: 'lbl-work',
        date: DateTime.utc(2026, 12, 15),
        startMinute: 720,
        durationMin: 45,
        seriesId: 's-daily',
        occurrenceDate: DateTime.utc(2026, 12, 13),
      );
      final deletedExc = _task(
        id: 'exc-deleted',
        title: 'Ignored',
        date: DateTime.utc(2026, 12, 10),
        seriesId: 's-daily',
        occurrenceDate: DateTime.utc(2026, 12, 10),
        isCancelled: true,
        deletedAt: _ts,
      );
      final otherSeriesExc = _task(
        id: 'exc-other',
        title: 'Other',
        date: DateTime.utc(2026, 12, 10),
        seriesId: 'other-series',
        occurrenceDate: DateTime.utc(2026, 12, 10),
      );
      final oneOff = _task(
        id: 'one-off',
        title: 'Dentist',
        date: DateTime.utc(2026, 12, 12),
        startMinute: 840,
      );
      final oneOffOutOfRange = _task(
        id: 'one-off-outside',
        title: 'Future',
        date: DateTime.utc(2026, 12, 20),
        startMinute: 840,
      );
      final oneOffCancelled = _task(
        id: 'one-off-cancelled',
        title: 'Cancelled',
        date: DateTime.utc(2026, 12, 12),
        isCancelled: true,
      );

      final resolved = engine.resolveRange(
        from: DateTime.utc(2026, 12, 10),
        to: DateTime.utc(2026, 12, 13),
        seriesList: [
          series,
          series.copyWith(id: 'deleted-s', deletedAt: _ts),
        ],
        tasks: [
          editedDec11,
          cancelledDec12,
          movedDec13To15,
          deletedExc,
          otherSeriesExc,
          oneOff,
          oneOffOutOfRange,
          oneOffCancelled,
        ],
        labelsById: labels,
      );

      // Dec 10: virtual Standup (deletedExc ignored)
      // Dec 11: Extended Standup (replaces virtual)
      // Dec 12: Dentist only (Standup cancelled)
      // Dec 13: nothing (moved to Dec 15, outside range)
      expect(
        resolved.map((t) => (formatIsoDate(t.date), t.id, t.title)).toList(),
        [
          ('2026-12-10', 's-daily_2026-12-10', 'Standup'),
          ('2026-12-11', 'exc-edit', 'Extended Standup'),
          ('2026-12-12', 'one-off', 'Dentist'),
        ],
      );
      expect(resolved[0].label, workLabel);
      expect(resolved[1].isException, isTrue);

      // Watching Dec 15 alone shows the moved occurrence alongside Dec 15's own
      // virtual occurrence.
      final dec15 = engine.expandSeries(
        series,
        from: DateTime.utc(2026, 12, 15),
        to: DateTime.utc(2026, 12, 15),
        exceptions: [movedDec13To15],
        labelsById: labels,
      );
      expect(dec15.map((t) => (t.id, t.title)).toList(), [
        ('s-daily_2026-12-15', 'Standup'),
        ('exc-move', 'Moved Standup'),
      ]);

      // Guard cases on expandSeries and resolveRange.
      expect(
        engine.expandSeries(
          series.copyWith(deletedAt: _ts),
          from: DateTime.utc(2026, 12, 10),
          to: DateTime.utc(2026, 12, 12),
        ),
        isEmpty,
      );
      expect(
        engine.expandSeries(
          series,
          from: DateTime.utc(2026, 12, 12),
          to: DateTime.utc(2026, 12, 10),
        ),
        isEmpty,
      );
      expect(
        engine.resolveRange(
          from: DateTime.utc(2026, 12, 12),
          to: DateTime.utc(2026, 12, 10),
          seriesList: [series],
          tasks: const [],
        ),
        isEmpty,
      );
    });
  });

  group('SeriesEditor (all 3 edit scopes + all 3 delete scopes)', () {
    late FakeClock clock;
    late _SequentialIds ids;
    late TaskSeriesModel baseSeries;

    setUp(() {
      clock = FakeClock(DateTime.utc(2026, 12, 13, 10));
      ids = _SequentialIds();
      baseSeries = _series(
        id: 'series-1',
        title: 'Gym',
        kind: TaskKind.flexible,
        startMinute: 420,
        durationMin: 60,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12, 10),
        endsOn: DateTime.utc(2026, 12, 20),
      );
    });

    test(
      'Edit -> thisTask: inserts new exception, updates existing exception',
      () {
        const changes = SeriesTaskChanges(
          title: '  Leg Day  ',
          kind: TaskKind.fixed,
          startMinute: 480,
          durationMin: 90,
        );

        // 1. No existing exception -> inserts new TaskModel row.
        final insertPlan = SeriesEditor.planEdit(
          series: baseSeries,
          occurrenceDate: DateTime.utc(2026, 12, 13),
          scope: SeriesEditScope.thisTask,
          changes: changes,
          clock: clock,
          idGenerator: ids,
        );
        expect(insertPlan.isEmpty, isFalse);
        expect(insertPlan.tasksToInsert, hasLength(1));
        expect(insertPlan.tasksToUpdate, isEmpty);
        final inserted = insertPlan.tasksToInsert.single;
        expect(inserted.title, 'Leg Day');
        expect(inserted.seriesId, 'series-1');
        expect(inserted.occurrenceDate, DateTime.utc(2026, 12, 13));
        expect(inserted.date, DateTime.utc(2026, 12, 13));
        expect(inserted.isCancelled, isFalse);

        // 2. Existing exception on same occurrenceDate -> updates in place
        // and supports date move.
        clock.advance(const Duration(minutes: 5));
        final updatePlan = SeriesEditor.planEdit(
          series: baseSeries,
          occurrenceDate: DateTime.utc(2026, 12, 13),
          scope: SeriesEditScope.thisTask,
          changes: SeriesTaskChanges(
            title: 'Moved Leg Day',
            kind: TaskKind.fixed,
            startMinute: 540,
            durationMin: 75,
            date: DateTime.utc(2026, 12, 14),
          ),
          existingExceptions: [inserted],
          clock: clock,
          idGenerator: ids,
        );
        expect(updatePlan.tasksToInsert, isEmpty);
        expect(updatePlan.tasksToUpdate, hasLength(1));
        expect(updatePlan.tasksToUpdate.single.id, inserted.id);
        expect(
          updatePlan.tasksToUpdate.single.date,
          DateTime.utc(2026, 12, 14),
        );
        expect(updatePlan.tasksToUpdate.single.updatedAt, clock.nowUtc());
      },
    );

    test('Edit -> thisAndFollowing: splits series and soft-deletes future '
        'exceptions', () {
      final earlierExc = _task(
        id: 'exc-dec11',
        date: DateTime.utc(2026, 12, 11),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 11),
      );
      final onSplitExc = _task(
        id: 'exc-dec13',
        date: DateTime.utc(2026, 12, 13),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 13),
      );
      final laterCancel = _task(
        id: 'exc-dec15',
        date: DateTime.utc(2026, 12, 15),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 15),
        isCancelled: true,
      );

      final plan = SeriesEditor.planEdit(
        series: baseSeries,
        occurrenceDate: DateTime.utc(2026, 12, 13),
        scope: SeriesEditScope.thisAndFollowing,
        changes: const SeriesTaskChanges(
          title: 'Evening Gym',
          kind: TaskKind.fixed,
          startMinute: 1080,
          durationMin: 75,
          clearEndsOn: true,
        ),
        existingExceptions: [earlierExc, onSplitExc, laterCancel],
        clock: clock,
        idGenerator: ids,
      );

      expect(plan.seriesToUpdate, hasLength(1));
      expect(plan.seriesToUpdate.single.id, 'series-1');
      expect(plan.seriesToUpdate.single.endsOn, DateTime.utc(2026, 12, 12));

      expect(plan.seriesToInsert, hasLength(1));
      final newSeries = plan.seriesToInsert.single;
      expect(newSeries.startsOn, DateTime.utc(2026, 12, 13));
      expect(newSeries.endsOn, isNull);
      expect(newSeries.title, 'Evening Gym');
      expect(newSeries.startMinute, 1080);

      // Earlier exception kept; on-and-after exceptions soft-deleted.
      expect(plan.taskIdsToSoftDelete, ['exc-dec13', 'exc-dec15']);

      // Boundary: editing thisAndFollowing at startsOn updates in place
      // (never endsOn < startsOn).
      final startPlan = SeriesEditor.planEdit(
        series: baseSeries,
        occurrenceDate: DateTime.utc(2026, 12, 10),
        scope: SeriesEditScope.thisAndFollowing,
        changes: SeriesTaskChanges(
          title: 'Renamed From Start',
          kind: TaskKind.flexible,
          durationMin: 45,
          endsOn: DateTime.utc(2026, 12, 25),
        ),
        existingExceptions: [earlierExc],
        clock: clock,
        idGenerator: ids,
      );
      expect(startPlan.seriesToInsert, isEmpty);
      expect(
        startPlan.seriesToUpdate.single.startsOn,
        DateTime.utc(2026, 12, 10),
      );
      expect(
        startPlan.seriesToUpdate.single.endsOn,
        DateTime.utc(2026, 12, 25),
      );
      expect(startPlan.taskIdsToSoftDelete, ['exc-dec11']);
    });

    test('Edit -> allTasks: updates series, keeps cancellations, drops single '
        'edits', () {
      final singleEdit = _task(
        id: 'exc-edit',
        date: DateTime.utc(2026, 12, 12),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 12),
      );
      final cancellation = _task(
        id: 'exc-cancel',
        date: DateTime.utc(2026, 12, 14),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 14),
        isCancelled: true,
      );

      final plan = SeriesEditor.planEdit(
        series: baseSeries,
        occurrenceDate: DateTime.utc(2026, 12, 13),
        scope: SeriesEditScope.allTasks,
        changes: SeriesTaskChanges(
          title: 'Workout',
          kind: TaskKind.fixed,
          startMinute: 450,
          durationMin: 90,
          rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
          endsOn: DateTime.utc(2026, 12, 31),
        ),
        existingExceptions: [singleEdit, cancellation],
        clock: clock,
        idGenerator: ids,
      );

      expect(plan.seriesToInsert, isEmpty);
      expect(plan.seriesToUpdate, hasLength(1));
      expect(plan.seriesToUpdate.single.title, 'Workout');
      expect(plan.seriesToUpdate.single.rrule, 'FREQ=WEEKLY;BYDAY=MO,WE,FR');
      expect(plan.seriesToUpdate.single.endsOn, DateTime.utc(2026, 12, 31));
      // Cancellation is kept; single-occurrence edit is dropped.
      expect(plan.taskIdsToSoftDelete, ['exc-edit']);
    });

    test('Delete -> thisTask: upserts cancelled exception', () {
      final insertCancel = SeriesEditor.planDelete(
        series: baseSeries,
        occurrenceDate: DateTime.utc(2026, 12, 13),
        scope: SeriesEditScope.thisTask,
        clock: clock,
        idGenerator: ids,
      );
      expect(insertCancel.tasksToInsert, hasLength(1));
      expect(insertCancel.tasksToInsert.single.isCancelled, isTrue);
      expect(
        insertCancel.tasksToInsert.single.occurrenceDate,
        DateTime.utc(2026, 12, 13),
      );

      final existingEdit = _task(
        id: 'exc-edit',
        date: DateTime.utc(2026, 12, 13),
        seriesId: 'series-1',
        occurrenceDate: DateTime.utc(2026, 12, 13),
      );
      final updateCancel = SeriesEditor.planDelete(
        series: baseSeries,
        occurrenceDate: DateTime.utc(2026, 12, 13),
        scope: SeriesEditScope.thisTask,
        existingExceptions: [existingEdit],
        clock: clock,
        idGenerator: ids,
      );
      expect(updateCancel.tasksToInsert, isEmpty);
      expect(updateCancel.tasksToUpdate.single.id, 'exc-edit');
      expect(updateCancel.tasksToUpdate.single.isCancelled, isTrue);
    });

    test(
      'Delete -> thisAndFollowing: truncates series or soft-deletes from start',
      () {
        final earlierExc = _task(
          id: 'exc-dec11',
          date: DateTime.utc(2026, 12, 11),
          seriesId: 'series-1',
          occurrenceDate: DateTime.utc(2026, 12, 11),
        );
        final futureExc = _task(
          id: 'exc-dec14',
          date: DateTime.utc(2026, 12, 14),
          seriesId: 'series-1',
          occurrenceDate: DateTime.utc(2026, 12, 14),
        );

        final midDelete = SeriesEditor.planDelete(
          series: baseSeries,
          occurrenceDate: DateTime.utc(2026, 12, 13),
          scope: SeriesEditScope.thisAndFollowing,
          existingExceptions: [earlierExc, futureExc],
          clock: clock,
          idGenerator: ids,
        );
        expect(
          midDelete.seriesToUpdate.single.endsOn,
          DateTime.utc(2026, 12, 12),
        );
        expect(midDelete.seriesIdsToSoftDelete, isEmpty);
        expect(midDelete.taskIdsToSoftDelete, ['exc-dec14']);

        // Deleting from startsOn onwards soft-deletes the entire series.
        final startDelete = SeriesEditor.planDelete(
          series: baseSeries,
          occurrenceDate: DateTime.utc(2026, 12, 10),
          scope: SeriesEditScope.thisAndFollowing,
          existingExceptions: [earlierExc, futureExc],
          clock: clock,
          idGenerator: ids,
        );
        expect(startDelete.seriesIdsToSoftDelete, ['series-1']);
        expect(startDelete.taskIdsToSoftDelete, ['exc-dec11', 'exc-dec14']);
      },
    );

    test(
      'Delete -> allTasks: soft-deletes series and all active exceptions',
      () {
        final edit = _task(
          id: 'exc-edit',
          date: DateTime.utc(2026, 12, 12),
          seriesId: 'series-1',
          occurrenceDate: DateTime.utc(2026, 12, 12),
        );
        final cancel = _task(
          id: 'exc-cancel',
          date: DateTime.utc(2026, 12, 14),
          seriesId: 'series-1',
          occurrenceDate: DateTime.utc(2026, 12, 14),
          isCancelled: true,
        );

        final plan = SeriesEditor.planDelete(
          series: baseSeries,
          occurrenceDate: DateTime.utc(2026, 12, 13),
          scope: SeriesEditScope.allTasks,
          existingExceptions: [edit, cancel],
          clock: clock,
          idGenerator: ids,
        );
        expect(plan.seriesIdsToSoftDelete, ['series-1']);
        expect(plan.taskIdsToSoftDelete, ['exc-edit', 'exc-cancel']);
        expect(SeriesMutationPlan().isEmpty, isTrue);
      },
    );
  });

  group('Domain architecture import guardrails', () {
    test('lib/core/time and lib/core/recurrence have zero Flutter/material_ui imports', () {
      final dirs = [
        Directory('lib/core/time'),
        Directory('lib/core/recurrence'),
      ];
      for (final dir in dirs) {
        final dartFiles = dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        expect(dartFiles, isNotEmpty);
        for (final file in dartFiles) {
          final content = file.readAsStringSync();
          expect(
            content,
            isNot(contains('package:flutter/')),
            reason: '${file.path} must not import package:flutter/',
          );
          expect(
            content,
            isNot(contains('package:material_ui/')),
            reason: '${file.path} must not import package:material_ui/',
          );
          expect(
            content,
            isNot(contains('dart:ui')),
            reason: '${file.path} must not import dart:ui',
          );
        }
      }
    });

    test(
      'package:rrule is only imported inside rrule_recurrence_engine.dart',
      () {
        final libFiles = Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        final rruleImporters = <String>[];
        for (final file in libFiles) {
          final content = file.readAsStringSync();
          if (content.contains('package:rrule/')) {
            rruleImporters.add(file.path);
          }
        }
        expect(rruleImporters, [
          'lib/core/recurrence/rrule_recurrence_engine.dart',
        ]);
      },
    );
  });
}
