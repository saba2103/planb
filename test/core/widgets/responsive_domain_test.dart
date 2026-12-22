import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/calendar/domain/calendar_week_snapshot.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_filter.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';

void main() {
  group('planBWindowClassForWidth', () {
    test('maps phone (< 600), tablet (600..1024), desktop (> 1024)', () {
      expect(planBWindowClassForWidth(320), PlanBWindowClass.phone);
      expect(planBWindowClassForWidth(390), PlanBWindowClass.phone);
      expect(planBWindowClassForWidth(599.9), PlanBWindowClass.phone);
      expect(planBWindowClassForWidth(600), PlanBWindowClass.tablet);
      expect(planBWindowClassForWidth(834), PlanBWindowClass.tablet);
      expect(planBWindowClassForWidth(1024), PlanBWindowClass.tablet);
      expect(planBWindowClassForWidth(1024.1), PlanBWindowClass.desktop);
      expect(planBWindowClassForWidth(1440), PlanBWindowClass.desktop);
    });
  });

  group('planBRouteTitleForPath', () {
    test('returns human-readable titles for every route', () {
      expect(planBRouteTitleForPath('/home'), 'Home \u00B7 PlanB');
      expect(planBRouteTitleForPath('/calendar'), 'Calendar \u00B7 PlanB');
      expect(
        planBRouteTitleForPath('/calendar/2026-12-15'),
        'Calendar \u00B7 PlanB',
      );
      expect(planBRouteTitleForPath('/charts'), 'Charts \u00B7 PlanB');
      expect(planBRouteTitleForPath('/todo'), 'Todo \u00B7 PlanB');
      expect(planBRouteTitleForPath('/dump'), 'Task Dump \u00B7 PlanB');
      expect(planBRouteTitleForPath('/task/new'), 'New Task \u00B7 PlanB');
      expect(
        planBRouteTitleForPath('/task/abc/edit'),
        'Edit Task \u00B7 PlanB',
      );
      expect(planBRouteTitleForPath('/task/abc'), 'Task Detail \u00B7 PlanB');
      expect(planBRouteTitleForPath('/settings'), 'Settings \u00B7 PlanB');
      expect(planBRouteTitleForPath('/settings/labels'), 'Labels \u00B7 PlanB');
      expect(
        planBRouteTitleForPath('/settings/routine'),
        'Daily Routine \u00B7 PlanB',
      );
      expect(
        planBRouteTitleForPath('/settings/appearance'),
        'Appearance \u00B7 PlanB',
      );
      expect(
        planBRouteTitleForPath('/settings/delete-account'),
        'Delete Account \u00B7 PlanB',
      );
      expect(planBRouteTitleForPath('/auth'), 'Sign in \u00B7 PlanB');
      expect(planBRouteTitleForPath('/onboarding'), 'Welcome \u00B7 PlanB');
    });
  });

  group('CalendarWeekSnapshot', () {
    final now = DateTime.utc(2026, 12, 15, 10);
    final workLabel = LabelModel(
      id: 'lbl-work',
      userId: 'u1',
      name: 'Work',
      colourKey: 'blue',
      createdAt: now,
      updatedAt: now,
    );
    final healthLabel = LabelModel(
      id: 'lbl-health',
      userId: 'u1',
      name: 'Health',
      colourKey: 'pink',
      sortOrder: 1,
      createdAt: now,
      updatedAt: now,
    );

    test('computes Monday anchor and formats week ranges cleanly', () {
      // Tue 15 Dec 2026 -> Mon 14 Dec 2026
      final firstDay = calendarWeekStart(DateTime.utc(2026, 12, 15));
      expect(firstDay, DateTime.utc(2026, 12, 14));
      expect(formatCalendarWeekRange(firstDay), '14 \u2013 20 December 2026');

      // Cross-month week
      expect(
        formatCalendarWeekRange(DateTime.utc(2026, 11, 30)),
        '30 Nov \u2013 6 Dec 2026',
      );

      // Cross-year week
      expect(
        formatCalendarWeekRange(DateTime.utc(2026, 12, 28)),
        '28 Dec 2026 \u2013 3 Jan 2027',
      );
    });

    test('builds 7 day columns with distinct label dots', () {
      final tuesday = DateTime.utc(2026, 12, 15);
      final week = CalendarWeekSnapshot.build(
        anchorDate: tuesday,
        tasks: <DayTask>[
          DayTask(
            id: 't1',
            title: 'Deep work',
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 9 * 60,
            durationMin: 180,
            label: workLabel,
          ),
          DayTask(
            id: 't2',
            title: 'Review PRs',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 14 * 60,
            durationMin: 60,
            label: workLabel,
          ),
          DayTask(
            id: 't3',
            title: 'Gym',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 18 * 60,
            durationMin: 60,
            label: healthLabel,
          ),
        ],
      );

      expect(week.days.length, 7);
      expect(week.firstDay, DateTime.utc(2026, 12, 14));
      final tueCol = week.columnForDate(tuesday);
      expect(tueCol, isNotNull);
      expect(tueCol!.dotColourKeys, <String?>['blue', 'pink']);
      expect(tueCol.snapshot.timedTasks.length, 3);
    });
  });

  group('TodoFilter & TodoWeekSummary', () {
    final today = DateTime.utc(2026, 12, 15);
    final created = DateTime.utc(2026, 12, 10, 8);
    TodoModel makeTodo(String id, DateTime date, {bool done = false}) {
      return TodoModel(
        id: id,
        userId: 'u1',
        title: 'Todo $id',
        date: date,
        doneAt: done ? created : null,
        createdAt: created,
        updatedAt: created,
      );
    }

    test('filters All, Today, Overdue, Upcoming, Done and summarizes week', () {
      final snapshot = TodoListSnapshot.build(
        today: today,
        todos: <TodoModel>[
          makeTodo('overdue', DateTime.utc(2026, 12, 13)),
          makeTodo('today-open', today),
          makeTodo('today-done', today, done: true),
          makeTodo('tomorrow', DateTime.utc(2026, 12, 16)),
        ],
      );

      final summary = TodoWeekSummary.fromSnapshot(snapshot, today: today);
      expect(summary.todayDoneCount, 1);
      expect(summary.todayTotalCount, 2);
      expect(summary.doneCount, 1);
      expect(summary.openCount, 2); // today-open + tomorrow (both in Mon..Sun)
      expect(summary.overdueCount, 1);

      expect(
        filterTodoGroups(
          snapshot,
          filter: TodoDesktopFilter.all,
          today: today,
        ).length,
        3,
      );
      expect(
        filterTodoGroups(
          snapshot,
          filter: TodoDesktopFilter.today,
          today: today,
        ).single.todos.length,
        2,
      );
      expect(
        filterTodoGroups(
          snapshot,
          filter: TodoDesktopFilter.overdue,
          today: today,
        ).single.todos.single.id,
        'overdue',
      );
      expect(
        filterTodoGroups(
          snapshot,
          filter: TodoDesktopFilter.upcoming,
          today: today,
        ).single.todos.single.id,
        'tomorrow',
      );
      expect(
        filterTodoGroups(
          snapshot,
          filter: TodoDesktopFilter.done,
          today: today,
        ).single.todos.single.id,
        'today-done',
      );
    });
  });
}
