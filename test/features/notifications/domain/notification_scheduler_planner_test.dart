import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_schedule_planner.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';

void main() {
  const planner = NotificationSchedulePlanner();
  const recurrenceEngine = RruleRecurrenceEngine();
  final createdAt = DateTime.utc(2026, 12);

  TodoModel makeTodo({
    required String id,
    required DateTime date,
    String title = 'Buy milk',
    DateTime? doneAt,
    DateTime? deletedAt,
  }) {
    return TodoModel(
      id: id,
      userId: 'user-1',
      title: title,
      date: dateOnly(date),
      doneAt: doneAt,
      deletedAt: deletedAt,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  group('NotificationSettings & SQL time helpers', () {
    test('parses and formats SQL TIME strings with safe fallbacks', () {
      expect(parseSqlTimeToMinuteOfDay('08:00:00', fallback: 0), 8 * 60);
      expect(parseSqlTimeToMinuteOfDay('20:30:00', fallback: 0), 20 * 60 + 30);
      expect(parseSqlTimeToMinuteOfDay('07:15', fallback: 0), 7 * 60 + 15);
      expect(parseSqlTimeToMinuteOfDay('bad', fallback: 480), 480);
      expect(parseSqlTimeToMinuteOfDay('25:00:00', fallback: 480), 480);

      expect(formatMinuteOfDayToSqlTime(8 * 60), '08:00:00');
      expect(formatMinuteOfDayToSqlTime(20 * 60 + 45), '20:45:00');
      expect(formatMinuteOfDayToSqlTime(0), '00:00:00');
    });

    test('resolves defaults and nullable task default from ProfileModel', () {
      final profile = ProfileModel(
        id: 'u1',
        userId: 'u1',
        timeZone: 'Asia/Kolkata',
        notifyTaskDefaultMin: null,
        notifyMorningTime: '07:30:00',
        notifyEveningEnabled: false,
        notifyEveningTime: '21:15:00',
        createdAt: createdAt,
        updatedAt: createdAt,
      );
      final settings = NotificationSettings.fromProfile(profile);
      expect(settings.taskRemindersEnabled, isFalse);
      expect(settings.notifyTaskDefaultMin, isNull);
      expect(settings.morningEnabled, isTrue);
      expect(settings.morningHour, 7);
      expect(settings.morningMinute, 30);
      expect(settings.eveningEnabled, isFalse);
      expect(settings.eveningHour, 21);
      expect(settings.eveningMinute, 15);
      expect(settings.timeZone, 'Asia/Kolkata');
    });
  });

  group('NotificationPayload', () {
    test('round-trips JSON cleanly without storing titles and maps routes', () {
      final taskPayload = NotificationPayload.task(
        taskId: 'series-1_2026-12-15',
        date: DateTime.utc(2026, 12, 15),
      );
      final encoded = taskPayload.encode();
      expect(encoded, isNot(contains('Gym')));
      final decoded = NotificationPayload.tryDecode(encoded);
      expect(decoded, taskPayload);
      expect(
        decoded!.toRouteLocation(),
        '/task/series-1_2026-12-15?date=2026-12-15',
      );

      final morning = NotificationPayload.morning(
        date: DateTime.utc(2026, 12, 15),
      );
      expect(NotificationPayload.tryDecode(morning.encode()), morning);
      expect(morning.toRouteLocation(), '/home');

      final evening = NotificationPayload.evening(
        date: DateTime.utc(2026, 12, 15),
      );
      expect(NotificationPayload.tryDecode(evening.encode()), evening);
      expect(evening.toRouteLocation(), '/todo');

      expect(NotificationPayload.tryDecode(null), isNull);
      expect(NotificationPayload.tryDecode(''), isNull);
      expect(NotificationPayload.tryDecode('{invalid'), isNull);
      expect(NotificationPayload.tryDecode('{"type":"task"}'), isNull);
      expect(
        NotificationPayload.tryDecode('{"type":"unknown","date":"2026-12-15"}'),
        isNull,
      );
    });
  });

  group('NotificationSchedulePlanner', () {
    test(
      'schedules a full 7-day week with repeats, single edits, cancellations, '
      'untimed skipped, and off reminders skipped',
      () {
        // Tuesday 2026-12-15 06:00 UTC -> window covers Dec 15..Dec 21.
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 6));
        final range = planner.taskQueryRange(DateTime.utc(2026, 12, 15));
        expect(range.from, DateTime.utc(2026, 12, 15));
        expect(range.to, DateTime.utc(2026, 12, 22));

        // Mon/Wed/Fri repeating Gym at 07:00 (remind 10 min before -> 06:50).
        // Within Dec 15 (Tue)..Dec 21 (Mon): Wed Dec 16, Fri Dec 18, Mon 21.
        final gymSeries = TaskSeriesModel(
          id: 'series-gym',
          userId: 'user-1',
          title: 'Gym',
          kind: TaskKind.fixed,
          startMinute: 7 * 60,
          durationMin: 60,
          rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
          startsOn: DateTime.utc(2026, 12, 14),
          remindOffsetMin: 10,
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        // Cancel Friday Dec 18 occurrence; move Wednesday Dec 16 to 09:00 with
        // 15 min reminder ("Gym · Leg day").
        final exceptions = <TaskModel>[
          TaskModel(
            id: 'exc-fri-cancel',
            userId: 'user-1',
            title: 'Gym',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 18),
            startMinute: 7 * 60,
            durationMin: 60,
            remindOffsetMin: 10,
            seriesId: gymSeries.id,
            occurrenceDate: DateTime.utc(2026, 12, 18),
            isCancelled: true,
            createdAt: createdAt,
            updatedAt: createdAt,
          ),
          TaskModel(
            id: 'exc-wed-edit',
            userId: 'user-1',
            title: 'Gym Leg Day',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 16),
            startMinute: 9 * 60,
            durationMin: 60,
            remindOffsetMin: 15,
            seriesId: gymSeries.id,
            occurrenceDate: DateTime.utc(2026, 12, 16),
            createdAt: createdAt,
            updatedAt: createdAt,
          ),
        ];

        final expandedSeries = recurrenceEngine.expandSeries(
          gymSeries,
          exceptions: exceptions,
          from: range.from,
          to: range.to,
        );

        final oneOffs = <DayTask>[
          // Timed Fixed with 0 min reminder ("At start").
          DayTask(
            id: 'task-standup',
            title: 'Standup',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 15),
            startMinute: 10 * 60,
            durationMin: 30,
            remindOffsetMin: 0,
          ),
          // Untimed task — MUST be skipped even if remindOffsetMin is set.
          DayTask(
            id: 'task-untimed',
            title: 'Read book',
            kind: TaskKind.flexible,
            date: DateTime.utc(2026, 12, 15),
            durationMin: 60,
            remindOffsetMin: 10,
          ),
          // Timed Flexible with off reminder (null) — MUST be skipped.
          DayTask(
            id: 'task-flex-off',
            title: 'Side project',
            kind: TaskKind.flexible,
            date: DateTime.utc(2026, 12, 15),
            startMinute: 15 * 60,
            durationMin: 120,
          ),
          // Timed Flexible with explicit 30 min reminder — MUST be scheduled.
          DayTask(
            id: 'task-flex-on',
            title: 'Call Mom',
            kind: TaskKind.flexible,
            date: DateTime.utc(2026, 12, 15),
            startMinute: 18 * 60,
            durationMin: 30,
            remindOffsetMin: 30,
          ),
        ];

        final planned = planner.plan(
          clock: clock,
          settings: const NotificationSettings(
            morningEnabled: false,
            eveningEnabled: false,
          ),
          tasks: <DayTask>[...expandedSeries, ...oneOffs],
          todos: const <TodoModel>[],
        );

        expect(planned, hasLength(4));
        expect(
          planned.map((n) => (n.fireAtUtc, n.body)).toList(),
          equals(<(DateTime, String)>[
            (DateTime.utc(2026, 12, 15, 10), 'Standup starts now'),
            (DateTime.utc(2026, 12, 15, 17, 30), 'Call Mom starts in 30 min'),
            (DateTime.utc(2026, 12, 16, 8, 45), 'Gym Leg Day starts in 15 min'),
            (DateTime.utc(2026, 12, 21, 6, 50), 'Gym starts in 10 min'),
          ]),
        );

        // Friday Dec 18 cancelled occurrence was skipped, untimed skipped,
        // Flexible-off skipped.
        expect(
          planned.every((n) => PlanBNotificationIds.isOwnedId(n.id)),
          isTrue,
        );
      },
    );

    test(
      'handles midnight-crossing tasks (evening before + day+7 boundary)',
      () {
        // Today is Tue 2026-12-15 06:00 UTC. Window ends Tue 2026-12-22 00:00.
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 6));

        final tasks = <DayTask>[
          // Stored on Dec 16 with startMinute = -60 (11:00 PM on Dec 15).
          // Reminder 10 min before -> Dec 15 22:50 UTC!
          DayTask(
            id: 'sleep-dec16',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 16),
            startMinute: -60,
            durationMin: 480,
            remindOffsetMin: 10,
          ),
          // Stored on Dec 22 (today + 7) with startMinute = -60 (11:00 PM on
          // Dec 21, inside the 7-day window!). Reminder -> Dec 21 22:50 UTC.
          DayTask(
            id: 'sleep-dec22',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 22),
            startMinute: -60,
            durationMin: 480,
            remindOffsetMin: 10,
          ),
          // Stored on Dec 15 with startMinute = -60 (11:00 PM on Dec 14) -> in
          // the past, MUST be skipped.
          DayTask(
            id: 'sleep-dec15-past',
            title: 'Sleep',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 15),
            startMinute: -60,
            durationMin: 480,
            remindOffsetMin: 10,
          ),
        ];

        final planned = planner.plan(
          clock: clock,
          settings: const NotificationSettings(
            morningEnabled: false,
            eveningEnabled: false,
            eveningDumpEnabled: false,
          ),
          tasks: tasks,
          todos: const <TodoModel>[],
        );

        expect(planned, hasLength(2));
        expect(planned[0].fireAtUtc, DateTime.utc(2026, 12, 15, 22, 50));
        expect(planned[0].body, 'Sleep starts in 10 min');
        expect(
          planned[0].payload.toRouteLocation(),
          '/task/sleep-dec16?date=2026-12-16',
        );
        expect(planned[1].fireAtUtc, DateTime.utc(2026, 12, 21, 22, 50));
      },
    );

    test('computes Morning plan copy from DayBudget and skips past times', () {
      // 2026-12-15 07:00 UTC (before 08:00 morning plan).
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 7));

      final tasks = <DayTask>[
        // Today (Dec 15): 6h Fixed + 3h Flexible -> 15h Available.
        DayTask(
          id: 'fixed-1',
          title: 'Work',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 15),
          startMinute: 9 * 60,
          durationMin: 6 * 60,
        ),
        DayTask(
          id: 'flex-1',
          title: 'Reading',
          kind: TaskKind.flexible,
          date: DateTime.utc(2026, 12, 15),
          durationMin: 3 * 60,
        ),
        // Midnight-crossing sleep stored on Dec 16 counts on Dec 16,
        // NOT Dec 15.
        DayTask(
          id: 'sleep-16',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 16),
          startMinute: -60,
          durationMin: 8 * 60,
        ),
      ];

      final planned = planner.plan(
        clock: clock,
        settings: const NotificationSettings(
          notifyTaskDefaultMin: null,
          eveningEnabled: false,
          eveningDumpEnabled: false,
        ),
        tasks: tasks,
        todos: const <TodoModel>[],
      );

      expect(planned, hasLength(7));
      expect(planned[0].fireAtUtc, DateTime.utc(2026, 12, 15, 8));
      expect(
        planned[0].body,
        'You have 6h Fixed, 3h Flexible and 15h Available today.',
      );
      expect(planned[0].payload.toRouteLocation(), '/home');

      expect(planned[1].fireAtUtc, DateTime.utc(2026, 12, 16, 8));
      expect(
        planned[1].body,
        'You have 8h Fixed, 0h Flexible and 16h Available today.',
      );

      // If clock is 08:05 UTC, today's 08:00 morning plan is skipped (6 left).
      final afterMorning = planner.plan(
        clock: FixedClock(DateTime.utc(2026, 12, 15, 8, 5)),
        settings: const NotificationSettings(
          notifyTaskDefaultMin: null,
          eveningEnabled: false,
          eveningDumpEnabled: false,
        ),
        tasks: tasks,
        todos: const <TodoModel>[],
      );
      expect(afterMorning, hasLength(6));
      expect(afterMorning.first.fireAtUtc, DateTime.utc(2026, 12, 16, 8));
    });

    test(
      'schedules Evening todo nudge only when unticked todos exist on that day',
      () {
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 10));
        final todos = <TodoModel>[
          // 3 open todos today (Dec 15).
          makeTodo(id: 't1', date: DateTime.utc(2026, 12, 15)),
          makeTodo(id: 't2', date: DateTime.utc(2026, 12, 15)),
          makeTodo(id: 't3', date: DateTime.utc(2026, 12, 15)),
          // Ticked & deleted today -> ignored.
          makeTodo(
            id: 't4',
            date: DateTime.utc(2026, 12, 15),
            doneAt: DateTime.utc(2026, 12, 15, 9),
          ),
          makeTodo(
            id: 't5',
            date: DateTime.utc(2026, 12, 15),
            deletedAt: DateTime.utc(2026, 12, 15, 9),
          ),
          // 1 open todo tomorrow (Dec 16) -> singular copy.
          makeTodo(id: 't6', date: DateTime.utc(2026, 12, 16)),
          // Dec 17 has only a ticked todo -> NO evening nudge!
          makeTodo(
            id: 't7',
            date: DateTime.utc(2026, 12, 17),
            doneAt: DateTime.utc(2026, 12, 15, 9),
          ),
          // Overdue todo from yesterday (Dec 14) -> ignored for today's count.
          makeTodo(id: 't-old', date: DateTime.utc(2026, 12, 14)),
        ];

        final planned = planner.plan(
          clock: clock,
          settings: const NotificationSettings(
            notifyTaskDefaultMin: null,
            morningEnabled: false,
          ),
          tasks: const <DayTask>[],
          todos: todos,
        );

        expect(planned, hasLength(2));
        expect(planned[0].fireAtUtc, DateTime.utc(2026, 12, 15, 20));
        expect(planned[0].body, '3 todos still open today.');
        expect(planned[0].payload.toRouteLocation(), '/todo');

        expect(planned[1].fireAtUtc, DateTime.utc(2026, 12, 16, 20));
        expect(planned[1].body, '1 todo still open today.');
      },
    );

    test('never schedules more than 60 pending notifications and keeps the 60 '
        'soonest with unique owned IDs', () {
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 6));
      final tasks = <DayTask>[];
      final todos = <TodoModel>[];

      // 7 days x 15 timed tasks = 105 task reminders + 7 morning + 7 evening
      // = 119 candidates!
      for (var d = 0; d < 7; d++) {
        final day = DateTime.utc(2026, 12, 15 + d);
        todos.add(makeTodo(id: 'todo-$d', date: day));
        for (var slot = 0; slot < 15; slot++) {
          tasks.add(
            DayTask(
              id: 'task-$d-$slot',
              title: 'Block $d-$slot',
              kind: TaskKind.fixed,
              date: day,
              startMinute: (7 + slot) * 60,
              durationMin: 45,
              remindOffsetMin: 10,
            ),
          );
        }
      }

      final planned = planner.plan(
        clock: clock,
        settings: const NotificationSettings(),
        tasks: tasks,
        todos: todos,
      );

      expect(planned.length, 60);
      expect(
        planned.length,
        lessThanOrEqualTo(NotificationSchedulePlanner.maxPendingNotifications),
      );

      // Strictly sorted chronologically and all IDs unique & owned.
      final ids = <int>{};
      for (var i = 0; i < planned.length; i++) {
        expect(PlanBNotificationIds.isOwnedId(planned[i].id), isTrue);
        expect(ids.add(planned[i].id), isTrue);
        if (i > 0) {
          expect(
            planned[i].fireAtUtc.isBefore(planned[i - 1].fireAtUtc),
            isFalse,
          );
        }
      }
    });

    test('respects profile timezone (Asia/Kolkata +05:30 and DST)', () {
      // 2026-12-15 07:00 IST = 2026-12-15 01:30 UTC.
      final clock = FixedClock(DateTime.utc(2026, 12, 15, 1, 30));
      final planned = planner.plan(
        clock: clock,
        settings: const NotificationSettings(
          timeZone: 'Asia/Kolkata',
          eveningEnabled: false,
        ),
        tasks: <DayTask>[
          DayTask(
            id: 'gym-ist',
            title: 'Gym',
            kind: TaskKind.fixed,
            date: DateTime.utc(2026, 12, 15),
            startMinute: 9 * 60,
            durationMin: 60,
            remindOffsetMin: 10,
          ),
        ],
        todos: const <TodoModel>[],
      );

      // Morning 08:00 IST -> 02:30 UTC; Gym 08:50 IST -> 03:20 UTC.
      expect(planned[0].kind, NotificationKind.morning);
      expect(planned[0].fireAtUtc, DateTime.utc(2026, 12, 15, 2, 30));
      expect(planned[1].kind, NotificationKind.task);
      expect(planned[1].fireAtUtc, DateTime.utc(2026, 12, 15, 3, 20));
    });

    test(
      'global task reminders off skips tasks while keeping daily nudges',
      () {
        final clock = FixedClock(DateTime.utc(2026, 12, 15, 6));
        final planned = planner.plan(
          clock: clock,
          settings: const NotificationSettings(notifyTaskDefaultMin: null),
          tasks: <DayTask>[
            DayTask(
              id: 'fixed-1',
              title: 'Gym',
              kind: TaskKind.fixed,
              date: DateTime.utc(2026, 12, 15),
              startMinute: 9 * 60,
              durationMin: 60,
              remindOffsetMin: 10,
            ),
          ],
          todos: <TodoModel>[
            makeTodo(id: 'todo-1', date: DateTime.utc(2026, 12, 15)),
          ],
        );

        expect(planned.where((n) => n.kind == NotificationKind.task), isEmpty);
        expect(
          planned.where((n) => n.kind == NotificationKind.morning),
          hasLength(7),
        );
        expect(
          planned.where((n) => n.kind == NotificationKind.evening),
          hasLength(1),
        );
      },
    );
  });
}
