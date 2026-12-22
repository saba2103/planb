import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/todo_rules.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_progress.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';

const List<String> _shortWeekdays = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const List<String> _shortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] in PlanB's short weekday-day-month style (e.g. `Mon, 8 Dec`,
/// appending the year when it differs from [today]'s year).
String formatTodoShortDate(DateTime date, DateTime today) {
  final d = dateOnly(date);
  final t = dateOnly(today);
  final wd = _shortWeekdays[d.weekday - 1];
  final month = _shortMonths[d.month - 1];
  if (d.year != t.year) {
    return '$wd, ${d.day} $month ${d.year}';
  }
  return '$wd, ${d.day} $month';
}

/// Formats the collapsible section heading for a Todo date group:
/// - Today: `Today · Tue, 15 Dec`
/// - Tomorrow: `Tomorrow · Wed, 16 Dec`
/// - Overdue past date: `Mon, 14 Dec · Overdue`
/// - Any other date: `Mon, 14 Dec` (with year when different from [today]).
String formatTodoGroupHeading(
  DateTime date,
  DateTime today, {
  bool isOverdue = false,
}) {
  final d = dateOnly(date);
  final t = dateOnly(today);
  final short = formatTodoShortDate(d, t);
  if (isSameCalendarDate(d, t)) {
    return 'Today · $short';
  }
  if (isSameCalendarDate(d, addDays(t, 1))) {
    return 'Tomorrow · $short';
  }
  if (isOverdue && d.isBefore(t)) {
    return '$short · Overdue';
  }
  return short;
}

/// Privacy-safe relative bucket for analytics (`today`, `tomorrow`, `future`,
/// `past`).
String todoDateBucket(DateTime date, DateTime today) {
  final d = dateOnly(date);
  final t = dateOnly(today);
  if (isSameCalendarDate(d, t)) return 'today';
  if (isSameCalendarDate(d, addDays(t, 1))) return 'tomorrow';
  if (d.isAfter(t)) return 'future';
  return 'past';
}

/// One calendar date's grouped checklist items on the Todo screen.
@immutable
class TodoDateGroup {
  TodoDateGroup({
    required DateTime date,
    required List<TodoModel> todos,
    required this.overdueCount,
    required this.isToday,
    required this.isTomorrow,
    required this.isPast,
  }) : date = dateOnly(date),
       todos = List<TodoModel>.unmodifiable(todos);

  final DateTime date;
  final List<TodoModel> todos;
  final int overdueCount;
  final bool isToday;
  final bool isTomorrow;
  final bool isPast;

  /// Canonical ISO key (`YYYY-MM-DD`) used for collapse state and drag targets.
  String get dateKey => formatIsoDate(date);

  /// `true` when this past date still has at least one unticked todo.
  bool get isOverdue => isPast && overdueCount > 0;

  /// `true` when every todo in this group is ticked.
  bool get allDone => todos.isNotEmpty && todos.every((t) => t.isDone);

  /// Number of unticked todos remaining in this group.
  int get openCount => todos.where((t) => !t.isDone).length;

  /// Formatted section heading for [today].
  String headingFor(DateTime today) =>
      formatTodoGroupHeading(date, today, isOverdue: isOverdue);
}

/// Pure-Dart derived view model for the Todo tab as of [today].
///
/// Overdue counts and indicators are always derived from `todos` and `today`
/// via [overdueTodos] / [overdueTodoCount] and never persisted.
@immutable
class TodoListSnapshot {
  TodoListSnapshot._({
    required DateTime today,
    required List<TodoDateGroup> groups,
    required this.totalCount,
    required this.openCount,
    required this.overdueCount,
    required this.oldestOverdueDate,
    required this.todayProgress,
  }) : today = dateOnly(today),
       groups = List<TodoDateGroup>.unmodifiable(groups);

  factory TodoListSnapshot.build({
    required Iterable<TodoModel> todos,
    required DateTime today,
  }) {
    final normalizedToday = dateOnly(today);
    final tomorrow = addDays(normalizedToday, 1);

    final active = todos.where((t) => !t.isDeleted).toList(growable: false);
    final grouped = <DateTime, List<TodoModel>>{};

    for (final todo in active) {
      final key = dateOnly(todo.date);
      grouped.putIfAbsent(key, () => <TodoModel>[]).add(todo);
    }

    // Overdue dates are pinned at the top (Q13, Figma 2180:73073). Within the
    // pinned dates and the rest, order is chronological descending (Future ->
    // Tomorrow -> Today -> finished past dates). Items stay on their own dates.
    final sortedDates = grouped.keys.toList(growable: false)
      ..sort((a, b) {
        final aOverdue = overdueTodoCount(grouped[a]!, normalizedToday) > 0;
        final bOverdue = overdueTodoCount(grouped[b]!, normalizedToday) > 0;
        if (aOverdue != bOverdue) return aOverdue ? -1 : 1;
        return b.compareTo(a);
      });

    final groups = <TodoDateGroup>[];
    for (final date in sortedDates) {
      final items = grouped[date]!
        ..sort((a, b) {
          // Unticked items first, then by when (morning, afternoon, evening,
          // any, none), then manual order (sortOrder / createdAt / id).
          if (a.isDone != b.isDone) {
            return a.isDone ? 1 : -1;
          }
          final whenCmp = TodoWhenSlot.rankOf(a.whenSlot)
              .compareTo(TodoWhenSlot.rankOf(b.whenSlot));
          if (whenCmp != 0) return whenCmp;
          final orderCmp = a.sortOrder.compareTo(b.sortOrder);
          if (orderCmp != 0) return orderCmp;
          final createdCmp = a.createdAt.compareTo(b.createdAt);
          if (createdCmp != 0) return createdCmp;
          return a.id.compareTo(b.id);
        });

      final groupOverdue = overdueTodoCount(items, normalizedToday);
      groups.add(
        TodoDateGroup(
          date: date,
          todos: items,
          overdueCount: groupOverdue,
          isToday: isSameCalendarDate(date, normalizedToday),
          isTomorrow: isSameCalendarDate(date, tomorrow),
          isPast: date.isBefore(normalizedToday),
        ),
      );
    }

    final overdueList = overdueTodos(active, normalizedToday);
    final oldestOverdue = overdueList.isEmpty
        ? null
        : dateOnly(overdueList.first.date);

    return TodoListSnapshot._(
      today: normalizedToday,
      groups: groups,
      totalCount: active.length,
      openCount: active.where((t) => !t.isDone).length,
      overdueCount: overdueList.length,
      oldestOverdueDate: oldestOverdue,
      todayProgress: TodoProgress.forToday(active, normalizedToday),
    );
  }

  final DateTime today;
  final List<TodoDateGroup> groups;
  final int totalCount;
  final int openCount;
  final int overdueCount;
  final DateTime? oldestOverdueDate;

  /// Progress for today's todos only; `null` when today has none.
  final TodoProgress? todayProgress;

  bool get isEmpty => totalCount == 0;

  bool get hasOverdue => overdueCount > 0;

  /// ISO date key (`YYYY-MM-DD`) of the oldest overdue date group, if any.
  String? get oldestOverdueDateKey =>
      oldestOverdueDate == null ? null : formatIsoDate(oldestOverdueDate!);
}
