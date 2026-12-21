import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

void main() {
  final today = DateTime.utc(2026, 12, 15); // Tuesday
  final ts = DateTime.utc(2026, 12, 10, 9);

  DumpTaskModel dump(
    String id,
    String title, {
    int sortOrder = 0,
    DateTime? dueDate,
    DateTime? clearedAt,
  }) => DumpTaskModel(
    id: id,
    userId: 'u',
    title: title,
    sortOrder: sortOrder,
    dueDate: dueDate,
    clearedAt: clearedAt,
    createdAt: ts,
    updatedAt: ts,
  );

  DayTask task(
    String id,
    String title, {
    required DateTime date,
    int? start,
    int duration = 60,
    TaskKind kind = TaskKind.fixed,
    LabelModel? label,
  }) => DayTask(
    id: id,
    title: title,
    kind: kind,
    date: date,
    startMinute: start,
    durationMin: duration,
    label: label,
  );

  group('DumpReviewSummary.forToday (fit against free slots)', () {
    final tomorrow = DateTime.utc(2026, 12, 16);
    final tasks = [
      task('work', 'Work', date: today, start: 9 * 60, duration: 6 * 60),
      task('dinner', 'Dinner', date: today, start: 20 * 60 + 30),
      // Sleep from 11 PM tonight, stored on tomorrow.
      task('sleep', 'Sleep', date: tomorrow, start: -60, duration: 480),
    ];
    final durations = {'Gym': 60, 'Read': 30, 'Taxes': 400};
    final dumps = [
      dump('taxes', 'Taxes', dueDate: DateTime.utc(2026, 12, 16)),
      dump('call', 'Call mom', sortOrder: 1),
      dump('gym', 'Gym', sortOrder: 2),
      dump('read', 'Read', sortOrder: 3, dueDate: DateTime.utc(2026, 12, 18)),
      dump('done', 'Done', clearedAt: ts),
    ];

    DumpReviewSummary build({int nowMinute = 14 * 60}) =>
        DumpReviewSummary.forToday(
          today: today,
          nowMinute: nowMinute,
          tasks: tasks,
          dumpTasks: dumps,
          durationResolver: (d) => durations[d.title],
        );

    test('names the largest remaining slot and counts tasks that fit', () {
      final summary = build();
      expect(summary.slot, const FreeSlot(startMinute: 900, endMinute: 1230));
      expect(summary.waitingCount, 4);
      expect(summary.fittingIds, {'gym', 'read'});
      expect(summary.fittingCount, 2);
    });

    test('ignores free time that already passed', () {
      // At 9:15 PM only 9:30–11 PM (90 min) is left: Gym and Read still fit.
      final late = build(nowMinute: 21 * 60 + 15);
      expect(late.slot, const FreeSlot(startMinute: 1290, endMinute: 1380));
      expect(late.fittingIds, {'gym', 'read'});
      // At 10:45 PM only 15 min is left: nothing fits.
      final later = build(nowMinute: 22 * 60 + 45);
      expect(later.fittingCount, 0);
    });

    test('review order: fitting first, then due date, then list order', () {
      expect(build().queue.map((d) => d.id), ['read', 'gym', 'taxes', 'call']);
    });
  });

  test('orderDumpReviewQueue skips cleared and deleted tasks', () {
    final queue = orderDumpReviewQueue([
      dump('a', 'A', sortOrder: 2),
      dump('b', 'B', clearedAt: ts),
      dump('c', 'C', sortOrder: 1),
    ], const {});
    expect(queue.map((d) => d.id), ['c', 'a']);
  });

  test('DumpReviewSummary.forWeek matches against the rest of the week', () {
    final summary = DumpReviewSummary.forWeek(
      today: today,
      weekEnd: DateTime.utc(2026, 12, 20),
      tasks: const <DayTask>[],
      dumpTasks: [dump('gym', 'Gym')],
      durationResolver: (_) => 90,
    );
    expect(summary.scope, DumpReviewScope.week);
    expect(summary.fittingIds, {'gym'});
    expect(summary.slot, isNull);
  });

  group('by when', () {
    test('"This week" stores the last day of the planning week', () {
      expect(
        dumpThisWeekDueDate(today, WeekStart.monday),
        DateTime.utc(2026, 12, 20),
      );
      expect(
        dumpThisWeekDueDate(today, WeekStart.sunday),
        DateTime.utc(2026, 12, 19),
      );
      // On the last day itself it's still today.
      expect(
        dumpThisWeekDueDate(DateTime.utc(2026, 12, 20), WeekStart.monday),
        DateTime.utc(2026, 12, 20),
      );
    });

    test('DumpCaptureHints resolves the stored due date', () {
      const none = DumpCaptureHints.empty;
      expect(none.dueDate(today, WeekStart.monday), isNull);
      final week = none.withByWhen(DumpByWhen.thisWeek);
      expect(week.dueDate(today, WeekStart.monday), DateTime.utc(2026, 12, 20));
      final picked = none
          .withWhen(DumpWhenSlot.evening)
          .withByWhen(
            DumpByWhen.pickDate,
            pickedDate: DateTime.utc(2027, 1, 4),
          );
      expect(picked.whenSlot, DumpWhenSlot.evening);
      expect(picked.dueDate(today, WeekStart.monday), DateTime.utc(2027, 1, 4));
      expect(picked.withByWhen(DumpByWhen.none).pickedDate, isNull);
    });

    test('overdue is calculated and tagged calmly', () {
      final due = dump('a', 'A', dueDate: DateTime.utc(2026, 12, 14));
      expect(isDumpOverdue(due, today), isTrue);
      expect(formatDumpByWhenTag(due, today), 'Was due Mon, 14 Dec');
      final dueToday = dump('b', 'B', dueDate: today);
      expect(isDumpOverdue(dueToday, today), isFalse);
      expect(formatDumpByWhenTag(dueToday, today), 'By Tue, 15 Dec');
      expect(formatDumpByWhenTag(dump('c', 'C'), today), isNull);
    });
  });

  group('evening dump', () {
    final sleepLabel = LabelModel(
      id: 'l',
      userId: 'u',
      name: 'Sleep',
      colourKey: 'blue',
      createdAt: ts,
      updatedAt: ts,
    );

    test('detects Fixed tasks titled or labelled Sleep', () {
      expect(isSleepTask(task('a', ' sleep ', date: today, start: 0)), isTrue);
      expect(
        isSleepTask(task('b', 'Night', date: today, label: sleepLabel)),
        isTrue,
      );
      expect(
        isSleepTask(
          task('c', 'Sleep', date: today, kind: TaskKind.flexible, start: 0),
        ),
        isFalse,
      );
      expect(isSleepTask(task('d', 'Sleep in', date: today)), isFalse);
    });

    test('prompts 30 min before the earliest Sleep each evening', () {
      final prompts = eveningDumpPrompts([
        // 11 PM tonight, stored tomorrow with a negative start.
        task('s1', 'Sleep', date: DateTime.utc(2026, 12, 16), start: -60),
        // A later nap the same evening is ignored.
        task('s2', 'Sleep', date: today, start: 23 * 60 + 30, duration: 30),
        // 10 PM on the 16th.
        task('s3', 'Sleep', date: DateTime.utc(2026, 12, 16), start: 22 * 60),
        task('untimed', 'Sleep', date: today),
        task('gym', 'Gym', date: today, start: 21 * 60),
      ]);
      expect(prompts, hasLength(2));
      expect(prompts[0].fireAt, DateTime(2026, 12, 15, 22, 30));
      expect(prompts[0].sleepStart, DateTime(2026, 12, 15, 23));
      expect(prompts[0].eveningDate, today);
      expect(prompts[1].fireAt, DateTime(2026, 12, 16, 21, 30));
    });

    test('active only between the prompt and Sleep start', () {
      final tasks = [task('s', 'Sleep', date: today, start: 22 * 60)];
      expect(
        activeEveningDumpPrompt(tasks, DateTime(2026, 12, 15, 21, 29)),
        isNull,
      );
      expect(
        activeEveningDumpPrompt(tasks, DateTime(2026, 12, 15, 21, 30)),
        isNotNull,
      );
      expect(
        activeEveningDumpPrompt(tasks, DateTime(2026, 12, 15, 22)),
        isNull,
      );
      expect(
        nextEveningDumpPrompt(tasks, DateTime(2026, 12, 15, 20))?.fireMinute,
        21 * 60 + 30,
      );
    });
  });
}
