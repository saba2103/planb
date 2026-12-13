import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/todo/data/todo_model.dart';

/// Returns `true` when [todo] is active, unticked, and scheduled for a date
/// strictly before [today].
bool isTodoOverdue(TodoModel todo, DateTime today) {
  if (todo.isDeleted || todo.isDone) return false;
  return dateOnly(todo.date).isBefore(dateOnly(today));
}

/// Evaluates [isTodoOverdue] against an injected [Clock] and optional
/// [DayPolicy] timezone.
bool isTodoOverdueNow(
  TodoModel todo, {
  required Clock clock,
  DayPolicy? policy,
}) {
  final today = policy == null ? dateOnly(clock.now()) : policy.today(clock);
  return isTodoOverdue(todo, today);
}

/// Counts overdue todos in [todos] as of [today].
int overdueTodoCount(Iterable<TodoModel> todos, DateTime today) {
  var count = 0;
  for (final todo in todos) {
    if (isTodoOverdue(todo, today)) count += 1;
  }
  return count;
}

/// Returns the overdue todos in [todos] as of [today], sorted oldest-first and
/// then by `sortOrder`.
List<TodoModel> overdueTodos(Iterable<TodoModel> todos, DateTime today) {
  final list = todos.where((todo) => isTodoOverdue(todo, today)).toList()
    ..sort((a, b) {
      final dateCmp = dateOnly(a.date).compareTo(dateOnly(b.date));
      if (dateCmp != 0) return dateCmp;
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      if (orderCmp != 0) return orderCmp;
      return a.id.compareTo(b.id);
    });
  return List<TodoModel>.unmodifiable(list);
}
