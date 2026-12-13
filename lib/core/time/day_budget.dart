import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Calculated 24-hour budget breakdown for a single calendar date.
///
/// Never stored in the database; always computed from resolved [DayTask]s.
///
/// Midnight rule: a task crossing midnight (`startMinute < 0`) counts entirely
/// on its `date` (the day it ends). On the evening before (`date - 1`), its
/// minutes do not count in the budget (`0` minutes, not included in
/// [taskCount]), and it is returned in [countsTomorrow] so timelines can draw
/// its late-evening segment faded.
@immutable
class DayBudget {
  DayBudget({
    required DateTime date,
    required this.budgetMin,
    required this.fixedMin,
    required this.flexibleMin,
    required this.plannedMin,
    required this.availableMin,
    required this.overByMin,
    required this.untimedMin,
    required this.taskCount,
    List<DayTask> countsTomorrow = const <DayTask>[],
  }) : date = dateOnly(date),
       countsTomorrow = List<DayTask>.unmodifiable(countsTomorrow);

  /// Computes the [DayBudget] for [date] from [tasks].
  ///
  /// [tasks] may span multiple days (for example `[date, date + 1 day]`). Tasks
  /// on [date] contribute to totals; tasks on `date + 1 day` with
  /// `startMinute < 0` are collected into [countsTomorrow] without counting
  /// toward [date]'s minutes.
  factory DayBudget.compute({
    required DateTime date,
    required Iterable<DayTask> tasks,
    DayPolicy policy = const DayPolicy(),
  }) {
    final targetDate = dateOnly(date);
    final tomorrow = addDays(targetDate, 1);
    final budgetMin = policy.budgetMinutesForDate(targetDate);

    var fixedMin = 0;
    var flexibleMin = 0;
    var untimedMin = 0;
    var taskCount = 0;
    final countsTomorrow = <DayTask>[];

    for (final task in tasks) {
      if (isSameCalendarDate(task.date, targetDate)) {
        taskCount += 1;
        switch (task.kind) {
          case TaskKind.fixed:
            fixedMin += task.durationMin;
          case TaskKind.flexible:
            flexibleMin += task.durationMin;
        }
        if (task.isUntimed) {
          untimedMin += task.durationMin;
        }
      } else if (isSameCalendarDate(task.date, tomorrow) &&
          task.startMinute != null &&
          task.startMinute! < 0) {
        countsTomorrow.add(task);
      }
    }

    countsTomorrow.sort(DayTask.compare);

    final plannedMin = fixedMin + flexibleMin;
    final availableMin = math.max(0, budgetMin - plannedMin);
    final overByMin = math.max(0, plannedMin - budgetMin);

    return DayBudget(
      date: targetDate,
      budgetMin: budgetMin,
      fixedMin: fixedMin,
      flexibleMin: flexibleMin,
      plannedMin: plannedMin,
      availableMin: availableMin,
      overByMin: overByMin,
      untimedMin: untimedMin,
      taskCount: taskCount,
      countsTomorrow: countsTomorrow,
    );
  }

  final DateTime date;
  final int budgetMin;
  final int fixedMin;
  final int flexibleMin;
  final int plannedMin;
  final int availableMin;
  final int overByMin;
  final int untimedMin;
  final int taskCount;

  /// Tasks whose `date` is `date + 1 day` and whose `startMinute < 0`, so their
  /// evening start falls on [date] while their minutes count tomorrow.
  final List<DayTask> countsTomorrow;

  bool get isOverBudget => overByMin > 0;

  bool get isEmpty => taskCount == 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DayBudget) return false;
    if (date != other.date ||
        budgetMin != other.budgetMin ||
        fixedMin != other.fixedMin ||
        flexibleMin != other.flexibleMin ||
        plannedMin != other.plannedMin ||
        availableMin != other.availableMin ||
        overByMin != other.overByMin ||
        untimedMin != other.untimedMin ||
        taskCount != other.taskCount ||
        countsTomorrow.length != other.countsTomorrow.length) {
      return false;
    }
    for (var i = 0; i < countsTomorrow.length; i++) {
      if (countsTomorrow[i] != other.countsTomorrow[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    date,
    budgetMin,
    fixedMin,
    flexibleMin,
    plannedMin,
    availableMin,
    overByMin,
    untimedMin,
    taskCount,
    Object.hashAll(countsTomorrow),
  );

  @override
  String toString() =>
      'DayBudget(date: ${formatIsoDate(date)}, fixed: $fixedMin, '
      'flexible: $flexibleMin, planned: $plannedMin, available: $availableMin, '
      'overBy: $overByMin, untimed: $untimedMin, tasks: $taskCount, '
      'countsTomorrow: ${countsTomorrow.length})';
}
