import 'package:meta/meta.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/settings/domain/week_start.dart';

/// Reason a fresh-start prompt is eligible today (R1 Home Monday fresh start).
enum FreshStartTrigger {
  /// Today is the configured start-of-week day (`week_start`: Monday or
  /// Sunday).
  newWeek,

  /// Today is the 1st of the calendar month.
  newMonth,

  /// Today is both the start of the week and the 1st of the month.
  newWeekAndMonth,
}

/// Pure-Dart evaluation result for the Fresh Start prompt.
@immutable
class FreshStartEvaluation {
  FreshStartEvaluation({
    required DateTime date,
    required this.shouldShow,
    required this.trigger,
    required this.weekPeriodKey,
    required this.monthPeriodKey,
    required List<String> activePeriodKeys,
  }) : date = dateOnly(date),
       activePeriodKeys = List<String>.unmodifiable(activePeriodKeys);

  final DateTime date;

  /// `true` only on the first open of a qualifying fresh-start day (Monday /
  /// `week_start` or the 1st of the month) once per period, when enabled.
  final bool shouldShow;

  /// Why today qualifies as a fresh-start day, or `null` on ordinary days.
  final FreshStartTrigger? trigger;

  /// Period key for today's week (`week:YYYY-MM-DD`).
  final String weekPeriodKey;

  /// Period key for today's month (`month:YYYY-MM`).
  final String monthPeriodKey;

  /// Period keys that apply to today's trigger (empty on non-fresh-start days).
  /// Persist all of these when marking the prompt seen so it fires at most once
  /// per period.
  final List<String> activePeriodKeys;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FreshStartEvaluation &&
          date == other.date &&
          shouldShow == other.shouldShow &&
          trigger == other.trigger &&
          weekPeriodKey == other.weekPeriodKey &&
          monthPeriodKey == other.monthPeriodKey &&
          _listEquals(activePeriodKeys, other.activePeriodKeys);

  @override
  int get hashCode => Object.hash(
    date,
    shouldShow,
    trigger,
    weekPeriodKey,
    monthPeriodKey,
    Object.hashAll(activePeriodKeys),
  );
}

/// Pure-Dart persistence boundary for tracking which fresh-start periods have
/// already been seen on this device.
abstract interface class FreshStartStore {
  Future<Set<String>> loadSeenPeriodKeys();

  Future<void> markPeriodsSeen(Iterable<String> periodKeys);
}

/// In-memory [FreshStartStore] for unit tests and ephemeral contexts.
class InMemoryFreshStartStore implements FreshStartStore {
  InMemoryFreshStartStore([Iterable<String> initialKeys = const <String>[]])
    : _seen = Set<String>.from(initialKeys);

  final Set<String> _seen;

  @override
  Future<Set<String>> loadSeenPeriodKeys() async =>
      Set<String>.unmodifiable(_seen);

  @override
  Future<void> markPeriodsSeen(Iterable<String> periodKeys) async {
    _seen.addAll(periodKeys);
  }
}

/// Pure-Dart calculator for the Fresh Start effect (R1 Home).
///
/// Returns `shouldShow = true` on the first open on:
/// - the user's configured `week_start` day (Monday by default, or Sunday), and
/// - the 1st of the month,
/// at most once per period.
abstract final class FreshStartCalculator {
  /// Stable key identifying the planning week containing [date].
  static String weekPeriodKey(DateTime date, WeekStart weekStart) =>
      'week:${formatIsoDate(weekStart.startOfWeek(date))}';

  /// Stable key identifying the calendar month containing [date].
  static String monthPeriodKey(DateTime date) {
    final normalized = dateOnly(date);
    final year = normalized.year.toString().padLeft(4, '0');
    final month = normalized.month.toString().padLeft(2, '0');
    return 'month:$year-$month';
  }

  /// Evaluates fresh-start eligibility for today using the injected [clock].
  static FreshStartEvaluation evaluate({
    required Clock clock,
    DayPolicy policy = const DayPolicy(),
    WeekStart weekStart = WeekStart.monday,
    Set<String> seenPeriodKeys = const <String>{},
    bool enabled = true,
  }) {
    final today = policy.today(clock);
    return evaluateForDate(
      date: today,
      weekStart: weekStart,
      seenPeriodKeys: seenPeriodKeys,
      enabled: enabled,
    );
  }

  /// Evaluates fresh-start eligibility for calendar [date].
  static FreshStartEvaluation evaluateForDate({
    required DateTime date,
    WeekStart weekStart = WeekStart.monday,
    Set<String> seenPeriodKeys = const <String>{},
    bool enabled = true,
  }) {
    final normalized = dateOnly(date);
    final isWeekStart = weekStart.isStartDay(normalized);
    final isMonthStart = normalized.day == 1;
    final weekKey = weekPeriodKey(normalized, weekStart);
    final monthKey = monthPeriodKey(normalized);

    final FreshStartTrigger? trigger;
    final activeKeys = <String>[];
    if (isWeekStart && isMonthStart) {
      trigger = FreshStartTrigger.newWeekAndMonth;
      activeKeys
        ..add(weekKey)
        ..add(monthKey);
    } else if (isWeekStart) {
      trigger = FreshStartTrigger.newWeek;
      activeKeys.add(weekKey);
    } else if (isMonthStart) {
      trigger = FreshStartTrigger.newMonth;
      activeKeys.add(monthKey);
    } else {
      trigger = null;
    }

    final hasUnseenPeriod = activeKeys.any(
      (key) => !seenPeriodKeys.contains(key),
    );
    final shouldShow = enabled && trigger != null && hasUnseenPeriod;

    return FreshStartEvaluation(
      date: normalized,
      shouldShow: shouldShow,
      trigger: trigger,
      weekPeriodKey: weekKey,
      monthPeriodKey: monthKey,
      activePeriodKeys: activeKeys,
    );
  }

  /// Evaluates fresh-start eligibility against [store] and, when `shouldShow`
  /// is `true`, marks today's active period keys as seen so subsequent opens in
  /// the same period return `shouldShow = false`.
  static Future<FreshStartEvaluation> checkAndConsume({
    required Clock clock,
    required FreshStartStore store,
    DayPolicy policy = const DayPolicy(),
    WeekStart weekStart = WeekStart.monday,
    bool enabled = true,
  }) async {
    final seen = await store.loadSeenPeriodKeys();
    final evaluation = evaluate(
      clock: clock,
      policy: policy,
      weekStart: weekStart,
      seenPeriodKeys: seen,
      enabled: enabled,
    );
    if (evaluation.shouldShow) {
      await store.markPeriodsSeen(evaluation.activePeriodKeys);
    }
    return evaluation;
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
