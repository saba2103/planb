import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/features/onboarding/data/onboarding_repository.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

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

const _userId = '11111111-1111-4111-8111-111111111111';

void main() {
  late PowerSyncDatabase db;
  late FixedClock clock;
  late _SequentialIds ids;
  late TaskRepository taskRepo;

  setUp(() async {
    db = await _openInMemoryDb();
    clock = FixedClock(DateTime.utc(2026, 12, 15, 9)); // Tuesday
    ids = _SequentialIds();
    taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
  });

  tearDown(() async => await db.close());

  Future<TaskSeriesModel> onboardSleep() async {
    await OnboardingRepository(
      database: db,
      clock: clock,
      idGenerator: ids,
    ).completeOnboarding(
      userId: _userId,
      draft: OnboardingDraft.initial(displayName: 'Saba'),
      timeZone: 'UTC',
    );
    final row = await db.get(
      "SELECT * FROM task_series WHERE title = 'Sleep' AND deleted_at IS NULL",
    );
    return TaskSeriesModel.fromJson(Map<String, Object?>.from(row));
  }

  group('Sleep flag (Q37)', () {
    test('onboarding flags only the sleep series', () async {
      expect(await taskRepo.sleepFlagInUse(), isFalse);
      final sleep = await onboardSleep();
      expect(sleep.isSleep, isTrue);
      final flagged = await db.getAll(
        'SELECT title FROM task_series WHERE is_sleep = 1',
      );
      expect(flagged.map((r) => r['title']), ['Sleep']);
      expect(await taskRepo.sleepFlagInUse(), isTrue);
    });

    test('rename and split keep the flag; delete leaves none', () async {
      final sleep = await onboardSleep();
      final tue = DateTime.utc(2026, 12, 15);

      // Rename every occurrence.
      await taskRepo.applySeriesMutationPlan(
        SeriesEditor.planEdit(
          series: sleep,
          occurrenceDate: tue,
          scope: SeriesEditScope.allTasks,
          changes: const SeriesTaskChanges(
            title: 'Rest',
            kind: TaskKind.fixed,
            durationMin: 480,
            startMinute: -60,
          ),
          clock: clock,
          idGenerator: ids,
        ),
      );
      var day = await taskRepo.getDay(tue);
      var rest = day.singleWhere((t) => t.title == 'Rest');
      expect(rest.isSleep, isTrue);
      expect(sleepTasks(day, flagInUse: true).single.title, 'Rest');

      // Retime from Thursday on (series split).
      final renamed = TaskSeriesModel.fromJson(
        Map<String, Object?>.from(
          await db.get('SELECT * FROM task_series WHERE id = ?', [sleep.id]),
        ),
      );
      final thu = DateTime.utc(2026, 12, 17);
      await taskRepo.applySeriesMutationPlan(
        SeriesEditor.planEdit(
          series: renamed,
          occurrenceDate: thu,
          scope: SeriesEditScope.thisAndFollowing,
          changes: const SeriesTaskChanges(
            title: 'Rest',
            kind: TaskKind.fixed,
            durationMin: 450,
            startMinute: -30,
          ),
          clock: clock,
          idGenerator: ids,
        ),
      );
      day = await taskRepo.getDay(thu);
      rest = day.singleWhere((t) => t.title == 'Rest');
      expect(rest.startMinute, -30);
      expect(rest.isSleep, isTrue);

      // Delete every remaining sleep series: no sleep task, no title fallback.
      final live = await db.getAll(
        'SELECT * FROM task_series WHERE is_sleep = 1 AND deleted_at IS NULL',
      );
      for (final row in live) {
        await taskRepo.applySeriesMutationPlan(
          SeriesEditor.planDelete(
            series: TaskSeriesModel.fromJson(Map<String, Object?>.from(row)),
            occurrenceDate: tue,
            scope: SeriesEditScope.allTasks,
            clock: clock,
            idGenerator: ids,
          ),
        );
      }
      day = await taskRepo.getDay(thu);
      expect(day.where((t) => t.isSleep), isEmpty);
      expect(await taskRepo.sleepFlagInUse(), isTrue);
      expect(
        sleepTasks(day, flagInUse: await taskRepo.sleepFlagInUse()),
        isEmpty,
      );
    });
  });

  group('Dump task duration (Q38)', () {
    test('create with a duration, then change and clear it', () async {
      final repo = DumpTaskRepository(
        database: db,
        clock: clock,
        idGenerator: ids,
      );
      final created = await repo.createDumpTaskAtTop(
        userId: _userId,
        title: 'Gym',
        durationMin: 45,
      );
      expect((await repo.getDumpTask(created.id))!.durationMin, 45);

      await repo.updateDumpTaskDuration(created.id, 90);
      expect((await repo.getDumpTask(created.id))!.durationMin, 90);

      await repo.updateDumpTaskDuration(created.id, null);
      expect((await repo.getDumpTask(created.id))!.durationMin, isNull);

      final plain = await repo.createDumpTask(userId: _userId, title: 'Call');
      expect((await repo.getDumpTask(plain.id))!.durationMin, isNull);
    });
  });
}
