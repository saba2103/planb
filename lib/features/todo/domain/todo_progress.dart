import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/todo/data/todo_model.dart';

/// Where today's todos are on the way to done (R3 goal gradient).
enum TodoProgressStage { justStarted, halfway, oneLeft, allDone }

/// Today's todo progress ("2 of 4 done · 2 to go today").
///
/// Only todos dated today count. Overdue todos from earlier days are never
/// part of the bar. Always calculated, never stored.
@immutable
class TodoProgress {
  const TodoProgress({required this.done, required this.total});

  /// Builds progress for [today], or `null` when today has no todos.
  static TodoProgress? forToday(Iterable<TodoModel> todos, DateTime today) {
    final day = dateOnly(today);
    var done = 0;
    var total = 0;
    for (final todo in todos) {
      if (todo.isDeleted || !isSameCalendarDate(todo.date, day)) continue;
      total++;
      if (todo.isDone) done++;
    }
    if (total == 0) return null;
    return TodoProgress(done: done, total: total);
  }

  final int done;
  final int total;

  int get remaining => total - done;

  double get fraction => total == 0 ? 0 : done / total;

  TodoProgressStage get stage {
    if (remaining == 0) return TodoProgressStage.allDone;
    if (remaining == 1) return TodoProgressStage.oneLeft;
    if (done * 2 >= total) return TodoProgressStage.halfway;
    return TodoProgressStage.justStarted;
  }

  /// `2 of 4 done`
  String get headline => '$done of $total done';

  /// `· 2 to go today`
  String get toGoLabel =>
      remaining == 0 ? '· all done today' : '· $remaining to go today';

  /// Calm encouraging line that varies by [stage].
  String get message => switch (stage) {
    TodoProgressStage.justStarted =>
      'Just getting going. Start with the easiest one.',
    TodoProgressStage.halfway =>
      remaining == 2
          ? 'Halfway there. The last two usually go fastest.'
          : 'Halfway there. The rest usually go fastest.',
    TodoProgressStage.oneLeft => 'One left. You’re nearly there.',
    TodoProgressStage.allDone => 'All done for today. Enjoy the rest of it.',
  };

  @override
  bool operator ==(Object other) =>
      other is TodoProgress && other.done == done && other.total == total;

  @override
  int get hashCode => Object.hash(done, total);
}
