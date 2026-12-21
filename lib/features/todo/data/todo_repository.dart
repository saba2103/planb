import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/json_converters.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'todo_repository.g.dart';

/// Local-first PowerSync repository for `public.todos`.
class TodoRepository {
  TodoRepository({
    required PowerSyncDatabase? database,
    this.clock = const SystemClock(),
    this.idGenerator = const UuidV4Generator(),
  }) : _db = database;

  final PowerSyncDatabase? _db;
  final Clock clock;
  final IdGenerator idGenerator;

  PowerSyncDatabase get _requireDb {
    final db = _db;
    if (db == null || db.closed) {
      throw StateError('Local database is not open. Sign in first.');
    }
    return db;
  }

  Stream<List<TodoModel>> watchTodos({bool includeDeleted = false}) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TodoModel>>.value(const <TodoModel>[]);
    }
    final whereClause = includeDeleted ? '' : 'WHERE deleted_at IS NULL ';
    return db
        .watch(
          'SELECT * FROM todos '
          '$whereClause'
          'ORDER BY date DESC, sort_order ASC, created_at ASC',
        )
        .map(
          (rows) => rows
              .map((r) => TodoModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Stream<List<TodoModel>> watchTodosForDate(DateTime date) {
    final db = _db;
    if (db == null || db.closed) {
      return Stream<List<TodoModel>>.value(const <TodoModel>[]);
    }
    final dateStr = DateOnlyConverter.formatDateOnly(date);
    return db
        .watch(
          'SELECT * FROM todos '
          'WHERE date = ? AND deleted_at IS NULL '
          'ORDER BY sort_order ASC, created_at ASC',
          parameters: <Object?>[dateStr],
        )
        .map(
          (rows) => rows
              .map((r) => TodoModel.fromJson(Map<String, Object?>.from(r)))
              .toList(growable: false),
        );
  }

  Future<TodoModel?> getTodo(String id) async {
    final db = _db;
    if (db == null || db.closed) return null;
    final row = await db.getOptional(
      'SELECT * FROM todos WHERE id = ? AND deleted_at IS NULL LIMIT 1',
      <Object?>[id],
    );
    if (row == null) return null;
    return TodoModel.fromJson(Map<String, Object?>.from(row));
  }

  /// Reads all active (non-deleted) todos once from local SQLite.
  Future<List<TodoModel>> getActiveTodos() async {
    final db = _db;
    if (db == null || db.closed) return const <TodoModel>[];
    final rows = await db.getAll(
      'SELECT * FROM todos '
      'WHERE deleted_at IS NULL '
      'ORDER BY date DESC, sort_order ASC, created_at ASC',
    );
    return rows
        .map((r) => TodoModel.fromJson(Map<String, Object?>.from(r)))
        .toList(growable: false);
  }

  Future<TodoModel> createTodo({
    required String userId,
    required String title,
    required DateTime date,
    int sortOrder = 0,
    TodoWhenSlot? whenSlot,
  }) async {
    final db = _requireDb;
    final id = idGenerator.nextId();
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();
    final dateStr = DateOnlyConverter.formatDateOnly(date);

    await db.execute(
      '''
      INSERT INTO todos (
        id, user_id, title, date, done_at, sort_order, when_slot,
        created_at, updated_at, deleted_at
      ) VALUES (?, ?, ?, ?, NULL, ?, ?, ?, ?, NULL)
      ''',
      <Object?>[
        id,
        userId,
        title.trim(),
        dateStr,
        sortOrder,
        whenSlot?.key,
        nowIso,
        nowIso,
      ],
    );

    return TodoModel(
      id: id,
      userId: userId,
      title: title.trim(),
      date: DateOnlyConverter.parseDateOnly(dateStr),
      sortOrder: sortOrder,
      whenSlot: whenSlot,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<TodoModel> updateTodo(TodoModel todo) async {
    final db = _requireDb;
    final now = clock.nowUtc();
    final nowIso = now.toIso8601String();

    await db.execute(
      '''
      UPDATE todos
      SET title = ?, date = ?, done_at = ?, sort_order = ?, when_slot = ?,
          updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      <Object?>[
        todo.title.trim(),
        DateOnlyConverter.formatDateOnly(todo.date),
        todo.doneAt?.toUtc().toIso8601String(),
        todo.sortOrder,
        todo.whenSlot?.key,
        nowIso,
        todo.id,
      ],
    );

    return todo.copyWith(title: todo.title.trim(), updatedAt: now);
  }

  /// Updates (or clears with `null`) the optional `when_slot` on a todo.
  Future<void> updateTodoWhenSlot(String id, TodoWhenSlot? whenSlot) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE todos SET when_slot = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[whenSlot?.key, nowIso, id],
    );
  }

  Future<void> updateTodoTitle(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Todo title cannot be empty');
    }
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE todos SET title = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[trimmed, nowIso, id],
    );
  }

  Future<void> moveTodoToDate(String id, DateTime targetDate) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    final dateStr = DateOnlyConverter.formatDateOnly(targetDate);
    final maxRow = await db.getOptional(
      'SELECT COALESCE(MAX(sort_order), -1) AS max_order FROM todos '
      'WHERE date = ? AND deleted_at IS NULL',
      <Object?>[dateStr],
    );
    final nextOrder = ((maxRow?['max_order'] as num?)?.toInt() ?? -1) + 1;
    await db.execute(
      'UPDATE todos SET date = ?, sort_order = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[dateStr, nextOrder, nowIso, id],
    );
  }

  Future<void> toggleTodoDone(String id, {required bool isDone}) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE todos SET done_at = ?, updated_at = ? '
      'WHERE id = ? AND deleted_at IS NULL',
      <Object?>[if (isDone) nowIso else null, nowIso, id],
    );
  }

  Future<void> softDeleteTodo(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE todos SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, nowIso, id],
    );
  }

  Future<void> restoreTodo(String id) async {
    final db = _requireDb;
    final nowIso = clock.nowUtc().toIso8601String();
    await db.execute(
      'UPDATE todos SET deleted_at = NULL, updated_at = ? WHERE id = ?',
      <Object?>[nowIso, id],
    );
  }
}

@riverpod
TodoRepository todoRepository(Ref ref) {
  return TodoRepository(
    database: ref.watch(activePowerSyncDatabaseProvider),
    clock: ref.watch(clockProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}
