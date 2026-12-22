import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/settings/domain/week_start.dart';

/// View mode selector on Desktop Calendar (`> 1024 px`), matching Figma
/// `PlanB/Desktop-CalendarWeek` (`2185:75481`).
enum CalendarDesktopViewMode { day, week, month }

/// First day (UTC date-only) of the week containing [date], following the
/// user's "Week starts on" setting (Q53, Q48).
DateTime calendarWeekStart(
  DateTime date, [
  WeekStart weekStart = WeekStart.monday,
]) => weekStart.startOfWeek(date);

/// Formats a week span like `"8 – 14 December 2026"` or
/// `"28 Dec 2026 – 3 Jan 2027"`.
String formatCalendarWeekRange(DateTime firstDay) {
  const fullMonths = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  const shortMonths = <String>[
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
  final start = dateOnly(firstDay);
  final end = addDays(start, 6);
  if (start.year == end.year && start.month == end.month) {
    return '${start.day} \u2013 ${end.day} '
        '${fullMonths[start.month - 1]} ${start.year}';
  }
  if (start.year == end.year) {
    return '${start.day} ${shortMonths[start.month - 1]} \u2013 '
        '${end.day} ${shortMonths[end.month - 1]} ${start.year}';
  }
  return '${start.day} ${shortMonths[start.month - 1]} ${start.year} \u2013 '
      '${end.day} ${shortMonths[end.month - 1]} ${end.year}';
}

/// One day column in [CalendarWeekSnapshot].
class CalendarWeekDayColumn {
  const CalendarWeekDayColumn({
    required this.date,
    required this.snapshot,
    required this.dotColourKeys,
  });

  final DateTime date;
  final CalendarDaySnapshot snapshot;

  /// Up to 3 distinct label colour keys (or `null` for unlabeled) displayed as
  /// indicator dots on Tablet's 7-day strip.
  final List<String?> dotColourKeys;
}

/// Pure-Dart 7-day resolved calendar snapshot, starting on the user's week
/// start (Monday or Sunday), derived from
/// [CalendarDaySnapshot] so Week, Day, and Home always agree.
class CalendarWeekSnapshot {
  const CalendarWeekSnapshot({required this.firstDay, required this.days});

  factory CalendarWeekSnapshot.build({
    required DateTime anchorDate,
    required List<DayTask> tasks,
    DayPolicy policy = const DayPolicy(),
    WeekStart weekStart = WeekStart.monday,
  }) {
    final firstDay = calendarWeekStart(anchorDate, weekStart);
    final columns = List<CalendarWeekDayColumn>.generate(7, (index) {
      final day = addDays(firstDay, index);
      final daySnap = CalendarDaySnapshot.build(
        date: day,
        tasks: tasks,
        policy: policy,
      );
      final seen = <String>{};
      final dots = <String?>[];
      final dayTasks = <DayTask>[
        ...daySnap.daySnapshot.timedTasks,
        ...daySnap.daySnapshot.untimedTasks,
      ];
      for (final task in dayTasks) {
        final key = task.label?.colourKey;
        final token = key ?? '__none__';
        if (seen.add(token)) {
          dots.add(key);
          if (dots.length == 3) break;
        }
      }
      return CalendarWeekDayColumn(
        date: day,
        snapshot: daySnap,
        dotColourKeys: List<String?>.unmodifiable(dots),
      );
    }, growable: false);

    return CalendarWeekSnapshot(
      firstDay: firstDay,
      days: List<CalendarWeekDayColumn>.unmodifiable(columns),
    );
  }

  final DateTime firstDay;
  final List<CalendarWeekDayColumn> days;

  /// Finds the [CalendarWeekDayColumn] matching [date], if within this week.
  CalendarWeekDayColumn? columnForDate(DateTime date) {
    final target = dateOnly(date);
    for (final col in days) {
      if (isSameCalendarDate(col.date, target)) return col;
    }
    return null;
  }
}
