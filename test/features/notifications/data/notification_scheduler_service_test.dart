import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/notifications/data/notification_scheduler_service.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_settings.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/powersync.dart';

import '../fake_notification_adapter.dart';

class _FixedDatabaseNotifier extends ActivePowerSyncDatabase {
  _FixedDatabaseNotifier(this._db);

  final PowerSyncDatabase? _db;

  @override
  PowerSyncDatabase? build() => _db;

  @override
  Future<void> disconnectAndClear() async {}
}

void main() {
  const userId = '00000000-0000-4000-8000-000000000001';
  const testUser = AuthUser(
    id: userId,
    email: 'saba@planb.app',
    displayName: 'Saba',
  );
  final clock = FixedClock(DateTime.utc(2026, 12, 15, 6));

  late Directory tempDir;
  late PowerSyncDatabase db;
  late ProfileRepository profileRepo;
  late TaskRepository taskRepo;
  late TodoRepository todoRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('planb_notif_test_');
    final dbPath = p.join(tempDir.path, 'planb_notif.db');
    db = await openPlanBDatabase(pathOverride: dbPath);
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
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  NotificationSchedulerService buildService(
    FakeNotificationPlatformAdapter adapter,
  ) {
    return NotificationSchedulerService(
      adapter: adapter,
      clock: clock,
      loadSettings: () async => NotificationSettings.fromProfile(
        await profileRepo.getProfile(userId),
      ),
      loadTasks: taskRepo.getRange,
      loadTodos: todoRepo.getActiveTodos,
    );
  }

  group('NotificationSchedulerService (real SQLite)', () {
    test(
      'is idempotent, cancels ONLY PlanB owned IDs, and updates on task edit '
      'and delete',
      () async {
        final adapter = FakeNotificationPlatformAdapter(
          initialForeignPendingIds: const <int>[42, 999999],
        );
        addTearDown(adapter.dispose);
        final service = buildService(adapter);

        final gym = await taskRepo.createTask(
          userId: userId,
          title: 'Gym',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 15),
          startMinute: 9 * 60,
          durationMin: 60,
          remindOffsetMin: 10,
        );

        await service.reschedule();
        expect(adapter.pendingForeignIds, containsAll(<int>[42, 999999]));
        final initialTaskNotifs = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.task)
            .toList();
        expect(initialTaskNotifs, hasLength(1));
        expect(
          initialTaskNotifs.single.notification.body,
          'Gym starts in 10 min',
        );
        expect(
          initialTaskNotifs.single.notification.fireAtUtc,
          DateTime.utc(2026, 12, 15, 8, 50),
        );

        // Edit task start time & offset -> old owned reminder replaced.
        await taskRepo.updateTask(
          gym.copyWith(
            title: 'Morning Gym',
            startMinute: 11 * 60,
            remindOffsetMin: 15,
          ),
        );
        await service.reschedule();
        final editedTaskNotifs = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.task)
            .toList();
        expect(editedTaskNotifs, hasLength(1));
        expect(
          editedTaskNotifs.single.notification.body,
          'Morning Gym starts in 15 min',
        );
        expect(
          editedTaskNotifs.single.notification.fireAtUtc,
          DateTime.utc(2026, 12, 15, 10, 45),
        );

        // Delete task -> reminder removed completely; foreign IDs untouched!
        await taskRepo.softDeleteTask(gym.id);
        await service.reschedule();
        expect(
          adapter.scheduled.values.where(
            (r) => r.notification.kind == NotificationKind.task,
          ),
          isEmpty,
        );
        expect(adapter.pendingForeignIds, containsAll(<int>[42, 999999]));
        expect(
          adapter.cancelledIds.every(PlanBNotificationIds.isOwnedId),
          isTrue,
        );
      },
    );

    test(
      're-evaluates evening todo nudge as todos are added and ticked',
      () async {
        final adapter = FakeNotificationPlatformAdapter();
        addTearDown(adapter.dispose);
        final service = buildService(adapter);

        await service.reschedule();
        expect(
          adapter.scheduled.values.where(
            (r) => r.notification.kind == NotificationKind.evening,
          ),
          isEmpty,
        );

        final todo1 = await todoRepo.createTodo(
          userId: userId,
          title: 'Email accountant',
          date: DateTime.utc(2026, 12, 15),
        );
        final todo2 = await todoRepo.createTodo(
          userId: userId,
          title: 'Buy coffee',
          date: DateTime.utc(2026, 12, 15),
        );

        await service.reschedule();
        var evenings = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.evening)
            .toList();
        expect(evenings, hasLength(1));
        expect(evenings.single.notification.body, '2 todos still open today.');

        // Tick one todo -> count drops to 1.
        await todoRepo.toggleTodoDone(todo1.id, isDone: true);
        await service.reschedule();
        evenings = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.evening)
            .toList();
        expect(evenings, hasLength(1));
        expect(evenings.single.notification.body, '1 todo still open today.');

        // Tick remaining todo -> evening nudge cancelled!
        await todoRepo.toggleTodoDone(todo2.id, isDone: true);
        await service.reschedule();
        evenings = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.evening)
            .toList();
        expect(evenings, isEmpty);
      },
    );

    test(
      'falls back cleanly to inexact alarms when Android 14+ exact alarms are '
      'denied',
      () async {
        final adapter = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
            exactAlarmsGranted: false,
          ),
        );
        addTearDown(adapter.dispose);
        final service = buildService(adapter);

        await taskRepo.createTask(
          userId: userId,
          title: 'Dentist',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 15),
          startMinute: 14 * 60,
          durationMin: 60,
          remindOffsetMin: 10,
        );

        final planned = await service.reschedule();
        expect(planned, isNotEmpty);
        expect(
          adapter.scheduled.values.every((r) => !r.useExactAlarms),
          isTrue,
        );
      },
    );

    test(
      'NotificationCoordinator automatically reschedules when a change arrives '
      'from sync (direct SQLite update) and cancels on sign-out',
      () async {
        final adapter = FakeNotificationPlatformAdapter(
          initialForeignPendingIds: const <int>[777],
        );
        addTearDown(adapter.dispose);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            notificationPlatformAdapterProvider.overrideWithValue(adapter),
            activePowerSyncDatabaseProvider.overrideWith(
              () => _FixedDatabaseNotifier(db),
            ),
            authUserStreamProvider.overrideWith(
              (ref) => Stream<AuthUser?>.value(testUser),
            ),
          ],
        );
        addTearDown(container.dispose);

        // Activate coordinator with a live listener (matching
        // NotificationLifecycleHost's ref.watch in the widget tree).
        final coordSub = container.listen(
          notificationCoordinatorProvider,
          (_, _) {},
        );
        addTearDown(coordSub.close);
        await Future<void>.delayed(const Duration(milliseconds: 250));

        expect(
          adapter.scheduled.values.where(
            (r) => r.notification.kind == NotificationKind.task,
          ),
          isEmpty,
        );

        // Simulate a synced task arriving from another device via PowerSync
        // directly into local SQLite `tasks` table!
        final nowIso = clock.nowUtc().toIso8601String();
        await db.execute(
          '''
          INSERT INTO tasks (
            id, user_id, title, label_id, kind, date, start_minute,
            duration_min, remind_offset_min, series_id, occurrence_date,
            is_cancelled, created_at, updated_at, deleted_at
          ) VALUES (?, ?, ?, NULL, ?, ?, ?, ?, ?, NULL, NULL, 0, ?, ?, NULL)
          ''',
          <Object?>[
            'synced-task-1',
            userId,
            'Synced Standup',
            'fixed',
            '2026-12-15',
            10 * 60,
            30,
            10,
            nowIso,
            nowIso,
          ],
        );

        // Wait past coordinator's 120ms debounce.
        await Future<void>.delayed(const Duration(milliseconds: 300));

        final syncedNotifs = adapter.scheduled.values
            .where((r) => r.notification.kind == NotificationKind.task)
            .toList();
        expect(syncedNotifs, hasLength(1));
        expect(
          syncedNotifs.single.notification.body,
          'Synced Standup starts in 10 min',
        );

        // Update notification settings via NotificationSettingsController
        // (P09b API): preserves display_name/onboarding_done and reschedules!
        final settingsCtrl = container.read(
          notificationSettingsControllerProvider.notifier,
        );
        expect(await settingsCtrl.setMorningTime(hour: 7, minute: 15), isTrue);
        expect(
          await settingsCtrl.setTaskRemindersEnabled(enabled: false),
          isTrue,
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));

        final updatedProfile = await profileRepo.getProfile(userId);
        expect(updatedProfile!.displayName, 'Saba');
        expect(updatedProfile.onboardingDone, isTrue);
        expect(updatedProfile.notifyMorningTime, '07:15:00');
        expect(updatedProfile.notifyTaskDefaultMin, isNull);

        expect(
          adapter.scheduled.values.where(
            (r) => r.notification.kind == NotificationKind.task,
          ),
          isEmpty,
        );
        final morning = adapter.scheduled.values.firstWhere(
          (r) => r.notification.kind == NotificationKind.morning,
        );
        expect(
          morning.notification.fireAtUtc,
          DateTime.utc(2026, 12, 15, 7, 15),
        );

        // Sign-out cleanup cancels PlanB owned IDs while preserving foreign ID.
        await container
            .read(notificationSchedulerServiceProvider)
            .cancelOwnedNotifications();
        expect(adapter.scheduled, isEmpty);
        expect(adapter.pendingForeignIds, contains(777));
      },
    );
  });
}
