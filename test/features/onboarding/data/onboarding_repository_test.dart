import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/onboarding/data/onboarding_repository.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    final suffix = _counter.toString().padLeft(12, '0');
    return '00000000-0000-4000-8000-$suffix';
  }
}

void main() {
  group('OnboardingRepository (real PowerSync SQLite)', () {
    late Directory tempDir;
    late String dbPath;
    late PowerSyncDatabase db;
    late FixedClock clock;
    late _SequentialIds idGen;

    const userId = '11111111-1111-4111-8111-111111111111';

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('planb_onb_repo_');
      dbPath = p.join(tempDir.path, 'planb_onboarding.db');
      db = await openPlanBDatabase(pathOverride: dbPath);
      // Tuesday 2026-12-15 04:00 UTC (09:30 Asia/Kolkata) so today & tomorrow
      // are both weekdays (Tue & Wed).
      clock = FixedClock(DateTime.utc(2026, 12, 15, 4));
      idGen = _SequentialIds();
    });

    tearDown(() async {
      if (!db.closed) {
        await db.close();
      }
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('persists resumable draft locally across DB close/reopen without '
        'queueing ps_crud', () async {
      final repo = OnboardingRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );

      final draft = OnboardingDraft.initial(displayName: 'Saba').copyWith(
        step: OnboardingStep.sleep,
        sleep: const OnboardingSleepDraft(
          bedtimeMinute: 22 * 60 + 30,
          wakeMinute: 6 * 60 + 30,
        ),
      );

      await repo.saveDraft(userId: userId, draft: draft);

      // Local-only table must never enqueue remote sync mutations.
      final crudRow = await db.getOptional(
        'SELECT count(*) AS cnt FROM ps_crud',
      );
      expect(crudRow?['cnt'], 0);

      // Simulate killing and restarting the app by closing & reopening DB.
      await db.close();
      db = await openPlanBDatabase(pathOverride: dbPath);
      final reopenedRepo = OnboardingRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );

      final restored = await reopenedRepo.loadDraft(userId);
      expect(restored, equals(draft));
      expect(restored!.step, OnboardingStep.sleep);
      expect(restored.displayName, 'Saba');
      expect(restored.sleep.bedtimeMinute, 22 * 60 + 30);
    });

    test(
      'completeOnboarding atomically writes profile, starter labels, Sleep '
      '(8h on wake day), and Routine series for today and tomorrow',
      () async {
        final onboardingRepo = OnboardingRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
        final profileRepo = ProfileRepository(database: db, clock: clock);
        final labelRepo = LabelRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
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

        final draft = OnboardingDraft.initial(displayName: 'Saba')
            .copyWith(step: OnboardingStep.summary);
        await onboardingRepo.saveDraft(userId: userId, draft: draft);

        final commit = await onboardingRepo.completeOnboarding(
          userId: userId,
          draft: draft,
          timeZone: 'Asia/Kolkata',
        );

        expect(commit.labelCount, 7);
        expect(commit.seriesCount, 6); // Sleep + 5 enabled routine items
        expect(commit.sleepDurationMin, 480);
        expect(commit.timeZone, 'Asia/Kolkata');
        expect(commit.startsOn, DateTime.utc(2026, 12, 15));

        // Local draft cleared after completion.
        expect(await onboardingRepo.loadDraft(userId), isNull);

        // Profile persisted with display_name, time_zone, onboarding_done=true.
        final profile = await profileRepo.getProfile(userId);
        expect(profile, isNotNull);
        expect(profile!.displayName, 'Saba');
        expect(profile.timeZone, 'Asia/Kolkata');
        expect(profile.onboardingDone, isTrue);

        // Starter labels saved with palette keys.
        final labels = await labelRepo.watchLabels().first;
        expect(labels.map((l) => '${l.name}:${l.colourKey}'), [
          'Work:blue',
          'Sleep:green',
          'Health:pink',
          'Essentials:yellow',
          'Meals:orange',
          'Travel:red',
          'Personal:grey',
        ]);

        // Task series saved with correct midnight Sleep and weekday Work RRULE.
        final series = await seriesRepo.watchTaskSeries().first;
        expect(series, hasLength(6));
        final sleepSeries = series.firstWhere((s) => s.title == 'Sleep');
        expect(sleepSeries.kind, TaskKind.fixed);
        expect(sleepSeries.startMinute, -60);
        expect(sleepSeries.durationMin, 480);
        expect(sleepSeries.rrule, 'FREQ=DAILY');
        expect(sleepSeries.remindOffsetMin, isNull);

        final workSeries = series.firstWhere((s) => s.title == 'Work');
        expect(workSeries.kind, TaskKind.fixed);
        expect(workSeries.startMinute, 9 * 60);
        expect(workSeries.durationMin, 9 * 60);
        expect(workSeries.rrule, 'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR');
        expect(workSeries.remindOffsetMin, 10);

        // Starter Lunch is Flexible, so it has no reminder (Q17).
        final lunchSeries = series.firstWhere((s) => s.title == 'Lunch');
        expect(lunchSeries.kind, TaskKind.flexible);
        expect(lunchSeries.remindOffsetMin, isNull);

        // Disabled Workout was not created.
        expect(series.where((s) => s.title == 'Workout'), isEmpty);

        // Today (Tue) and Tomorrow (Wed) expand Sleep (8h on wake day) and
        // all 5 enabled routine tasks.
        final today = DateTime.utc(2026, 12, 15);
        final tomorrow = DateTime.utc(2026, 12, 16);
        final todayTasks = await taskRepo.getDay(today);
        final tomorrowTasks = await taskRepo.getDay(tomorrow);

        expect(
          todayTasks.map((t) => t.title),
          containsAll([
            'Sleep',
            'Getting Ready',
            'Commute',
            'Work',
            'Lunch',
            'Dinner',
          ]),
        );
        expect(
          tomorrowTasks.map((t) => t.title),
          containsAll([
            'Sleep',
            'Getting Ready',
            'Commute',
            'Work',
            'Lunch',
            'Dinner',
          ]),
        );

        final tomorrowSleep = tomorrowTasks.firstWhere(
          (t) => t.title == 'Sleep',
        );
        expect(tomorrowSleep.startMinute, -60);
        expect(tomorrowSleep.durationMin, 480);

        final tomorrowBudget = DayBudget.compute(
          date: tomorrow,
          tasks: tomorrowTasks,
        );
        expect(tomorrowBudget.fixedMin, 1170); // 19h 30m
        expect(tomorrowBudget.flexibleMin, 60); // Lunch
        expect(tomorrowBudget.availableMin, 210); // 3h 30m

        // Sync queue contains profiles update with onboarding_done = 1 so
        // another device never runs onboarding again.
        final tx = await db.getNextCrudTransaction();
        expect(tx, isNotNull);
        final profileOps = tx!.crud.where((op) => op.table == 'profiles');
        expect(profileOps, isNotEmpty);
        expect(profileOps.last.opData?['onboarding_done'], 1);
        expect(profileOps.last.opData?['time_zone'], 'Asia/Kolkata');
      },
    );

    test('starting on Sunday expands Work on Monday but not Sunday', () async {
      // Sunday 2026-12-13 10:00 UTC.
      final sundayClock = FixedClock(DateTime.utc(2026, 12, 13, 10));
      final onboardingRepo = OnboardingRepository(
        database: db,
        clock: sundayClock,
        idGenerator: idGen,
      );
      final taskRepo = TaskRepository(
        database: db,
        clock: sundayClock,
        idGenerator: idGen,
      );

      await onboardingRepo.completeOnboarding(
        userId: userId,
        draft: OnboardingDraft.initial(displayName: 'Saba'),
        timeZone: 'UTC',
      );

      final sundayTasks = await taskRepo.getDay(DateTime.utc(2026, 12, 13));
      final mondayTasks = await taskRepo.getDay(DateTime.utc(2026, 12, 14));

      expect(sundayTasks.where((t) => t.title == 'Sleep'), hasLength(1));
      expect(sundayTasks.where((t) => t.title == 'Work'), isEmpty);
      expect(mondayTasks.where((t) => t.title == 'Sleep'), hasLength(1));
      expect(mondayTasks.where((t) => t.title == 'Work'), hasLength(1));
    });
  });
}
