import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

import '../../notifications/fake_notification_adapter.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

Future<PowerSyncDatabase> _openInMemoryDb() async {
  final factory = NativePowerSyncOpenFactory(path: ':memory:');
  final raw = factory.openNativeConnection(
    const SqliteOpenOptions(primaryConnection: true, readOnly: false),
  );
  final db = PowerSyncDatabase.withDatabase(
    schema: planBPowerSyncSchema,
    database: SqliteDatabase.singleConnection(
      SqliteConnection.synchronousWrapper(raw),
    ),
  );
  await db.initialize();
  return db;
}

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this._current);

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  bool failDelete = false;
  int deleteCalls = 0;
  int signOutCalls = 0;

  void emitUser(AuthUser? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> watchAuthUser() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthResult> signInWithGoogle() async => const AuthCancelled();

  @override
  Future<AuthResult> signInWithApple() async => const AuthCancelled();

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = true,
  }) async => const AuthCancelled();

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    emitUser(null);
  }

  @override
  Future<void> deleteAccount() async {
    deleteCalls += 1;
    if (failDelete) {
      throw const DeleteAccountException('Network offline');
    }
  }

  Future<void> dispose() => _controller.close();
}

class _TestActiveDbNotifier extends ActivePowerSyncDatabase {
  _TestActiveDbNotifier(this._db);

  PowerSyncDatabase? _db;
  int disconnectAndClearCalls = 0;

  @override
  PowerSyncDatabase? build() => _db;

  @override
  Future<PowerSyncDatabase> openForUser(String userId) async {
    final next = await _openInMemoryDb();
    _db = next;
    state = next;
    return next;
  }

  @override
  Future<void> disconnectAndClear() async {
    disconnectAndClearCalls += 1;
    final current = _db;
    if (current != null && !current.closed) {
      await current.disconnectAndClear();
      await current.close();
    }
    _db = null;
    state = null;
  }
}

void main() {
  group('Settings repositories (real in-memory PowerSync SQLite)', () {
    late PowerSyncDatabase db;
    late FakeClock clock;
    late _SequentialIds ids;
    late ProfileRepository profileRepo;
    late LabelRepository labelRepo;
    late TaskRepository taskRepo;
    late TaskSeriesRepository seriesRepo;

    const userId = '11111111-1111-4111-8111-111111111111';
    final day = DateTime.utc(2026, 12, 13);

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FakeClock(DateTime.utc(2026, 12, 13, 10));
      ids = _SequentialIds();
      profileRepo = ProfileRepository(database: db, clock: clock);
      labelRepo = LabelRepository(database: db, clock: clock, idGenerator: ids);
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      seriesRepo = TaskSeriesRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
    });

    test(
      'recolouring a label updates Home, Calendar, and Charts immediately and '
      'queues sync mutation',
      () async {
        final workLabel = await labelRepo.createLabel(
          userId: userId,
          name: 'Work',
          colourKey: 'blue',
        );
        await taskRepo.createTask(
          userId: userId,
          title: 'Deep Focus',
          labelId: workLabel.id,
          kind: TaskKind.fixed,
          date: day,
          startMinute: 540,
          durationMin: 120,
        );
        await seriesRepo.createTaskSeries(
          userId: userId,
          title: 'Daily Standup',
          labelId: workLabel.id,
          kind: TaskKind.fixed,
          startMinute: 660,
          durationMin: 30,
          rrule: 'FREQ=DAILY',
          startsOn: day,
        );

        final emissions = <List<DayTask>>[];
        final sub = taskRepo.watchDay(day).listen(emissions.add);
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(emissions.isNotEmpty, isTrue);
        expect(
          emissions.last.every((t) => t.label?.colourKey == 'blue'),
          isTrue,
        );

        // Recolour Work from blue -> orange.
        await labelRepo.updateLabel(workLabel.copyWith(colourKey: 'orange'));
        await Future<void>.delayed(const Duration(milliseconds: 80));

        final updatedTasks = emissions.last;
        expect(updatedTasks.length, 2);
        expect(
          updatedTasks.every((t) => t.label?.colourKey == 'orange'),
          isTrue,
        );

        // Home, Calendar, and Charts domain snapshots all reflect orange.
        final homeSnap = HomeDaySnapshot.build(date: day, tasks: updatedTasks);
        expect(
          homeSnap.timedTasks.every((t) => t.label?.colourKey == 'orange'),
          isTrue,
        );

        final calSnap = CalendarDaySnapshot.build(
          date: day,
          tasks: updatedTasks,
        );
        expect(
          calSnap.gridBlocks.every((b) => b.task.label?.colourKey == 'orange'),
          isTrue,
        );

        const chartsService = ChartsService();
        final chartSnap = chartsService.computeDay(
          date: day,
          tasks: updatedTasks,
          now: clock.nowUtc(),
        );
        expect(chartSnap.labelBreakdown.first.colourKey, 'orange');

        // Local ps_crud queue recorded the update for cross-device sync.
        final crud = await db.getAll(
          "SELECT data FROM ps_crud WHERE data LIKE '%\"labels\"%'",
        );
        expect(crud.isNotEmpty, isTrue);
      },
    );

    test(
      'deleting a label clears references so tasks keep existing with no label '
      '(grey) and updates usage counts',
      () async {
        final health = await labelRepo.createLabel(
          userId: userId,
          name: 'Health',
          colourKey: 'pink',
        );
        final task = await taskRepo.createTask(
          userId: userId,
          title: 'Run',
          labelId: health.id,
          kind: TaskKind.flexible,
          date: day,
          startMinute: 420,
          durationMin: 45,
        );
        final series = await seriesRepo.createTaskSeries(
          userId: userId,
          title: 'Stretch',
          labelId: health.id,
          kind: TaskKind.fixed,
          startMinute: 480,
          durationMin: 15,
          rrule: 'FREQ=DAILY',
          startsOn: day,
        );

        final countsBefore = await labelRepo.watchLabelUsageCounts().first;
        expect(countsBefore[health.id], 2);

        await labelRepo.deleteLabelAndClearReferences(health.id);

        final activeLabels = await labelRepo.watchLabels().first;
        expect(activeLabels, isEmpty);

        final reloadedTask = await taskRepo.getTask(task.id);
        expect(reloadedTask, isNotNull);
        expect(reloadedTask!.labelId, isNull);

        final reloadedSeries = await seriesRepo.getTaskSeries(series.id);
        expect(reloadedSeries, isNotNull);
        expect(reloadedSeries!.labelId, isNull);

        final resolvedDay = await taskRepo.getDay(day);
        expect(resolvedDay.length, 2);
        expect(resolvedDay.every((t) => t.label == null), isTrue);
      },
    );

    test('persists displayName and theme preference on profiles', () async {
      await profileRepo.upsertProfile(
        userId: userId,
        displayName: 'Saba',
        onboardingDone: true,
      );
      await profileRepo.updateDisplayName(userId: userId, displayName: 'Zara');
      await profileRepo.updateThemePreference(
        userId: userId,
        theme: ThemePreference.dark,
      );

      final loaded = await profileRepo.getProfile(userId);
      expect(loaded, isNotNull);
      expect(loaded!.displayName, 'Zara');
      expect(loaded.theme, ThemePreference.dark);
    });
  });

  group('Sign out & Delete account isolation', () {
    const userA = AuthUser(
      id: '10000000-0000-4000-8000-00000000000a',
      email: 'a@planb.app',
      displayName: 'Alice',
      provider: 'google',
    );
    const userB = AuthUser(
      id: '20000000-0000-4000-8000-00000000000b',
      email: 'b@planb.app',
      displayName: 'Bob',
      provider: 'apple',
    );

    test('signOut clears local SQLite and cancels notifications so User B sees '
        'none of User A data', () async {
      final dbA = await _openInMemoryDb();
      final fakeAuth = _FakeAuthRepo(userA);
      final fakeNotifications = FakeNotificationPlatformAdapter(
        initialPermission: const NotificationPermissionSnapshot(
          status: NotificationPermissionStatus.granted,
        ),
      );
      final dbNotifier = _TestActiveDbNotifier(dbA);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuth),
          notificationPlatformAdapterProvider.overrideWithValue(
            fakeNotifications,
          ),
          activePowerSyncDatabaseProvider.overrideWith(() => dbNotifier),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await fakeAuth.dispose();
        if (!dbA.closed) await dbA.close();
      });

      // Seed User A data and schedule notifications.
      await container
          .read(labelRepositoryProvider)
          .createLabel(userId: userA.id, name: 'Secret A', colourKey: 'red');
      await container
          .read(profileRepositoryProvider)
          .upsertProfile(
            userId: userA.id,
            displayName: 'Alice',
            onboardingDone: true,
            theme: ThemePreference.dark,
          );
      await container.read(notificationSchedulerServiceProvider).reschedule();
      expect(fakeNotifications.scheduled.isNotEmpty, isTrue);

      // Sign out User A.
      await container.read(authControllerProvider.notifier).signOut();

      expect(dbNotifier.disconnectAndClearCalls, 1);
      expect(fakeAuth.signOutCalls, 1);
      expect(fakeNotifications.scheduled, isEmpty);
      expect(container.read(themeModeControllerProvider), ThemeMode.system);

      // Sign in as User B with a fresh DB.
      fakeAuth.emitUser(userB);
      final dbB = await dbNotifier.openForUser(userB.id);
      addTearDown(() async {
        if (!dbB.closed) await dbB.close();
      });

      final userBLabels = await container
          .read(labelRepositoryProvider)
          .watchLabels()
          .first;
      expect(userBLabels, isEmpty);
      expect(fakeNotifications.scheduled, isEmpty);
    });

    test(
      'deleteAccount preserves local DB if server fails and wipes everything '
      'when server succeeds',
      () async {
        final dbA = await _openInMemoryDb();
        final fakeAuth = _FakeAuthRepo(userA)..failDelete = true;
        final fakeNotifications = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
          ),
        );
        final dbNotifier = _TestActiveDbNotifier(dbA);

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            notificationPlatformAdapterProvider.overrideWithValue(
              fakeNotifications,
            ),
            activePowerSyncDatabaseProvider.overrideWith(() => dbNotifier),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await fakeAuth.dispose();
          if (!dbA.closed) await dbA.close();
        });

        await container
            .read(labelRepositoryProvider)
            .createLabel(userId: userA.id, name: 'Work', colourKey: 'blue');

        // Failure keeps local DB intact.
        final failureMsg = await container
            .read(authControllerProvider.notifier)
            .deleteAccount();
        expect(failureMsg, 'Network offline');
        expect(dbNotifier.disconnectAndClearCalls, 0);
        expect(
          (await container.read(labelRepositoryProvider).watchLabels().first)
              .length,
          1,
        );

        // Retry when online succeeds and wipes local state.
        fakeAuth.failDelete = false;
        final successErr = await container
            .read(authControllerProvider.notifier)
            .deleteAccount();
        expect(successErr, isNull);
        expect(fakeAuth.deleteCalls, 2);
        expect(dbNotifier.disconnectAndClearCalls, 1);
        expect(fakeNotifications.scheduled, isEmpty);
      },
    );
  });
}
