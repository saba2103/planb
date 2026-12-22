import 'package:flutter_test/flutter_test.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';

TodoModel _todo({
  required String id,
  required String title,
  required DateTime date,
  DateTime? doneAt,
  DateTime? deletedAt,
  int sortOrder = 0,
  DateTime? createdAt,
}) {
  final ts = createdAt ?? DateTime.utc(2026, 12, 10, 8);
  return TodoModel(
    id: id,
    userId: 'user-1',
    title: title,
    date: date,
    doneAt: doneAt,
    deletedAt: deletedAt,
    sortOrder: sortOrder,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  final today = DateTime.utc(2026, 12, 15); // Tue, 15 Dec 2026
  final tomorrow = DateTime.utc(2026, 12, 16); // Wed, 16 Dec 2026
  final yesterday = DateTime.utc(2026, 12, 14); // Mon, 14 Dec 2026
  final older = DateTime.utc(2026, 12, 8); // Tue, 8 Dec 2026

  group('TodoListSnapshot', () {
    test('empty list produces empty snapshot with zero overdue', () {
      final snap = TodoListSnapshot.build(
        todos: const <TodoModel>[],
        today: today,
      );
      expect(snap.isEmpty, isTrue);
      expect(snap.groups, isEmpty);
      expect(snap.totalCount, 0);
      expect(snap.openCount, 0);
      expect(snap.overdueCount, 0);
      expect(snap.hasOverdue, isFalse);
      expect(snap.oldestOverdueDate, isNull);
      expect(snap.oldestOverdueDateKey, isNull);
    });

    test('pins overdue first, then descending by date, puts unticked first, '
        'excludes deleted', () {
      final snap = TodoListSnapshot.build(
        todos: [
          _todo(
            id: 't-old-done',
            title: 'Done long ago',
            date: older,
            doneAt: DateTime.utc(2026, 12, 8, 12),
          ),
          _todo(id: 't-old-open', title: 'Passport form', date: older),
          _todo(
            id: 't-today-done',
            title: 'Already done',
            date: today,
            doneAt: DateTime.utc(2026, 12, 15, 9),
          ),
          _todo(
            id: 't-today-open-2',
            title: 'Buy milk',
            date: today,
            sortOrder: 2,
          ),
          _todo(
            id: 't-today-open-1',
            title: 'Call dentist',
            date: today,
            sortOrder: 1,
          ),
          _todo(id: 't-tom', title: 'Pack bag', date: tomorrow),
          _todo(
            id: 't-deleted',
            title: 'Ghost',
            date: yesterday,
            deletedAt: DateTime.utc(2026, 12, 14, 18),
          ),
        ],
        today: today,
      );

      expect(snap.totalCount, 6);
      expect(snap.openCount, 4);
      expect(snap.overdueCount, 1);
      expect(snap.oldestOverdueDate, older);
      expect(snap.oldestOverdueDateKey, '2026-12-08');

      // Overdue pinned, then Tomorrow -> Today (deleted omitted).
      expect(snap.groups.map((g) => g.dateKey), [
        '2026-12-08',
        '2026-12-16',
        '2026-12-15',
      ]);

      final tomGroup = snap.groups[1];
      expect(tomGroup.isTomorrow, isTrue);
      expect(tomGroup.isOverdue, isFalse);
      expect(tomGroup.headingFor(today), 'Tomorrow · Wed, 16 Dec');

      final todayGroup = snap.groups[2];
      expect(todayGroup.isToday, isTrue);
      expect(todayGroup.isOverdue, isFalse);
      expect(todayGroup.headingFor(today), 'Today · Tue, 15 Dec');
      // Unticked sorted by sortOrder first, ticked after.
      expect(todayGroup.todos.map((t) => t.id), [
        't-today-open-1',
        't-today-open-2',
        't-today-done',
      ]);

      final oldGroup = snap.groups[0];
      expect(oldGroup.isPast, isTrue);
      expect(oldGroup.isOverdue, isTrue);
      expect(oldGroup.overdueCount, 1);
      expect(oldGroup.headingFor(today), 'Tue, 8 Dec · Overdue');
    });

    test('Q13: only overdue dates are pinned; finished past dates stay below '
        'Today', () {
      final snap = TodoListSnapshot.build(
        todos: [
          _todo(id: 'today', title: 'Today', date: today),
          _todo(id: 'tom', title: 'Tomorrow', date: tomorrow),
          _todo(
            id: 'finished',
            title: 'Finished',
            date: DateTime.utc(2026, 12, 12),
            doneAt: DateTime.utc(2026, 12, 12, 9),
          ),
          _todo(id: 'older', title: 'Older', date: older),
          _todo(id: 'yesterday', title: 'Yesterday', date: yesterday),
        ],
        today: today,
      );
      expect(snap.groups.map((g) => g.dateKey), [
        '2026-12-14', // overdue, newest first
        '2026-12-08', // overdue
        '2026-12-16',
        '2026-12-15',
        '2026-12-12', // finished
      ]);
    });

    test('past group with all todos ticked is not overdue and has no '
        'Overdue suffix', () {
      final snap = TodoListSnapshot.build(
        todos: [
          _todo(
            id: 't-1',
            title: 'Finished yesterday',
            date: yesterday,
            doneAt: DateTime.utc(2026, 12, 14, 16),
          ),
        ],
        today: today,
      );
      expect(snap.overdueCount, 0);
      expect(snap.hasOverdue, isFalse);
      expect(snap.oldestOverdueDate, isNull);
      expect(snap.groups.single.isOverdue, isFalse);
      expect(snap.groups.single.allDone, isTrue);
      expect(snap.groups.single.headingFor(today), 'Mon, 14 Dec');
    });

    test('rolls overdue count and indicators accurately across midnight', () {
      final todos = [
        _todo(id: 'open-today', title: 'Send report', date: today),
        _todo(
          id: 'done-today',
          title: 'Water plants',
          date: today,
          doneAt: DateTime.utc(2026, 12, 15, 19),
        ),
        _todo(id: 'open-tomorrow', title: 'Book flights', date: tomorrow),
      ];

      final beforeMidnight = TodoListSnapshot.build(todos: todos, today: today);
      expect(beforeMidnight.overdueCount, 0);
      expect(beforeMidnight.oldestOverdueDate, isNull);

      // Midnight passes: tomorrow becomes the new today.
      final afterMidnight = TodoListSnapshot.build(
        todos: todos,
        today: tomorrow,
      );
      expect(afterMidnight.overdueCount, 1);
      expect(afterMidnight.oldestOverdueDate, today);

      final newTodayGroup = afterMidnight.groups[1];
      final nowPastGroup = afterMidnight.groups[0];
      expect(newTodayGroup.headingFor(tomorrow), 'Today · Wed, 16 Dec');
      expect(nowPastGroup.isOverdue, isTrue);
      expect(nowPastGroup.headingFor(tomorrow), 'Tue, 15 Dec · Overdue');
    });

    test('formats cross-year dates and privacy-safe date buckets', () {
      final prevYear = DateTime.utc(2025, 12, 29); // Mon
      final nextMonth = DateTime.utc(2027, 1, 5); // Tue

      expect(formatTodoShortDate(prevYear, today), 'Mon, 29 Dec 2025');
      expect(
        formatTodoGroupHeading(prevYear, today, isOverdue: true),
        'Mon, 29 Dec 2025 · Overdue',
      );
      expect(formatTodoShortDate(nextMonth, today), 'Tue, 5 Jan 2027');

      expect(todoDateBucket(today, today), 'today');
      expect(todoDateBucket(tomorrow, today), 'tomorrow');
      expect(todoDateBucket(nextMonth, today), 'future');
      expect(todoDateBucket(yesterday, today), 'past');
    });
  });
}
