import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

class _SeqIds implements IdGenerator {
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
  late PowerSyncDatabase db;
  late FixedClock clock;
  late _SeqIds ids;
  late TaskRepository taskRepo;
  late TaskSeriesRepository seriesRepo;

  const userId = '11111111-1111-4111-8111-111111111111';
  final mon = DateTime.utc(2026, 12, 14);
  final tue = DateTime.utc(2026, 12, 15);
  final wed = DateTime.utc(2026, 12, 16);
  final thu = DateTime.utc(2026, 12, 17);

  setUp(() async {
    db = await _openInMemoryDb();
    clock = FixedClock(DateTime.utc(2026, 12, 15, 9));
    ids = _SeqIds();
    taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
    seriesRepo = TaskSeriesRepository(
      database: db,
      clock: clock,
      idGenerator: ids,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'one-off softDeleteTask and restoreTask (Undo) work offline and queue sync',
    () async {
      final created = await taskRepo.createTask(
        userId: userId,
        title: 'Dentist',
        kind: TaskKind.fixed,
        date: tue,
        startMinute: 600,
        durationMin: 60,
      );

      expect((await taskRepo.getDay(tue)).map((t) => t.id), [created.id]);

      await taskRepo.softDeleteTask(created.id);
      expect(await taskRepo.getDay(tue), isEmpty);

      await taskRepo.restoreTask(created.id);
      final restored = await taskRepo.getDay(tue);
      expect(restored.length, 1);
      expect(restored.first.id, created.id);
      expect(restored.first.title, 'Dentist');

      // Verify PowerSync queued all three mutations (insert, soft-delete,
      // restore) for upload on reconnect.
      final crudRows = await db.getAll('SELECT * FROM ps_crud');
      expect(crudRows.length, greaterThanOrEqualTo(3));
    },
  );

  test(
    'repeating delete in all three scopes works offline and queues sync',
    () async {
      // 1) This task scope: cancels only Tuesday, leaves Mon and Wed intact.
      final s1 = await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Standup',
        kind: TaskKind.fixed,
        startMinute: 540,
        durationMin: 30,
        rrule: 'FREQ=DAILY',
        startsOn: mon,
      );
      final planThis = SeriesEditor.planDelete(
        series: s1,
        occurrenceDate: tue,
        scope: SeriesEditScope.thisTask,
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(s1.id),
      );
      await taskRepo.applySeriesMutationPlan(planThis);

      expect((await taskRepo.getDay(mon)).map((t) => t.title), ['Standup']);
      expect(await taskRepo.getDay(tue), isEmpty);
      expect((await taskRepo.getDay(wed)).map((t) => t.title), ['Standup']);

      // 2) This and following scope: keeps Mon, removes Wed and Thu onward.
      final updatedS1 = (await seriesRepo.getTaskSeries(s1.id))!;
      final planFollowing = SeriesEditor.planDelete(
        series: updatedS1,
        occurrenceDate: wed,
        scope: SeriesEditScope.thisAndFollowing,
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(s1.id),
      );
      await taskRepo.applySeriesMutationPlan(planFollowing);

      expect((await taskRepo.getDay(mon)).map((t) => t.title), ['Standup']);
      expect(await taskRepo.getDay(wed), isEmpty);
      expect(await taskRepo.getDay(thu), isEmpty);

      // 3) All tasks scope: soft-deletes series + exceptions across every day.
      final s2 = await seriesRepo.createTaskSeries(
        userId: userId,
        title: 'Gym',
        kind: TaskKind.flexible,
        startMinute: 1080,
        durationMin: 60,
        rrule: 'FREQ=DAILY',
        startsOn: mon,
      );
      final planAll = SeriesEditor.planDelete(
        series: s2,
        occurrenceDate: tue,
        scope: SeriesEditScope.allTasks,
        clock: clock,
        idGenerator: ids,
        existingExceptions: await taskRepo.getExceptionsForSeries(s2.id),
      );
      await taskRepo.applySeriesMutationPlan(planAll);

      final range = await taskRepo.getRange(mon, addDays(mon, 6));
      expect(range.where((t) => t.seriesId == s2.id), isEmpty);

      // Confirm PowerSync CRUD upload queue captured every mutation offline.
      final crudTx = await db.getNextCrudTransaction();
      expect(crudTx, isNotNull);
      expect(crudTx!.crud, isNotEmpty);
    },
  );

  test('watchTaskSeriesById emits updates and null on soft delete', () async {
    final s = await seriesRepo.createTaskSeries(
      userId: userId,
      title: 'Deep Work',
      kind: TaskKind.fixed,
      startMinute: 660,
      durationMin: 180,
      rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
      startsOn: mon,
    );

    final first = await seriesRepo.watchTaskSeriesById(s.id).first;
    expect(first?.title, 'Deep Work');
    expect(first?.rrule, 'FREQ=WEEKLY;BYDAY=MO,WE,FR');

    await seriesRepo.softDeleteTaskSeries(s.id);
    final afterDelete = await seriesRepo.watchTaskSeriesById(s.id).first;
    expect(afterDelete, isNull);
  });
}
