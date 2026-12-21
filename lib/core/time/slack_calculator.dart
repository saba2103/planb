import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';

/// Calculated slack (unplanned available time) status for a single day.
///
/// Always computed on demand from [DayBudget]; never stored.
@immutable
class SlackStatus {
  SlackStatus({
    required DateTime date,
    required this.budget,
    required this.thresholdMin,
  }) : date = dateOnly(date);

  final DateTime date;
  final DayBudget budget;
  final int thresholdMin;

  /// Available-but-unplanned minutes remaining in the day's 24h budget.
  int get availableMin => budget.availableMin;

  /// Whether the day has at least one planned task.
  bool get hasPlannedTasks => budget.taskCount > 0;

  /// Whether the day's planned tasks exceed the 24h budget.
  bool get isOverBudget => budget.isOverBudget;

  /// `true` when the day has planned tasks and available-but-unplanned time is
  /// strictly below [thresholdMin] (`60` minutes by default).
  bool get isSlackLow => hasPlannedTasks && availableMin < thresholdMin;

  /// `true` when the soft slack warning should sit beside the Over-by warning
  /// (slack is low and the day is not already over 24h).
  bool get shouldShowSlackNote => isSlackLow && !isOverBudget;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlackStatus &&
          date == other.date &&
          budget == other.budget &&
          thresholdMin == other.thresholdMin;

  @override
  int get hashCode => Object.hash(date, budget, thresholdMin);

  @override
  String toString() =>
      'SlackStatus(date: ${formatIsoDate(date)}, availableMin: $availableMin, '
      'isSlackLow: $isSlackLow, isOverBudget: $isOverBudget)';
}

/// Pure-Dart calculator for available-but-unplanned slack remaining today
/// (R1 Home slack warning).
///
/// Uses [DayBudget.compute] so midnight-crossing tasks count on their end day,
/// `countsTomorrow` tasks do not subtract from the evening before, and untimed
/// tasks still consume budget.
abstract final class SlackCalculator {
  static const int defaultLowSlackThresholdMin = 60;

  /// Evaluates today's slack using the injected [clock] and [policy].
  static SlackStatus evaluate({
    required Iterable<DayTask> tasks,
    required Clock clock,
    DayPolicy policy = const DayPolicy(),
    int lowSlackThresholdMin = defaultLowSlackThresholdMin,
  }) {
    final today = policy.today(clock);
    return evaluateForDate(
      date: today,
      tasks: tasks,
      policy: policy,
      lowSlackThresholdMin: lowSlackThresholdMin,
    );
  }

  /// Evaluates slack for a specific calendar [date].
  static SlackStatus evaluateForDate({
    required DateTime date,
    required Iterable<DayTask> tasks,
    DayPolicy policy = const DayPolicy(),
    int lowSlackThresholdMin = defaultLowSlackThresholdMin,
  }) {
    assert(lowSlackThresholdMin > 0, 'lowSlackThresholdMin must be positive');
    final targetDate = dateOnly(date);
    final budget = DayBudget.compute(
      date: targetDate,
      tasks: tasks,
      policy: policy,
    );
    return SlackStatus(
      date: targetDate,
      budget: budget,
      thresholdMin: lowSlackThresholdMin,
    );
  }
}
