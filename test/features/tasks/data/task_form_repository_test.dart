import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

Future<PowerSyncDatabase> _openInMemoryDb() async {
  final factory = NativePowerSyncOpenFactory(path: ':memory:');
  final raw = factory.openNativeConnection(
    const SqliteOpenOptions(primaryConnection: true, readOnly: false),
  );
  final db = PowerSyncDatabase.withDatabase(
    schema: planBPowerSyncSchema,
    database: SqliteDatabase.singleConnection(
      SqliteConnection.synchronousWrapper(raw),
    ),
  );
  await db.initialize();
  return db;
}

void main() {
  group('P05b Create/Edit Task repository persistence (in-memory SQLite)', () {
    late PowerSyncDatabase db;
    late FakeClock clock;
    late _SequentialIds ids;
    late TaskRepository taskRepo;
    late TaskSeriesRepository seriesRepo;
    late LabelRepository labelRepo;
    late DumpTaskRepository dumpRepo;
    const engine = RruleRecurrenceEngine();
    const userId = '11111111-1111-4111-8111-111111111111';
    final baseDate = DateTime.utc(2026, 12, 15); // Tuesday

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FakeClock(DateTime.utc(2026, 12, 15, 9));
      ids = _SequentialIds();
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
      dumpRepo = DumpTaskRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
    });

    test('saves untimed Flexible task without reminder', () async {
      final saved = await taskRepo.createTaskAndClearDump(
        userId: userId,
        title: 'Read 30 pages',
        kind: TaskKind.flexible,
        date: baseDate,
        durationMin: 45,
      );

      final fetched = await taskRepo.getTask(saved.id);
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Read 30 pages');
      expect(fetched.kind, TaskKind.flexible);
      expect(fetched.startMinute, isNull);
      expect(fetched.durationMin, 45);
      expect(fetched.remindOffsetMin, isNull);
      expect(fetched.labelId, isNull);
      expect(fetched.seriesId, isNull);

      final dayTasks = await taskRepo.getDay(baseDate);
      expect(dayTasks, hasLength(1));
      expect(dayTasks.single.isUntimed, isTrue);
    });

    test('saves timed Fixed task with label and reminder offset', () async {
      final health = await labelRepo.createLabel(
        userId: userId,
        name: 'Health',
        colourKey: 'pink',
      );
      final saved = await taskRepo.createTaskAndClearDump(
        userId: userId,
        title: 'Doctor appointment',
        labelId: health.id,
        kind: TaskKind.fixed,
        date: baseDate,
        startMinute: 600, // 10:00 AM
        durationMin: 60,
        remindOffsetMin: 15,
      );

      final fetched = await taskRepo.getTask(saved.id);
      expect(fetched, isNotNull);
      expect(fetched!.labelId, health.id);
      expect(fetched.kind, TaskKind.fixed);
      expect(fetched.startMinute, 600);
      expect(fetched.remindOffsetMin, 15);

      final dayTasks = await taskRepo.getDay(baseDate);
      expect(dayTasks.single.label?.colourKey, 'pink');
      expect(dayTasks.single.remindOffsetMin, 15);
    });

    test(
      'saves crosses-midnight task on end day with negative startMinute',
      () async {
        final state = TaskFormState(
          title: 'Sleep',
          date: baseDate,
          startMinute: 23 * 60, // 11 PM Tue
          durationMin: 8 * 60, // 8h -> ends 7 AM Wed
          remindOffsetMin: 10,
        );
        final schedule = state.storageSchedule;
        expect(schedule.date, addDays(baseDate, 1));
        expect(schedule.startMinute, -60);

        final saved = await taskRepo.createTaskAndClearDump(
          userId: userId,
          title: state.title,
          kind: state.kind,
          date: schedule.date,
          startMinute: schedule.startMinute,
          durationMin: state.durationMin,
          remindOffsetMin: state.effectiveRemindOffsetMin,
        );

        final fetched = await taskRepo.getTask(saved.id);
        expect(fetched!.date, addDays(baseDate, 1));
        expect(fetched.startMinute, -60);

        // Counts on Wed (480 min), shows as countsTomorrow on Tue (0 min).
        final rangeTasks = await taskRepo.getRange(
          baseDate,
          addDays(baseDate, 1),
        );
        final tueBudget = DayBudget.compute(date: baseDate, tasks: rangeTasks);
        final wedBudget = DayBudget.compute(
          date: addDays(baseDate, 1),
          tasks: rangeTasks,
        );
        expect(tueBudget.plannedMin, 0);
        expect(tueBudget.countsTomorrow, hasLength(1));
        expect(wedBudget.fixedMin, 480);
      },
    );

    test('saves each repeat type as task_series with valid RRULE', () async {
      final repeatConfigs = <String, TaskRepeatConfig>{
        'Daily': TaskRepeatConfig.daily(),
        'Weekly': TaskRepeatConfig.weekly(baseDate),
        'Weekdays': TaskRepeatConfig.weekdays(),
        'Chosen': TaskRepeatConfig.chosenWeekdays(const <RecurrenceWeekday>{
          RecurrenceWeekday.monday,
          RecurrenceWeekday.wednesday,
          RecurrenceWeekday.friday,
        }),
        'CustomIntervalCount': TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.weekly,
          interval: 2,
          weekdays: const <RecurrenceWeekday>{
            RecurrenceWeekday.tuesday,
            RecurrenceWeekday.thursday,
          },
          endType: CustomRepeatEndType.afterCount,
          endCount: 4,
        ),
        'CustomMonthlyUntil': TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.monthly,
          monthlyDay: 15,
          endType: CustomRepeatEndType.onDate,
          endDate: DateTime.utc(2027, 2, 28),
        ),
      };

      for (final entry in repeatConfigs.entries) {
        final spec = entry.value.toRecurrenceSpec(baseDate)!;
        final rrule = engine.buildRrule(spec);
        final created = await taskRepo.createSeriesAndClearDump(
          userId: userId,
          title: entry.key,
          kind: TaskKind.flexible,
          durationMin: 30,
          rrule: rrule,
          startsOn: baseDate,
          endsOn: entry.value.effectiveEndsOn(),
        );
        final persisted = await seriesRepo.getTaskSeries(created.id);
        expect(persisted, isNotNull);
        expect(engine.isValidRrule(persisted!.rrule), isTrue);
      }

      // Verify monthly series expands on Dec 15, Jan 15, Feb 15 only.
      final allSeries = await seriesRepo.watchTaskSeries().first;
      final monthly = allSeries.firstWhere(
        (s) => s.title == 'CustomMonthlyUntil',
      );
      final monthlyDates = engine.expandOccurrenceDates(
        monthly,
        from: baseDate,
        to: DateTime.utc(2027, 4),
      );
      expect(monthlyDates, <DateTime>[
        DateTime.utc(2026, 12, 15),
        DateTime.utc(2027, 1, 15),
        DateTime.utc(2027, 2, 15),
      ]);

      // Verify count-limited custom series expands exactly 4 times.
      final counted = allSeries.firstWhere(
        (s) => s.title == 'CustomIntervalCount',
      );
      final countedDates = engine.expandOccurrenceDates(
        counted,
        from: baseDate,
        to: DateTime.utc(2027, 6),
      );
      expect(countedDates, hasLength(4));
    });

    test('converting dump task clears and links cleared_task_id or '
        'cleared_series_id in the same local transaction', () async {
      final dumpOneOff = await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Book dentist',
      );
      final task = await taskRepo.createTaskAndClearDump(
        userId: userId,
        title: 'Book dentist',
        kind: TaskKind.fixed,
        date: baseDate,
        startMinute: 660,
        durationMin: 30,
        remindOffsetMin: 10,
        fromDumpId: dumpOneOff.id,
      );

      final clearedOneOff = await dumpRepo.getDumpTask(dumpOneOff.id);
      expect(clearedOneOff, isNotNull);
      expect(clearedOneOff!.isCleared, isTrue);
      expect(clearedOneOff.isDeleted, isFalse);
      expect(clearedOneOff.clearedTaskId, task.id);
      expect(clearedOneOff.clearedSeriesId, isNull);

      final dumpRepeating = await dumpRepo.createDumpTask(
        userId: userId,
        title: 'Stretch daily',
      );
      final series = await taskRepo.createSeriesAndClearDump(
        userId: userId,
        title: 'Stretch daily',
        kind: TaskKind.flexible,
        durationMin: 15,
        rrule: 'FREQ=DAILY',
        startsOn: baseDate,
        fromDumpId: dumpRepeating.id,
      );

      final clearedRepeating = await dumpRepo.getDumpTask(dumpRepeating.id);
      expect(clearedRepeating, isNotNull);
      expect(clearedRepeating!.isCleared, isTrue);
      expect(clearedRepeating.isDeleted, isFalse);
      expect(clearedRepeating.clearedTaskId, isNull);
      expect(clearedRepeating.clearedSeriesId, series.id);

      // Active dump list hides both cleared items.
      final activeDumps = await dumpRepo.watchDumpTasks().first;
      expect(activeDumps, isEmpty);
    });

    test('all three repeating edit scopes produce expected DB rows and '
        'resolveEditTarget loads virtual occurrences cleanly', () async {
      final series = await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Standup',
        kind: TaskKind.fixed,
        startMinute: 540, // 9 AM
        durationMin: 30,
        rrule: 'FREQ=DAILY',
        startsOn: baseDate,
      );

      final day1 = baseDate;
      final day2 = addDays(baseDate, 1);
      final day3 = addDays(baseDate, 2);

      // 1. This task (day 2 -> renamed + moved to 10 AM)
      final targetDay2 = await taskRepo.resolveEditTarget(
        id: DayTask.virtualOccurrenceId(series.id, day2),
      );
      expect(targetDay2, isNotNull);
      expect(targetDay2!.isRepeating, isTrue);
      expect(targetDay2.occurrenceDate, day2);

      final planThis = SeriesEditor.planEdit(
        series: targetDay2.series!,
        occurrenceDate: day2,
        scope: SeriesEditScope.thisTask,
        changes: const SeriesTaskChanges(
          title: 'Long Standup',
          kind: TaskKind.fixed,
          startMinute: 600,
          durationMin: 45,
        ),
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(series.id),
      );
      await taskRepo.applySeriesMutationPlan(planThis);

      expect((await taskRepo.getDay(day1)).single.title, 'Standup');
      expect((await taskRepo.getDay(day2)).single.title, 'Long Standup');
      expect((await taskRepo.getDay(day2)).single.startMinute, 600);
      expect((await taskRepo.getDay(day3)).single.title, 'Standup');

      // 2. This and following (from day 3 onwards -> Flexible 11 AM)
      final planFollowing = SeriesEditor.planEdit(
        series: series,
        occurrenceDate: day3,
        scope: SeriesEditScope.thisAndFollowing,
        changes: const SeriesTaskChanges(
          title: 'Sync',
          kind: TaskKind.flexible,
          startMinute: 660,
          durationMin: 60,
        ),
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(series.id),
      );
      await taskRepo.applySeriesMutationPlan(planFollowing);

      expect((await taskRepo.getDay(day1)).single.title, 'Standup');
      expect((await taskRepo.getDay(day2)).single.title, 'Long Standup');
      expect((await taskRepo.getDay(day3)).single.title, 'Sync');
      expect((await taskRepo.getDay(day3)).single.kind, TaskKind.flexible);
      expect((await taskRepo.getDay(addDays(day3, 1))).single.title, 'Sync');

      // 3. All tasks on the original series (updates day1 and drops day2 edit)
      final updatedOrigSeries = (await seriesRepo.getTaskSeries(series.id))!;
      final planAll = SeriesEditor.planEdit(
        series: updatedOrigSeries,
        occurrenceDate: day1,
        scope: SeriesEditScope.allTasks,
        changes: const SeriesTaskChanges(
          title: 'Morning Standup',
          kind: TaskKind.fixed,
          startMinute: 540,
          durationMin: 30,
        ),
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(series.id),
      );
      await taskRepo.applySeriesMutationPlan(planAll);

      expect((await taskRepo.getDay(day1)).single.title, 'Morning Standup');
      expect((await taskRepo.getDay(day2)).single.title, 'Morning Standup');
      expect((await taskRepo.getDay(day3)).single.title, 'Sync');
    });
  });
}
