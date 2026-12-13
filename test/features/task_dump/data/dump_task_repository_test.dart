import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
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
  const userId = '11111111-1111-4111-8111-111111111111';

  late PowerSyncDatabase db;
  late FakeClock clock;
  late _SeqIds ids;
  late DumpTaskRepository dumpRepo;
  late TaskRepository taskRepo;

  setUp(() async {
    db = await _openInMemoryDb();
    clock = FakeClock(DateTime.utc(2026, 12, 15, 10));
    ids = _SeqIds();
    dumpRepo = DumpTaskRepository(database: db, clock: clock, idGenerator: ids);
    taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
  });

  tearDown(() async {
    await db.close();
  });

  group('DumpTaskRepository (real PowerSync SQLite)', () {
    test('creates typed & voice dump tasks at top, edits title, reorders, '
        'soft-deletes, restores, and queues offline CRUD', () async {
      final first = await dumpRepo.createDumpTaskAtTop(
        userId: userId,
        title: '  Meet the tech founder  ',
      );
      clock.advance(const Duration(minutes: 2));
      final second = await dumpRepo.createDumpTaskAtTop(
        userId: userId,
        title: 'Call the plumber',
        source: DumpTaskSource.voice,
      );

      expect(first.title, 'Meet the tech founder');
      expect(first.source, DumpTaskSource.typed);
      expect(second.source, DumpTaskSource.voice);
      // Newest dump task placed at top via strictly smaller sort_order.
      expect(second.sortOrder, lessThan(first.sortOrder));

      final initialSnap = await dumpRepo.getDumpListSnapshot();
      expect(initialSnap.activeItems.map((e) => e.id).toList(), [
        second.id,
        first.id,
      ]);

      // Edit title.
      await dumpRepo.updateDumpTaskTitle(first.id, 'Meet the startup CEO');
      final edited = await dumpRepo.getDumpTask(first.id);
      expect(edited?.title, 'Meet the startup CEO');

      // Reorder active list: put first before second.
      await dumpRepo.reorderActiveDumpTasks([first.id, second.id]);
      final reorderedSnap = await dumpRepo.getDumpListSnapshot();
      expect(reorderedSnap.activeItems.map((e) => e.id).toList(), [
        first.id,
        second.id,
      ]);
      expect(reorderedSnap.activeItems[0].sortOrder, 0);
      expect(reorderedSnap.activeItems[1].sortOrder, 1);

      // Soft delete + Undo restore.
      await dumpRepo.softDeleteDumpTask(second.id);
      expect(await dumpRepo.getDumpTask(second.id), isNull);
      final afterDelete = await dumpRepo.getDumpListSnapshot();
      expect(afterDelete.activeItems.map((e) => e.id).toList(), [first.id]);

      await dumpRepo.restoreDumpTask(second.id);
      final restored = await dumpRepo.getDumpTask(second.id);
      expect(restored?.title, 'Call the plumber');
      expect(restored?.source, DumpTaskSource.voice);

      // Offline PowerSync ps_crud upload queue captured mutations.
      final crudRows = await db.getAll('SELECT * FROM ps_crud');
      expect(crudRows, isNotEmpty);
    });

    test('converting a dump task NEVER deletes it: clears, links (one-off and '
        'series), removes from active list, and counts as cleared', () async {
      final oneOffDump = await dumpRepo.createDumpTaskAtTop(
        userId: userId,
        title: 'Book dentist appointment',
      );
      clock.advance(const Duration(minutes: 1));
      final repeatDump = await dumpRepo.createDumpTaskAtTop(
        userId: userId,
        title: 'Weekly inbox zero',
        source: DumpTaskSource.voice,
      );
      clock.advance(const Duration(minutes: 1));
      final stillActive = await dumpRepo.createDumpTaskAtTop(
        userId: userId,
        title: 'Research standing desks',
      );

      expect(await dumpRepo.countClearedDumpTasks(), 0);

      // 1. Convert first dump task to a one-off calendar task.
      clock.advance(const Duration(minutes: 5));
      final scheduledTask = await taskRepo.createTaskAndClearDump(
        userId: userId,
        title: 'Book dentist appointment',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 16),
        startMinute: 16 * 60, // 4 PM
        durationMin: 30,
        fromDumpId: oneOffDump.id,
      );

      // 2. Convert second dump task to a repeating task series.
      clock.advance(const Duration(minutes: 5));
      final scheduledSeries = await taskRepo.createSeriesAndClearDump(
        userId: userId,
        title: 'Weekly inbox zero',
        kind: TaskKind.fixed,
        startMinute: 9 * 60,
        durationMin: 45,
        rrule: 'FREQ=WEEKLY;BYDAY=FR',
        startsOn: DateTime.utc(2026, 12, 18),
        fromDumpId: repeatDump.id,
      );

      // Verify raw SQLite rows: NEVER deleted (deleted_at IS NULL)!
      final rawOneOff = await db.get(
        'SELECT * FROM dump_tasks WHERE id = ?',
        <Object?>[oneOffDump.id],
      );
      expect(rawOneOff['deleted_at'], isNull);
      expect(rawOneOff['cleared_at'], isNotNull);
      expect(rawOneOff['cleared_task_id'], scheduledTask.id);
      expect(rawOneOff['cleared_series_id'], isNull);

      final rawRepeat = await db.get(
        'SELECT * FROM dump_tasks WHERE id = ?',
        <Object?>[repeatDump.id],
      );
      expect(rawRepeat['deleted_at'], isNull);
      expect(rawRepeat['cleared_at'], isNotNull);
      expect(rawRepeat['cleared_task_id'], isNull);
      expect(rawRepeat['cleared_series_id'], scheduledSeries.id);

      // Active stream only contains the unconverted item.
      final activeList = await dumpRepo.watchDumpTasks().first;
      expect(activeList.map((e) => e.id).toList(), [stillActive.id]);

      // Cleared count is 2 (both counted accurately).
      expect(await dumpRepo.countClearedDumpTasks(), 2);
      expect(await dumpRepo.watchClearedDumpTaskCount().first, 2);

      // Snapshot exposes linked task and linked series on cleared entries.
      final snapshot = await dumpRepo.getDumpListSnapshot();
      expect(snapshot.activeCount, 1);
      expect(snapshot.clearedCount, 2);

      final repeatCleared = snapshot.clearedItems.firstWhere(
        (e) => e.dumpTask.id == repeatDump.id,
      );
      expect(repeatCleared.linkedSeries?.id, scheduledSeries.id);
      expect(repeatCleared.linkedTask, isNull);

      final oneOffCleared = snapshot.clearedItems.firstWhere(
        (e) => e.dumpTask.id == oneOffDump.id,
      );
      expect(oneOffCleared.linkedTask?.id, scheduledTask.id);
      expect(oneOffCleared.linkedSeries, isNull);
      expect(
        oneOffCleared.scheduleSummary(),
        'Scheduled for Wed, 16 Dec · 4 PM',
      );
    });
  });
}
