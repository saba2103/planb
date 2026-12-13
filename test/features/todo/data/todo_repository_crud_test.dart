import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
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
  late TodoRepository todoRepo;
  late TaskRepository taskRepo;

  const userId = '11111111-1111-4111-8111-111111111111';
  final today = DateTime.utc(2026, 12, 15);
  final tomorrow = DateTime.utc(2026, 12, 16);
  final yesterday = DateTime.utc(2026, 12, 14);

  setUp(() async {
    db = await _openInMemoryDb();
    clock = FixedClock(DateTime.utc(2026, 12, 15, 9));
    ids = _SeqIds();
    todoRepo = TodoRepository(database: db, clock: clock, idGenerator: ids);
    taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
  });

  tearDown(() async {
    await db.close();
  });

  test('offline CRUD: create, toggle done_at, inline edit, move date, soft '
      'delete, restore (Undo) and queue ps_crud', () async {
    final created = await todoRepo.createTodo(
      userId: userId,
      title: 'Buy oat milk',
      date: yesterday,
    );
    expect(created.doneAt, isNull);
    expect(created.date, yesterday);

    // Tick -> sets done_at from clock; untick -> clears done_at.
    clock.advance(const Duration(minutes: 15));
    await todoRepo.toggleTodoDone(created.id, isDone: true);
    final ticked = await todoRepo.getTodo(created.id);
    expect(ticked?.doneAt, clock.nowUtc());

    clock.advance(const Duration(minutes: 5));
    await todoRepo.toggleTodoDone(created.id, isDone: false);
    final unticked = await todoRepo.getTodo(created.id);
    expect(unticked?.doneAt, isNull);

    // Inline title edit.
    await todoRepo.updateTodoTitle(created.id, 'Buy barista oat milk');
    expect((await todoRepo.getTodo(created.id))?.title, 'Buy barista oat milk');

    // Drag/move to another date group.
    await todoRepo.createTodo(
      userId: userId,
      title: 'Existing today todo',
      date: today,
      sortOrder: 2,
    );
    await todoRepo.moveTodoToDate(created.id, today);
    final moved = await todoRepo.getTodo(created.id);
    expect(moved?.date, today);
    expect(moved?.sortOrder, 3);

    // Soft delete + Undo restore.
    await todoRepo.softDeleteTodo(created.id);
    expect(await todoRepo.getTodo(created.id), isNull);

    await todoRepo.restoreTodo(created.id);
    final restored = await todoRepo.getTodo(created.id);
    expect(restored?.title, 'Buy barista oat milk');
    expect(restored?.deletedAt, isNull);

    // Verify offline PowerSync queue recorded mutations for upload.
    final crudRows = await db.getAll('SELECT * FROM ps_crud');
    expect(crudRows.length, greaterThanOrEqualTo(7));
  });

  test('todos never appear in TaskRepository day queries and never affect '
      'DayBudget Available time', () async {
    // Seed one 2-hour Fixed task on today.
    await taskRepo.createTask(
      userId: userId,
      title: 'Deep Work',
      kind: TaskKind.fixed,
      date: today,
      startMinute: 540,
      durationMin: 120,
    );

    final beforeTasks = await taskRepo.getDay(today);
    final beforeBudget = DayBudget.compute(date: today, tasks: beforeTasks);
    expect(beforeBudget.fixedMin, 120);
    expect(beforeBudget.availableMin, 1320);

    // Create several todos across yesterday, today, and tomorrow.
    await todoRepo.createTodo(
      userId: userId,
      title: 'Renew passport',
      date: yesterday,
    );
    await todoRepo.createTodo(
      userId: userId,
      title: 'Call plumber',
      date: today,
    );
    await todoRepo.createTodo(
      userId: userId,
      title: 'Pack charger',
      date: tomorrow,
    );

    final afterTasks = await taskRepo.getRange(yesterday, tomorrow);
    expect(afterTasks.map((t) => t.title), ['Deep Work']);

    final afterBudget = DayBudget.compute(
      date: today,
      tasks: await taskRepo.getDay(today),
    );
    expect(afterBudget.fixedMin, beforeBudget.fixedMin);
    expect(afterBudget.flexibleMin, beforeBudget.flexibleMin);
    expect(afterBudget.availableMin, beforeBudget.availableMin);
  });
}
