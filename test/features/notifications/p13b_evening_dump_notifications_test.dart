import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/notifications/data/notification_scheduler_service.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_schedule_planner.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/powersync.dart';

import 'fake_notification_adapter.dart';

void main() {
  // Tue 15 Dec 2026, 6 AM UTC (profile time zone defaults to UTC).
  final clock = FakeClock(DateTime.utc(2026, 12, 15, 6));
  const planner = NotificationSchedulePlanner();
  const settings = NotificationSettings(
    morningEnabled: false,
    eveningEnabled: false,
    notifyTaskDefaultMin: null,
  );

  List<DayTask> nightlySleep({int start = 22 * 60}) => [
    for (var i = 0; i < 9; i++)
      DayTask(
        id: 'sleep-$i',
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 15 + i),
        startMinute: start,
        durationMin: 480,
      ),
  ];

  List<PlannedNotification> eveningDumps(List<PlannedNotification> all) =>
      all.where((n) => n.kind == NotificationKind.eveningDump).toList();

  group('NotificationSchedulePlanner evening dump', () {
    test(
      'schedules one prompt 30 min before Sleep for the next 7 evenings',
      () {
        final planned = eveningDumps(
          planner.plan(
            clock: clock,
            settings: settings,
            tasks: nightlySleep(),
            todos: const <TodoModel>[],
          ),
        );
        expect(planned, hasLength(7));
        expect(planned.first.fireAtUtc, DateTime.utc(2026, 12, 15, 21, 30));
        expect(planned.last.fireAtUtc, DateTime.utc(2026, 12, 21, 21, 30));
        expect(planned.first.body, 'Anything on your mind for tomorrow?');
        expect(planned.first.body, isNot(contains('sleep')));
        expect(planned.first.payload.toRouteLocation(), '/dump?evening=1');
        expect(planned.map((n) => n.id).toSet(), hasLength(7));
        expect(
          planned.every((n) => PlanBNotificationIds.isOwnedId(n.id)),
          isTrue,
        );
      },
    );

    test('skips tonight once the prompt time has passed', () {
      final late = FakeClock(DateTime.utc(2026, 12, 15, 21, 45));
      final planned = eveningDumps(
        planner.plan(
          clock: late,
          settings: settings,
          tasks: nightlySleep(),
          todos: const <TodoModel>[],
        ),
      );
      expect(planned.first.fireAtUtc, DateTime.utc(2026, 12, 16, 21, 30));
    });

    test('off in Settings, on web, or without a Sleep task: none', () {
      List<PlannedNotification> run({
        NotificationSettings s = settings,
        bool includeEveningDump = true,
        List<DayTask>? tasks,
      }) => eveningDumps(
        planner.plan(
          clock: clock,
          settings: s,
          tasks: tasks ?? nightlySleep(),
          todos: const <TodoModel>[],
          includeEveningDump: includeEveningDump,
        ),
      );

      expect(run(s: settings.copyWith(eveningDumpEnabled: false)), isEmpty);
      expect(run(includeEveningDump: false), isEmpty);
      expect(
        run(
          tasks: [
            DayTask(
              id: 'bed',
              title: 'Bedtime reading',
              kind: TaskKind.fixed,
              date: DateTime.utc(2026, 12, 15),
              startMinute: 22 * 60,
              durationMin: 30,
            ),
          ],
        ),
        isEmpty,
      );
    });

    test('payload round-trips', () {
      final payload = NotificationPayload.eveningDump(
        date: DateTime.utc(2026, 12, 15),
      );
      expect(NotificationPayload.tryDecode(payload.encode()), payload);
    });
  });

  group('NotificationSchedulerService evening dump (real SQLite)', () {
    const userId = '00000000-0000-4000-8000-000000000001';
    late Directory tempDir;
    late PowerSyncDatabase db;
    late ProfileRepository profileRepo;
    late TaskRepository taskRepo;
    late TodoRepository todoRepo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('planb_p13b_');
      db = await openPlanBDatabase(
        pathOverride: p.join(tempDir.path, 'p13b.db'),
      );
      profileRepo = ProfileRepository(database: db, clock: clock);
      taskRepo = TaskRepository(database: db, clock: clock);
      todoRepo = TodoRepository(database: db, clock: clock);
      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Saba',
        onboardingDone: true,
      );
    });

    tearDown(() async {
      await db.close();
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    NotificationSchedulerService service(
      FakeNotificationPlatformAdapter adapter,
    ) => NotificationSchedulerService(
      adapter: adapter,
      clock: clock,
      loadSettings: () async => NotificationSettings.fromProfile(
        await profileRepo.getProfile(userId),
      ),
      loadTasks: taskRepo.getRange,
      loadTodos: todoRepo.getActiveTodos,
    );

    List<DateTime> pendingEveningDumps(FakeNotificationPlatformAdapter a) =>
        a.scheduled.values
            .map((r) => r.notification)
            .where((n) => n.kind == NotificationKind.eveningDump)
            .map((n) => n.fireAtUtc)
            .toList()
          ..sort();

    test(
      'reschedules when the Sleep task moves and when toggled off',
      () async {
        final adapter = FakeNotificationPlatformAdapter();
        addTearDown(adapter.dispose);
        final svc = service(adapter);

        final sleep = await taskRepo.createTask(
          userId: userId,
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 16),
          startMinute: -60, // 11 PM on the 15th
          durationMin: 480,
        );
        await svc.reschedule();
        expect(pendingEveningDumps(adapter), [
          DateTime.utc(2026, 12, 15, 22, 30),
        ]);

        await taskRepo.updateTask(sleep.copyWith(startMinute: -90));
        await svc.reschedule();
        expect(pendingEveningDumps(adapter), [DateTime.utc(2026, 12, 15, 22)]);

        await profileRepo.updateEveningDumpEnabled(
          userId: userId,
          enabled: false,
        );
        await svc.reschedule();
        expect(pendingEveningDumps(adapter), isEmpty);
      },
    );

    test('nothing scheduled without permission or on web', () async {
      await taskRepo.createTask(
        userId: userId,
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 15),
        startMinute: 22 * 60,
        durationMin: 480,
      );

      final denied = FakeNotificationPlatformAdapter(
        initialPermission: const NotificationPermissionSnapshot(
          status: NotificationPermissionStatus.denied,
        ),
      );
      addTearDown(denied.dispose);
      await service(denied).reschedule();
      expect(pendingEveningDumps(denied), isEmpty);

      final web = FakeNotificationPlatformAdapter(
        initialPermission: const NotificationPermissionSnapshot(
          status: NotificationPermissionStatus.granted,
          isWeb: true,
        ),
      );
      addTearDown(web.dispose);
      await service(web).reschedule();
      expect(pendingEveningDumps(web), isEmpty);
    });
  });
}
