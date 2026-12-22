import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';

/// Filter options shown in Desktop Todo's right pane (`PlanB/Desktop-Todo`
/// `2185:75836`).
enum TodoDesktopFilter { all, today, overdue, upcoming, done }

/// Summary counts for Desktop Todo's `"This week"` card.
class TodoWeekSummary {
  const TodoWeekSummary({
    required this.doneCount,
    required this.openCount,
    required this.overdueCount,
    required this.todayDoneCount,
    required this.todayTotalCount,
  });

  factory TodoWeekSummary.fromSnapshot(
    TodoListSnapshot snapshot, {
    required DateTime today,
    WeekStart weekStart = WeekStart.monday,
  }) {
    final weekFirstDay = weekStart.startOfWeek(today);
    final weekEnd = addDays(weekFirstDay, 6);

    var done = 0;
    var open = 0;
    var todayDone = 0;
    var todayTotal = 0;

    for (final group in snapshot.groups) {
      final inWeek =
          !group.date.isBefore(weekFirstDay) && !group.date.isAfter(weekEnd);
      for (final todo in group.todos) {
        if (group.isToday) {
          todayTotal++;
          if (todo.isDone) todayDone++;
        }
        if (inWeek) {
          if (todo.isDone) {
            done++;
          } else {
            open++;
          }
        }
      }
    }

    return TodoWeekSummary(
      doneCount: done,
      openCount: open,
      overdueCount: snapshot.overdueCount,
      todayDoneCount: todayDone,
      todayTotalCount: todayTotal,
    );
  }

  final int doneCount;
  final int openCount;
  final int overdueCount;
  final int todayDoneCount;
  final int todayTotalCount;
}

/// Filters [snapshot] groups for [filter] while preserving date-group order.
List<TodoDateGroup> filterTodoGroups(
  TodoListSnapshot snapshot, {
  required TodoDesktopFilter filter,
  required DateTime today,
}) {
  final todayDate = dateOnly(today);
  switch (filter) {
    case TodoDesktopFilter.all:
      return snapshot.groups;
    case TodoDesktopFilter.today:
      return snapshot.groups.where((g) => g.isToday).toList(growable: false);
    case TodoDesktopFilter.overdue:
      return snapshot.groups
          .where((g) => g.isOverdue)
          .map((g) {
            final open = g.todos
                .where((t) => !t.isDone)
                .toList(growable: false);
            return TodoDateGroup(
              date: g.date,
              todos: open,
              overdueCount: open.length,
              isToday: g.isToday,
              isTomorrow: g.isTomorrow,
              isPast: g.isPast,
            );
          })
          .where((g) => g.todos.isNotEmpty)
          .toList(growable: false);
    case TodoDesktopFilter.upcoming:
      return snapshot.groups
          .where((g) => g.date.isAfter(todayDate))
          .toList(growable: false);
    case TodoDesktopFilter.done:
      return snapshot.groups
          .map(
            (g) => TodoDateGroup(
              date: g.date,
              todos: g.todos.where((t) => t.isDone).toList(growable: false),
              overdueCount: 0,
              isToday: g.isToday,
              isTomorrow: g.isTomorrow,
              isPast: g.isPast,
            ),
          )
          .where((g) => g.todos.isNotEmpty)
          .toList(growable: false);
  }
}
