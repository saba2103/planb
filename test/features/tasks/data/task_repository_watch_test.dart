import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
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

/// Opens a pure `:memory:` PowerSync SQLite DB in RAM for repository tests.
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
  group('TaskRepository watchDay / watchRange (in-memory SQLite)', () {
    late PowerSyncDatabase db;
    late FakeClock clock;
    late _SequentialIds ids;
    late TaskRepository taskRepo;
    late TaskSeriesRepository seriesRepo;
    late LabelRepository labelRepo;

    const userId = '11111111-1111-4111-8111-111111111111';

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FakeClock(DateTime.utc(2026, 12, 13, 9));
      ids = _SequentialIds();
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
    });

    test(
      'returns empty streams when database is null or range is inverted',
      () async {
        final nullRepo = TaskRepository(database: null);
        expect(
          await nullRepo.watchDay(DateTime.utc(2026, 12, 13)).first,
          isEmpty,
        );
        expect(await nullRepo.getDay(DateTime.utc(2026, 12, 13)), isEmpty);
        expect(
          await taskRepo
              .watchRange(
                DateTime.utc(2026, 12, 15),
                DateTime.utc(2026, 12, 13),
              )
              .first,
          isEmpty,
        );
        expect(
          await taskRepo.getRange(
            DateTime.utc(2026, 12, 15),
            DateTime.utc(2026, 12, 13),
          ),
          isEmpty,
        );
      },
    );

    test('watchDay and watchRange expand repeats, apply exceptions & labels '
        'reactively', () async {
      final work = await labelRepo.createLabel(
        userId: userId,
        name: 'Work',
        colourKey: 'blue',
      );
      final health = await labelRepo.createLabel(
        userId: userId,
        name: 'Health',
        colourKey: 'green',
      );

      // Repeating Sleep (11 PM - 7 AM daily, crosses midnight)
      await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Sleep',
        labelId: health.id,
        kind: TaskKind.fixed,
        startMinute: -60,
        durationMin: 480,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12, 10),
      );

      // Weekday Standup (Mon/Wed/Fri)
      final standup = await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Standup',
        labelId: work.id,
        kind: TaskKind.fixed,
        startMinute: 600,
        durationMin: 30,
        rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
        startsOn: DateTime.utc(2026, 12, 7),
      );

      // One-off untimed Flexible task on Monday Dec 14
      await taskRepo.createTask(
        userId: userId,
        title: 'Read Book',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 14),
        durationMin: 45,
      );

      // Watch Monday Dec 14 reactively.
      final emissions = <List<DayTask>>[];
      final secondEmission = Completer<void>();
      final sub = taskRepo.watchDay(DateTime.utc(2026, 12, 14)).listen((list) {
        emissions.add(list);
        if (emissions.length >= 2 && !secondEmission.isCompleted) {
          secondEmission.complete();
        }
      });
      addTearDown(sub.cancel);

      // Wait for initial snapshot.
      final initialDay = await taskRepo.getDay(DateTime.utc(2026, 12, 14));
      expect(
        initialDay.map((t) => (t.title, t.label?.name, t.startMinute)).toList(),
        [
          ('Sleep', 'Health', -60),
          ('Standup', 'Work', 600),
          ('Read Book', null, null),
        ],
      );

      // Cancel Dec 14 Standup via SeriesEditor -> applySeriesMutationPlan.
      final cancelPlan = SeriesEditor.planDelete(
        series: standup,
        occurrenceDate: DateTime.utc(2026, 12, 14),
        scope: SeriesEditScope.thisTask,
        clock: clock,
        idGenerator: ids,
      );
      await taskRepo.applySeriesMutationPlan(cancelPlan);
      await secondEmission.future.timeout(const Duration(seconds: 5));

      expect(emissions.last.map((t) => t.title).toList(), [
        'Sleep',
        'Read Book',
      ]);

      // watchRange across Sun Dec 13 .. Wed Dec 16 verifies Sleep, Wed Standup
      // and Dec 14 cancel.
      final rangeTasks = await taskRepo
          .watchRange(DateTime.utc(2026, 12, 13), DateTime.utc(2026, 12, 16))
          .first;
      expect(rangeTasks.map((t) => (formatIsoDate(t.date), t.title)).toList(), [
        ('2026-12-13', 'Sleep'),
        ('2026-12-14', 'Sleep'),
        ('2026-12-14', 'Read Book'),
        ('2026-12-15', 'Sleep'),
        ('2026-12-16', 'Sleep'),
        ('2026-12-16', 'Standup'),
      ]);

      // Verify DayBudget on Dec 13 uses rangeTasks: Dec 13 Sleep counts on
      // Dec 13, and Dec 14 Sleep appears in countsTomorrow.
      final budgetDec13 = DayBudget.compute(
        date: DateTime.utc(2026, 12, 13),
        tasks: rangeTasks,
      );
      expect(budgetDec13.fixedMin, 480);
      expect(budgetDec13.countsTomorrow, hasLength(1));
      expect(
        budgetDec13.countsTomorrow.single.date,
        DateTime.utc(2026, 12, 14),
      );
    });

    test(
      'applySeriesMutationPlan supports all edit & delete scopes end-to-end',
      () async {
        final gym = await seriesRepo.createTaskSeries(
          userId: userId,
          title: 'Gym',
          kind: TaskKind.flexible,
          startMinute: 420,
          durationMin: 60,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12, 10),
        );

        // 1. Edit thisTask: move Dec 12 occurrence to Dec 13 with new title.
        final movePlan = SeriesEditor.planEdit(
          series: gym,
          occurrenceDate: DateTime.utc(2026, 12, 12),
          scope: SeriesEditScope.thisTask,
          changes: SeriesTaskChanges(
            title: 'Long Run',
            kind: TaskKind.fixed,
            startMinute: 480,
            durationMin: 90,
            date: DateTime.utc(2026, 12, 13),
          ),
          clock: clock,
          idGenerator: ids,
        );
        await taskRepo.applySeriesMutationPlan(movePlan);

        // Dec 12 is now empty (occurrence moved to Dec 13); Dec 13 has both Gym
        // and Long Run.
        expect(await taskRepo.getDay(DateTime.utc(2026, 12, 12)), isEmpty);
        final dec13 = await taskRepo.getDay(DateTime.utc(2026, 12, 13));
        expect(dec13.map((t) => t.title).toList(), ['Gym', 'Long Run']);

        // 2. Edit thisAndFollowing from Dec 14: splits series cleanly.
        final splitPlan = SeriesEditor.planEdit(
          series: gym,
          occurrenceDate: DateTime.utc(2026, 12, 14),
          scope: SeriesEditScope.thisAndFollowing,
          changes: const SeriesTaskChanges(
            title: 'Evening Gym',
            kind: TaskKind.fixed,
            startMinute: 1080,
            durationMin: 60,
          ),
          clock: clock,
          idGenerator: ids,
        );
        await taskRepo.applySeriesMutationPlan(splitPlan);

        final dec11To15 = await taskRepo.getRange(
          DateTime.utc(2026, 12, 11),
          DateTime.utc(2026, 12, 15),
        );
        expect(
          dec11To15.map((t) => (formatIsoDate(t.date), t.title)).toList(),
          [
            ('2026-12-11', 'Gym'),
            ('2026-12-13', 'Gym'),
            ('2026-12-13', 'Long Run'),
            ('2026-12-14', 'Evening Gym'),
            ('2026-12-15', 'Evening Gym'),
          ],
        );

        // 3. Edit allTasks on the new Evening Gym series after adding both an
        // edit and a cancel: confirms single-occurrence edit is dropped while
        // cancellation is kept.
        final newSeries = splitPlan.seriesToInsert.single;
        final editDec15 = SeriesEditor.planEdit(
          series: newSeries,
          occurrenceDate: DateTime.utc(2026, 12, 15),
          scope: SeriesEditScope.thisTask,
          changes: const SeriesTaskChanges(
            title: 'Cardio',
            kind: TaskKind.flexible,
            startMinute: 1140,
            durationMin: 45,
          ),
          clock: clock,
          idGenerator: ids,
        );
        final cancelDec16 = SeriesEditor.planDelete(
          series: newSeries,
          occurrenceDate: DateTime.utc(2026, 12, 16),
          scope: SeriesEditScope.thisTask,
          clock: clock,
          idGenerator: ids,
        );
        await taskRepo.applySeriesMutationPlan(editDec15);
        await taskRepo.applySeriesMutationPlan(cancelDec16);

        final allTasksEdit = SeriesEditor.planEdit(
          series: newSeries,
          occurrenceDate: DateTime.utc(2026, 12, 14),
          scope: SeriesEditScope.allTasks,
          changes: const SeriesTaskChanges(
            title: 'Strength',
            kind: TaskKind.fixed,
            startMinute: 1080,
            durationMin: 75,
          ),
          existingExceptions: [
            editDec15.tasksToInsert.single,
            cancelDec16.tasksToInsert.single,
          ],
          clock: clock,
          idGenerator: ids,
        );
        await taskRepo.applySeriesMutationPlan(allTasksEdit);

        final dec14To17 = await taskRepo.getRange(
          DateTime.utc(2026, 12, 14),
          DateTime.utc(2026, 12, 17),
        );
        expect(
          dec14To17.map((t) => (formatIsoDate(t.date), t.title)).toList(),
          [
            ('2026-12-14', 'Strength'),
            ('2026-12-15', 'Strength'), // single-occurrence edit was dropped
            // Dec 16 stayed cancelled
            ('2026-12-17', 'Strength'),
          ],
        );

        // Empty plan is a no-op.
        await taskRepo.applySeriesMutationPlan(SeriesMutationPlan());

        // 4. Delete allTasks on the new Strength series.
        final deleteAllPlan = SeriesEditor.planDelete(
          series: allTasksEdit.seriesToUpdate.single,
          occurrenceDate: DateTime.utc(2026, 12, 14),
          scope: SeriesEditScope.allTasks,
          existingExceptions: [cancelDec16.tasksToInsert.single],
          clock: clock,
          idGenerator: ids,
        );
        await taskRepo.applySeriesMutationPlan(deleteAllPlan);
        expect(await taskRepo.getDay(DateTime.utc(2026, 12, 14)), isEmpty);
        expect(await taskRepo.getDay(DateTime.utc(2026, 12, 15)), isEmpty);
      },
    );

    test('watchDay reacts when a label is renamed or updated', () async {
      final label = await labelRepo.createLabel(
        userId: userId,
        name: 'Focus',
        colourKey: 'blue',
      );
      await taskRepo.createTask(
        userId: userId,
        title: 'Write Spec',
        labelId: label.id,
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 13),
        startMinute: 600,
        durationMin: 90,
      );

      final snapshots = <List<DayTask>>[];
      final updated = Completer<void>();
      final sub = taskRepo.watchDay(DateTime.utc(2026, 12, 13)).listen((list) {
        snapshots.add(list);
        if (list.isNotEmpty &&
            list.first.label?.name == 'Deep Focus' &&
            !updated.isCompleted) {
          updated.complete();
        }
      });
      addTearDown(sub.cancel);

      await labelRepo.updateLabel(label.copyWith(name: 'Deep Focus'));
      await updated.future.timeout(const Duration(seconds: 5));
      expect(snapshots.last.single.label?.name, 'Deep Focus');
    });
  });
}
