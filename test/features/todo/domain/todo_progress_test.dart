import 'package:flutter_test/flutter_test.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';
import 'package:planb/features/todo/domain/todo_progress.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';

final _today = DateTime.utc(2026, 12, 15);
final _yesterday = DateTime.utc(2026, 12, 14);
final _ts = DateTime.utc(2026, 12, 13, 8);

TodoModel _todo(
  String id, {
  DateTime? date,
  bool done = false,
  int sortOrder = 0,
  TodoWhenSlot? when,
  bool deleted = false,
}) => TodoModel(
  id: id,
  userId: 'u',
  title: 'Todo $id',
  date: date ?? _today,
  doneAt: done ? _ts : null,
  sortOrder: sortOrder,
  whenSlot: when,
  deletedAt: deleted ? _ts : null,
  createdAt: _ts,
  updatedAt: _ts,
);

void main() {
  group('TodoProgress', () {
    test('null when today has no todos (overdue ones do not count)', () {
      expect(
        TodoProgress.forToday([_todo('a', date: _yesterday)], _today),
        isNull,
      );
    });

    test('counts only today, excluding overdue and deleted todos', () {
      final p = TodoProgress.forToday([
        _todo('a', done: true),
        _todo('b'),
        _todo('c', done: true),
        _todo('d'),
        _todo('e', date: _yesterday),
        _todo('f', date: _yesterday, done: true),
        _todo('g', deleted: true),
      ], _today)!;
      expect(p.done, 2);
      expect(p.total, 4);
      expect(p.remaining, 2);
      expect(p.headline, '2 of 4 done');
      expect(p.toGoLabel, '· 2 to go today');
      expect(p.fraction, 0.5);
      expect(p.stage, TodoProgressStage.halfway);
      expect(p.message, 'Halfway there. The last two usually go fastest.');
    });

    test('stages', () {
      expect(
        const TodoProgress(done: 0, total: 4).stage,
        TodoProgressStage.justStarted,
      );
      expect(
        const TodoProgress(done: 1, total: 4).stage,
        TodoProgressStage.justStarted,
      );
      expect(
        const TodoProgress(done: 3, total: 6).stage,
        TodoProgressStage.halfway,
      );
      expect(
        const TodoProgress(done: 3, total: 6).message,
        'Halfway there. The rest usually go fastest.',
      );
      expect(
        const TodoProgress(done: 3, total: 4).stage,
        TodoProgressStage.oneLeft,
      );
      expect(
        const TodoProgress(done: 4, total: 4).stage,
        TodoProgressStage.allDone,
      );
      expect(
        const TodoProgress(done: 4, total: 4).toGoLabel,
        '· all done today',
      );
    });
  });

  group('when sorting', () {
    test('sorts by when inside a date group, keeping manual order', () {
      final snapshot = TodoListSnapshot.build(
        todos: [
          _todo('none1', sortOrder: 0),
          _todo('eve', sortOrder: 1, when: TodoWhenSlot.evening),
          _todo('any', sortOrder: 2, when: TodoWhenSlot.any),
          _todo('morn2', sortOrder: 5, when: TodoWhenSlot.morning),
          _todo('aft', sortOrder: 3, when: TodoWhenSlot.afternoon),
          _todo('morn1', sortOrder: 4, when: TodoWhenSlot.morning),
          _todo(
            'doneMorn',
            sortOrder: 6,
            when: TodoWhenSlot.morning,
            done: true,
          ),
          _todo('doneNone', sortOrder: 7, done: true),
        ],
        today: _today,
      );
      expect(snapshot.groups.single.todos.map((t) => t.id), [
        'morn1',
        'morn2',
        'aft',
        'eve',
        'any',
        'none1',
        'doneMorn',
        'doneNone',
      ]);
      expect(snapshot.todayProgress, const TodoProgress(done: 2, total: 8));
    });
  });
}
