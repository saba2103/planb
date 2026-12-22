import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';

/// The `/task/new` location that turns [item] into a task: title, the link
/// that clears it, its stored duration when set (Q38), and an optional [date].
String dumpToTaskLocation(DumpTaskModel item, {DateTime? date}) => Uri(
  path: '/task/new',
  queryParameters: <String, String>{
    'title': item.title,
    'fromDump': item.id,
    if (item.durationMin != null) 'duration': '${item.durationMin}',
    if (date != null) 'date': formatIsoDate(date),
  },
).toString();

/// Which free time the review flow matches dump tasks against.
enum DumpReviewScope {
  /// Today's remaining free slots (Task Dump review card).
  today,

  /// The rest of the planning week (Home's Monday "Plan my week").
  week;

  static DumpReviewScope fromQuery(String? raw) =>
      raw == 'week' ? DumpReviewScope.week : DumpReviewScope.today;
}

/// Calculated summary behind the review card and the review flow queue.
@immutable
class DumpReviewSummary {
  const DumpReviewSummary({
    required this.scope,
    required this.waitingCount,
    required this.fittingIds,
    required this.queue,
    this.slot,
  });

  /// Matches waiting [dumpTasks] against today's free slots after
  /// [nowMinute]. [slot] is the largest remaining free slot, the one named on
  /// the card ("3 PM – 8:30 PM").
  factory DumpReviewSummary.forToday({
    required DateTime today,
    required int nowMinute,
    required Iterable<DayTask> tasks,
    required Iterable<DumpTaskModel> dumpTasks,
    Iterable<DayTask> countsTomorrow = const <DayTask>[],
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final fit = DumpFit.forDay(
      date: today,
      tasks: tasks,
      countsTomorrow: countsTomorrow,
      dumpTasks: dumpTasks,
      minStartMinute: nowMinute,
      durationResolver: durationResolver,
    );
    return DumpReviewSummary._fromFit(DumpReviewScope.today, fit, dumpTasks);
  }

  /// Matches waiting [dumpTasks] against free slots from [today] to
  /// [weekEnd] (inclusive).
  factory DumpReviewSummary.forWeek({
    required DateTime today,
    required DateTime weekEnd,
    required Iterable<DayTask> tasks,
    required Iterable<DumpTaskModel> dumpTasks,
    int? Function(DumpTaskModel dumpTask)? durationResolver,
  }) {
    final fit = DumpFit.forDateRange(
      from: today,
      to: weekEnd,
      tasks: tasks,
      dumpTasks: dumpTasks,
      durationResolver: durationResolver,
    );
    return DumpReviewSummary._fromFit(DumpReviewScope.week, fit, dumpTasks);
  }

  factory DumpReviewSummary._fromFit(
    DumpReviewScope scope,
    DumpFitResult fit,
    Iterable<DumpTaskModel> dumpTasks,
  ) {
    final fittingIds = {for (final m in fit.fittingTasks) m.dumpTask.id};
    return DumpReviewSummary(
      scope: scope,
      waitingCount: fit.waitingCount,
      fittingIds: fittingIds,
      queue: orderDumpReviewQueue(dumpTasks, fittingIds),
      slot: scope == DumpReviewScope.today ? fit.largestFreeBlock : null,
    );
  }

  final DumpReviewScope scope;
  final int waitingCount;
  final Set<String> fittingIds;
  final List<DumpTaskModel> queue;
  final FreeSlot? slot;

  int get fittingCount => fittingIds.length;

  bool fits(DumpTaskModel item) => fittingIds.contains(item.id);
}

/// Review order: tasks that fit first, then by due date (no due date last),
/// then the user's list order. Only waiting (not cleared, not deleted) tasks.
List<DumpTaskModel> orderDumpReviewQueue(
  Iterable<DumpTaskModel> dumpTasks,
  Set<String> fittingIds,
) {
  final waiting = dumpTasks
      .where((t) => !t.isCleared && !t.isDeleted)
      .toList(growable: false);
  final indexed = <DumpTaskModel, int>{
    for (var i = 0; i < waiting.length; i++) waiting[i]: i,
  };
  int compare(DumpTaskModel a, DumpTaskModel b) {
    final aFits = fittingIds.contains(a.id) ? 0 : 1;
    final bFits = fittingIds.contains(b.id) ? 0 : 1;
    if (aFits != bFits) return aFits - bFits;
    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue != bDue) {
      if (aDue == null) return 1;
      if (bDue == null) return -1;
      final cmp = aDue.compareTo(bDue);
      if (cmp != 0) return cmp;
    }
    final order = a.sortOrder.compareTo(b.sortOrder);
    if (order != 0) return order;
    return indexed[a]!.compareTo(indexed[b]!);
  }

  return List<DumpTaskModel>.unmodifiable(waiting..sort(compare));
}
