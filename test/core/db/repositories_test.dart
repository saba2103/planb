import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/powersync.dart';

class _SequentialIdGenerator implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    final suffix = _counter.toString().padLeft(12, '0');
    return '00000000-0000-4000-8000-$suffix';
  }
}

void main() {
  group('PowerSync SQLite repositories (all 6 tables)', () {
    late Directory tempDir;
    late String dbPath;
    late PowerSyncDatabase db;
    late FixedClock clock;
    late _SequentialIdGenerator idGen;

    const userId = '11111111-1111-4111-8111-111111111111';

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('planb_ps_test_');
      dbPath = p.join(tempDir.path, 'planb_test.db');
      db = await openPlanBDatabase(pathOverride: dbPath);
      clock = FixedClock(DateTime.utc(2026, 12, 13, 9));
      idGen = _SequentialIdGenerator();
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'ProfileRepository upsert, watch, onboardingDone, softDelete',
      () async {
        final repo = ProfileRepository(database: db, clock: clock);
        expect(await repo.getProfile(userId), isNull);

        final created = await repo.upsertProfile(
          userId: userId,
          displayName: 'Saba',
          timeZone: 'Asia/Kolkata',
          theme: ThemePreference.dark,
        );
        expect(created.onboardingDone, isFalse);
        expect(created.displayName, 'Saba');

        clock.advance(const Duration(minutes: 5));
        await repo.setOnboardingDone(userId: userId, done: true);

        final watched = await repo.watchProfile(userId).first;
        expect(watched, isNotNull);
        expect(watched!.onboardingDone, isTrue);
        expect(watched.theme, ThemePreference.dark);
        expect(watched.updatedAt, clock.nowUtc());

        await repo.softDeleteProfile(userId);
        expect(await repo.getProfile(userId), isNull);
      },
    );

    test(
      'LabelRepository create, watch, update, softDelete, and CRUD queue',
      () async {
        final repo = LabelRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );

        final work = await repo.createLabel(
          userId: userId,
          name: 'Work',
          colourKey: 'blue',
        );
        final health = await repo.createLabel(
          userId: userId,
          name: 'Health',
          colourKey: 'green',
          sortOrder: 1,
        );

        final list = await repo.watchLabels().first;
        expect(list.map((l) => l.name), ['Work', 'Health']);
        expect(work.id, '00000000-0000-4000-8000-000000000001');

        clock.advance(const Duration(minutes: 1));
        await repo.updateLabel(work.copyWith(name: 'Deep Work'));
        final updated = await repo.getLabel(work.id);
        expect(updated?.name, 'Deep Work');

        await repo.softDeleteLabel(health.id);
        final active = await repo.watchLabels().first;
        expect(active.map((l) => l.id), [work.id]);

        final withDeleted = await repo.watchLabels(includeDeleted: true).first;
        expect(withDeleted, hasLength(2));
        expect(
          withDeleted.firstWhere((l) => l.id == health.id).isDeleted,
          isTrue,
        );

        // Verify PowerSync recorded pending CRUD entries for background upload.
        final tx = await db.getNextCrudTransaction();
        expect(tx, isNotNull);
        expect(tx!.crud, isNotEmpty);
      },
    );

    test(
      'TaskSeriesRepository and TaskRepository CRUD + midnight crossing',
      () async {
        final seriesRepo = TaskSeriesRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
        final taskRepo = TaskRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );

        final sleepSeries = await seriesRepo.createTaskSeries(
          userId: userId,
          title: 'Sleep',
          kind: TaskKind.fixed,
          startMinute: -60, // 11 PM the night before -> crosses midnight
          durationMin: 480,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12, 13),
        );
        expect(sleepSeries.crossesMidnight, isTrue);

        final watchedSeries = await seriesRepo.watchTaskSeries().first;
        expect(watchedSeries, hasLength(1));
        expect(watchedSeries.first.startMinute, -60);

        final untimedTask = await taskRepo.createTask(
          userId: userId,
          title: 'Read book',
          kind: TaskKind.flexible,
          date: DateTime.utc(2026, 12, 13),
          durationMin: 45,
        );
        expect(untimedTask.isUntimed, isTrue);

        final timedTask = await taskRepo.createTask(
          userId: userId,
          title: 'Standup',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 13),
          startMinute: 600,
          durationMin: 30,
          seriesId: sleepSeries.id,
          occurrenceDate: DateTime.utc(2026, 12, 13),
          isCancelled: true,
        );
        expect(timedTask.isSeriesException, isTrue);
        expect(timedTask.isCancelled, isTrue);

        final dayTasks = await taskRepo
            .watchTasksForDate(DateTime.utc(2026, 12, 13))
            .first;
        expect(dayTasks.map((t) => t.title), ['Standup', 'Read book']);

        await taskRepo.softDeleteTask(untimedTask.id);
        final afterDelete = await taskRepo
            .watchTasksForDate(DateTime.utc(2026, 12, 13))
            .first;
        expect(afterDelete.map((t) => t.id), [timedTask.id]);

        await seriesRepo.softDeleteTaskSeries(sleepSeries.id);
        expect(await seriesRepo.watchTaskSeries().first, isEmpty);
      },
    );

    test('TodoRepository create, toggle done, watch, softDelete', () async {
      final repo = TodoRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );

      final todo = await repo.createTodo(
        userId: userId,
        title: 'Buy coffee beans',
        date: DateTime.utc(2026, 12, 13),
      );
      expect(todo.isDone, isFalse);

      clock.advance(const Duration(hours: 2));
      await repo.toggleTodoDone(todo.id, isDone: true);
      final ticked = await repo.getTodo(todo.id);
      expect(ticked?.isDone, isTrue);
      expect(ticked?.doneAt, clock.nowUtc());

      await repo.toggleTodoDone(todo.id, isDone: false);
      expect((await repo.getTodo(todo.id))?.isDone, isFalse);

      await repo.softDeleteTodo(todo.id);
      expect(await repo.watchTodos().first, isEmpty);
    });

    test(
      'DumpTaskRepository create, markCleared (never deleted), softDelete',
      () async {
        final repo = DumpTaskRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );

        final dump = await repo.createDumpTask(
          userId: userId,
          title: 'Book dentist appointment',
          source: DumpTaskSource.voice,
        );
        expect(dump.isCleared, isFalse);

        const linkedTaskId = '22222222-2222-4222-8222-222222222222';
        await repo.markCleared(id: dump.id, clearedTaskId: linkedTaskId);

        // Hidden from active list, kept in includeCleared list.
        expect(await repo.watchDumpTasks().first, isEmpty);
        final all = await repo.watchDumpTasks(includeCleared: true).first;
        expect(all, hasLength(1));
        expect(all.first.isCleared, isTrue);
        expect(all.first.clearedTaskId, linkedTaskId);
        expect(all.first.isDeleted, isFalse);

        await repo.softDeleteDumpTask(dump.id);
        expect(await repo.watchDumpTasks(includeCleared: true).first, isEmpty);
      },
    );

    test('Offline persistence across DB restart + sign-out clears local DB so '
        'another user never sees previous user rows', () async {
      // 1. Add two labels offline and close the database (simulates app kill).
      final labelRepo = LabelRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );
      await labelRepo.createLabel(
        userId: userId,
        name: 'Offline One',
        colourKey: 'blue',
      );
      await labelRepo.createLabel(
        userId: userId,
        name: 'Offline Two',
        colourKey: 'orange',
      );
      await db.close();

      // 2. Reopen the same SQLite file and confirm both labels survived.
      final manager = PlanBDatabaseManager(
        config: const AppConfig(
          environment: 'staging',
          supabaseUrl: '',
          supabaseAnonKey: '',
          powerSyncUrl: '',
          posthogKey: '',
          sentryDsn: '',
          googleWebClientId: '',
          googleIosClientId: '',
        ),
        openDatabase: () => openPlanBDatabase(pathOverride: dbPath),
      );
      addTearDown(manager.dispose);

      final reopenedDb = await manager.openForUser(userId);
      final reopenedRepo = LabelRepository(database: reopenedDb);
      final persisted = await reopenedRepo.watchLabels().first;
      expect(persisted.map((l) => l.name), ['Offline One', 'Offline Two']);

      // 3. Sign out -> disconnectAndClear wipes local DB.
      await manager.disconnectAndClear();

      // 4. Sign in as a different user -> zero rows from user 1 remain.
      const user2Id = '22222222-2222-4222-8222-222222222222';
      final user2Db = await manager.openForUser(user2Id);
      final user2Repo = LabelRepository(database: user2Db);
      expect(await user2Repo.watchLabels(includeDeleted: true).first, isEmpty);
    });
  });
}
