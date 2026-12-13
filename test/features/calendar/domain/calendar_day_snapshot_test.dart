import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12, 13);
  return LabelModel(
    id: id,
    userId: 'user-1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

DayTask _task({
  required String id,
  required String title,
  required DateTime date,
  required int durationMin,
  int? startMinute,
  TaskKind kind = TaskKind.flexible,
  LabelModel? label,
}) {
  return DayTask(
    id: id,
    title: title,
    kind: kind,
    date: date,
    startMinute: startMinute,
    durationMin: durationMin,
    label: label,
  );
}

void main() {
  group('Calendar date helpers', () {
    test('parseIsoDateOrNull parses valid ISO dates and rejects invalid', () {
      expect(parseIsoDateOrNull('2026-12-15'), DateTime.utc(2026, 12, 15));
      expect(parseIsoDateOrNull(' 2024-02-29 '), DateTime.utc(2024, 2, 29));
      expect(parseIsoDateOrNull(null), isNull);
      expect(parseIsoDateOrNull(''), isNull);
      expect(parseIsoDateOrNull('not-a-date'), isNull);
      expect(parseIsoDateOrNull('2026-02-30'), isNull);
      expect(parseIsoDateOrNull('2026-13-01'), isNull);
    });

    test('daysInMonth and calendarDatesInMonth respect leap years', () {
      expect(daysInMonth(2024, 2), 29);
      expect(daysInMonth(2026, 2), 28);
      expect(daysInMonth(2026, 12), 31);

      final feb2024 = calendarDatesInMonth(DateTime.utc(2024, 2, 14));
      expect(feb2024.length, 29);
      expect(feb2024.first, DateTime.utc(2024, 2));
      expect(feb2024.last, DateTime.utc(2024, 2, 29));
    });

    test('shiftMonthClampingDay clamps end-of-month and crosses years', () {
      expect(
        shiftMonthClampingDay(DateTime.utc(2026, 1, 31), 1),
        DateTime.utc(2026, 2, 28),
      );
      expect(
        shiftMonthClampingDay(DateTime.utc(2024, 1, 31), 1),
        DateTime.utc(2024, 2, 29),
      );
      expect(
        shiftMonthClampingDay(DateTime.utc(2026, 1, 15), -1),
        DateTime.utc(2025, 12, 15),
      );
      expect(
        shiftMonthClampingDay(DateTime.utc(2026, 12, 15), 1),
        DateTime.utc(2027, 1, 15),
      );
    });

    test('formatCalendarMonthYear formats Month, Year', () {
      expect(formatCalendarMonthYear(DateTime.utc(2024, 3, 21)), 'March, 2024');
      expect(
        formatCalendarMonthYear(DateTime.utc(2026, 12, 15)),
        'December, 2026',
      );
    });
  });

  group('computeCalendarGridBlocks', () {
    final day = DateTime.utc(2026, 12, 15);
    final tomorrow = DateTime.utc(2026, 12, 16);
    final work = _label('l-work', 'Work', 'blue');

    test('adjacent non-overlapping blocks remain full width', () {
      final blocks = computeCalendarGridBlocks(
        timedTasks: [
          _task(
            id: 't1',
            title: 'Travel',
            date: day,
            startMinute: 630, // 10:30 AM
            durationMin: 30,
          ),
          _task(
            id: 't2',
            title: 'Work',
            date: day,
            startMinute: 660, // 11:00 AM
            durationMin: 120,
            label: work,
          ),
        ],
        countsTomorrow: const [],
      );

      expect(blocks.length, 2);
      expect(blocks[0].columnIndex, 0);
      expect(blocks[0].columnCount, 1);
      expect(blocks[1].columnIndex, 0);
      expect(blocks[1].columnCount, 1);
    });

    test('overlapping Flexible tasks sit side by side in columns', () {
      final blocks = computeCalendarGridBlocks(
        timedTasks: [
          _task(
            id: 'a',
            title: 'Deep Work',
            date: day,
            startMinute: 600, // 10 AM - 12 PM
            durationMin: 120,
            kind: TaskKind.fixed,
          ),
          _task(
            id: 'b',
            title: 'Stretch',
            date: day,
            startMinute: 630, // 10:30 AM - 11:30 AM
            durationMin: 60,
          ),
          _task(
            id: 'c',
            title: 'Call Mom',
            date: day,
            startMinute: 660, // 11:00 AM - 12:00 PM
            durationMin: 60,
          ),
        ],
        countsTomorrow: const [],
      );

      expect(blocks.length, 3);
      for (final b in blocks) {
        expect(b.columnCount, 3);
      }
      expect(blocks.map((b) => b.columnIndex).toSet(), {0, 1, 2});
    });

    test('block expands across empty trailing columns when possible', () {
      final blocks = computeCalendarGridBlocks(
        timedTasks: [
          _task(
            id: 'long',
            title: 'Long',
            date: day,
            startMinute: 540, // 9 AM - 12 PM
            durationMin: 180,
          ),
          _task(
            id: 'top',
            title: 'Top',
            date: day,
            startMinute: 540, // 9 AM - 10 AM
            durationMin: 60,
          ),
          _task(
            id: 'top2',
            title: 'Top 2',
            date: day,
            startMinute: 540, // 9 AM - 10 AM
            durationMin: 60,
          ),
          _task(
            id: 'bottom',
            title: 'Bottom',
            date: day,
            startMinute: 660, // 11 AM - 12 PM (only overlaps 'long')
            durationMin: 60,
          ),
        ],
        countsTomorrow: const [],
      );

      final bottom = blocks.firstWhere((b) => b.task.id == 'bottom');
      expect(bottom.columnCount, 3);
      expect(bottom.columnIndex, 1);
      expect(bottom.columnSpan, 2);
    });

    test(
      'midnight-crossing own-day and evening-before countsTomorrow blocks',
      () {
        final todaySleep = _task(
          id: 'sleep-today',
          title: 'Sleep',
          date: day,
          startMinute: -60, // 11 PM prev -> 7 AM today
          durationMin: 480,
          kind: TaskKind.fixed,
        );
        final tomorrowSleep = _task(
          id: 'sleep-tomorrow',
          title: 'Sleep',
          date: tomorrow,
          startMinute: -60, // 11 PM today -> 7 AM tomorrow
          durationMin: 480,
          kind: TaskKind.fixed,
        );

        final snapshot = CalendarDaySnapshot.build(
          date: day,
          tasks: [todaySleep, tomorrowSleep],
        );

        expect(snapshot.gridBlocks.length, 2);
        final morning = snapshot.gridBlocks.firstWhere(
          (b) => !b.isCountsTomorrow,
        );
        expect(morning.startMinute, 0);
        expect(morning.endMinute, 420);

        final evening = snapshot.gridBlocks.firstWhere(
          (b) => b.isCountsTomorrow,
        );
        expect(evening.startMinute, 1380);
        expect(evening.endMinute, 1440);
        expect(evening.task.id, 'sleep-tomorrow');
      },
    );

    test(
      'initialScrollMinute targets now on today and first task otherwise',
      () {
        final snapshot = CalendarDaySnapshot.build(
          date: day,
          tasks: [
            _task(
              id: 'work',
              title: 'Work',
              date: day,
              startMinute: 600,
              durationMin: 120,
            ),
          ],
        );

        expect(
          snapshot.initialScrollMinute(isToday: true, nowMinuteOfDay: 754),
          634,
        );
        expect(
          snapshot.initialScrollMinute(isToday: false, nowMinuteOfDay: 754),
          540,
        );

        final empty = CalendarDaySnapshot.build(date: day, tasks: const []);
        expect(empty.initialScrollMinute(isToday: false), 420);
      },
    );
  });

  group('TaskRepeatConfig.detailSummary', () {
    final anchor = DateTime.utc(2026, 12, 14); // Monday

    test('formats chosen weekdays as Every Mon, Wed, Fri', () {
      final config = TaskRepeatConfig.chosenWeekdays(const {
        RecurrenceWeekday.monday,
        RecurrenceWeekday.wednesday,
        RecurrenceWeekday.friday,
      });
      expect(config.detailSummary(anchor), 'Every Mon, Wed, Fri');
    });

    test('formats daily, weekdays, weekly, and none', () {
      expect(const TaskRepeatConfig.none().detailSummary(anchor), '');
      expect(TaskRepeatConfig.daily().detailSummary(anchor), 'Daily');
      expect(
        TaskRepeatConfig.weekdays().detailSummary(anchor),
        'Mon \u2013 Fri',
      );
      expect(
        TaskRepeatConfig.weekly(anchor).detailSummary(anchor),
        'Every Monday',
      );
    });
  });
}
