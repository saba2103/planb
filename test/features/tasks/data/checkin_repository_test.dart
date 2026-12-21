import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/nudge_settings.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/tasks/data/checkin_repository.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:powersync/powersync.dart';

class _SequentialIdGenerator implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    final suffix = _counter.toString().padLeft(12, '0');
    return '70000000-0000-4000-8000-$suffix';
  }
}

void main() {
  group('P11 local PowerSync SQLite repositories', () {
    late Directory tempDir;
    late String dbPath;
    late PowerSyncDatabase db;
    late FixedClock clock;
    late _SequentialIdGenerator idGen;

    const userId = '11111111-1111-4111-8111-111111111111';
    const singleTaskId = '41111111-1111-4111-8111-111111111101';
    const midnightTaskId = '41111111-1111-4111-8111-111111111102';
    const gymSeriesId = '31111111-1111-4111-8111-111111111105';

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('planb_p11_ps_test_');
      dbPath = p.join(tempDir.path, 'planb_p11_test.db');
      db = await openPlanBDatabase(pathOverride: dbPath);
      clock = FixedClock(DateTime.utc(2026, 12, 16, 12));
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
      'CheckinRepository records, changes, clears, and re-records single-task '
      'check-ins offline with ps_crud sync queue',
      () async {
        final repo = CheckinRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
        final task = DayTask(
          id: singleTaskId,
          title: 'Read 20 pages',
          kind: TaskKind.flexible,
          date: DateTime.utc(2026, 12, 15),
          startMinute: 1200,
          durationMin: 45,
        );

        expect(await repo.getCheckinForTask(task), isNull);

        // 1. Record as_planned.
        final first = await repo.recordCheckin(
          userId: userId,
          task: task,
          outcome: CheckinOutcome.asPlanned,
        );
        expect(first.taskId, singleTaskId);
        expect(first.seriesId, isNull);
        expect(first.occurrenceDate, DateTime.utc(2026, 12, 15));
        expect(first.outcome, CheckinOutcome.asPlanned);
        expect(first.actualDurationMin, isNull);

        // 2. Change to ran_over (reuses same row ID, single live check-in).
        clock.advance(const Duration(minutes: 5));
        final ranOver = await repo.recordCheckin(
          userId: userId,
          task: task,
          outcome: CheckinOutcome.ranOver,
          actualDurationMin: 75,
        );
        expect(ranOver.id, first.id);
        expect(ranOver.outcome, CheckinOutcome.ranOver);
        expect(ranOver.actualDurationMin, 75);

        // 3. Change to skipped -> clears stale actualDurationMin.
        clock.advance(const Duration(minutes: 5));
        final skipped = await repo.recordCheckin(
          userId: userId,
          task: task,
          outcome: CheckinOutcome.skipped,
        );
        expect(skipped.id, first.id);
        expect(skipped.outcome, CheckinOutcome.skipped);
        expect(skipped.actualDurationMin, isNull);

        final watched = await repo.watchCheckinForTask(task).first;
        expect(watched, isNotNull);
        expect(watched!.outcome, CheckinOutcome.skipped);

        // 4. Clear check-in (soft delete) -> active lookup returns null,
        // includeDeleted still contains soft-deleted row for sync propagation.
        clock.advance(const Duration(minutes: 5));
        await repo.clearCheckinForTask(task);
        expect(await repo.getCheckinForTask(task), isNull);
        final allIncludingDeleted = await repo
            .watchCheckins(includeDeleted: true)
            .first;
        expect(allIncludingDeleted, hasLength(1));
        expect(allIncludingDeleted.first.isDeleted, isTrue);

        // 5. Re-recording after clear inserts a new live UUID row.
        clock.advance(const Duration(minutes: 5));
        final rerecorded = await repo.recordCheckin(
          userId: userId,
          task: task,
          outcome: CheckinOutcome.asPlanned,
        );
        expect(rerecorded.id, isNot(first.id));
        expect(await repo.getAllActiveCheckins(), hasLength(1));

        // 6. Verify PowerSync queued CRUD mutations for background upload.
        final tx = await db.getNextCrudTransaction();
        expect(tx, isNotNull);
        expect(tx!.crud.any((entry) => entry.table == 'task_checkins'), isTrue);
      },
    );

    test('CheckinRepository handles repeating virtual & exception occurrences '
        'and midnight-crossing tasks consistently', () async {
      final repo = CheckinRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );
      final occDate = DateTime.utc(2026, 12, 14);
      final virtualGym = DayTask(
        id: DayTask.virtualOccurrenceId(gymSeriesId, occDate),
        title: 'Gym',
        kind: TaskKind.flexible,
        date: occDate,
        startMinute: 390,
        durationMin: 60,
        seriesId: gymSeriesId,
        occurrenceDate: occDate,
      );
      // Same occurrence after user edits "This task" (creates exception row).
      final exceptionGym = virtualGym.copyWith(
        id: '41111111-1111-4111-8111-111111111199',
        startMinute: 420,
        isException: true,
      );

      final recorded = await repo.recordCheckin(
        userId: userId,
        task: virtualGym,
        outcome: CheckinOutcome.ranOver,
        actualDurationMin: 80,
      );
      expect(recorded.taskId, isNull);
      expect(recorded.seriesId, gymSeriesId);
      expect(recorded.occurrenceDate, occDate);

      // Lookup via edited exception row finds the exact same check-in.
      final viaException = await repo.getCheckinForTask(exceptionGym);
      expect(viaException?.id, recorded.id);
      expect(viaException?.actualDurationMin, 80);

      // Updating via exception row updates the same row in place.
      final updated = await repo.recordCheckin(
        userId: userId,
        task: exceptionGym,
        outcome: CheckinOutcome.asPlanned,
      );
      expect(updated.id, recorded.id);
      expect(updated.actualDurationMin, isNull);

      // Midnight-crossing one-off task stores occurrence_date on its end day.
      final midnightTask = DayTask(
        id: midnightTaskId,
        title: 'Late flight',
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 15),
        startMinute: -90,
        durationMin: 180,
      );
      final midnightCheckin = await repo.recordCheckin(
        userId: userId,
        task: midnightTask,
        outcome: CheckinOutcome.ranOver,
        actualDurationMin: 210,
      );
      expect(midnightCheckin.occurrenceDate, DateTime.utc(2026, 12, 15));

      final inRange = await repo
          .watchCheckinsInRange(
            DateTime.utc(2026, 12, 14),
            DateTime.utc(2026, 12, 15),
          )
          .first;
      expect(inRange, hasLength(2));

      // Clear via series occurrence.
      await repo.clearCheckinForTask(virtualGym);
      expect(await repo.getCheckinForTask(exceptionGym), isNull);
    });

    test('CheckinRepository validates target and ran_over actual duration', () {
      final repo = CheckinRepository(
        database: db,
        clock: clock,
        idGenerator: idGen,
      );

      expect(
        () => repo.recordCheckinForTarget(
          userId: userId,
          outcome: CheckinOutcome.asPlanned,
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.recordCheckinForTarget(
          userId: userId,
          taskId: singleTaskId,
          seriesId: gymSeriesId,
          occurrenceDate: DateTime.utc(2026, 12, 14),
          outcome: CheckinOutcome.asPlanned,
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.recordCheckinForTarget(
          userId: userId,
          seriesId: gymSeriesId,
          outcome: CheckinOutcome.asPlanned,
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.recordCheckinForTarget(
          userId: userId,
          taskId: singleTaskId,
          outcome: CheckinOutcome.ranOver,
        ),
        throwsArgumentError,
      );
      expect(
        () => repo.recordCheckinForTarget(
          userId: userId,
          taskId: singleTaskId,
          outcome: CheckinOutcome.ranOver,
          actualDurationMin: 0,
        ),
        throwsArgumentError,
      );
    });

    test(
      'Check-ins and revamp profile/todo/dump fields persist across DB reopen',
      () async {
        final checkinRepo = CheckinRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
        final profileRepo = ProfileRepository(database: db, clock: clock);
        final todoRepo = TodoRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );
        final dumpRepo = DumpTaskRepository(
          database: db,
          clock: clock,
          idGenerator: idGen,
        );

        await checkinRepo.recordCheckinForTarget(
          userId: userId,
          seriesId: gymSeriesId,
          occurrenceDate: DateTime.utc(2026, 12, 14),
          outcome: CheckinOutcome.ranOver,
          actualDurationMin: 80,
        );

        // Profile getters return defaults before row exists.
        expect(
          await profileRepo.getNudgeSettings(userId),
          const NudgeSettings(),
        );

        await profileRepo.updateCountdownFormat(
          userId: userId,
          format: CountdownFormat.hm,
        );
        await profileRepo.updateEveningDumpEnabled(
          userId: userId,
          enabled: false,
        );
        await profileRepo.updateNewWeekPromptEnabled(
          userId: userId,
          enabled: false,
        );
        await profileRepo.updateCheckinEnabled(userId: userId, enabled: false);
        await profileRepo.updateSlackNoteEnabled(
          userId: userId,
          enabled: false,
        );
        await profileRepo.updateWeekStart(
          userId: userId,
          weekStart: WeekStart.sunday,
        );

        final todo = await todoRepo.createTodo(
          userId: userId,
          title: 'Stretch',
          date: DateTime.utc(2026, 12, 16),
          whenSlot: TodoWhenSlot.morning,
        );
        await todoRepo.updateTodoWhenSlot(todo.id, TodoWhenSlot.evening);

        final dump = await dumpRepo.createDumpTaskAtTop(
          userId: userId,
          title: 'Plan trip',
          source: DumpTaskSource.voice,
          whenSlot: DumpWhenSlot.later,
          dueDate: WeekStart.sunday.endOfWeek(DateTime.utc(2026, 12, 16)),
        );
        await dumpRepo.updateDumpTaskScheduleHints(
          dump.id,
          updateWhenSlot: true,
          whenSlot: DumpWhenSlot.afternoon,
        );

        // Close and reopen SQLite file to verify offline durability.
        await db.close();
        db = await openPlanBDatabase(pathOverride: dbPath);

        final reopenedCheckinRepo = CheckinRepository(database: db);
        final reopenedProfileRepo = ProfileRepository(database: db);
        final reopenedTodoRepo = TodoRepository(database: db);
        final reopenedDumpRepo = DumpTaskRepository(database: db);

        final savedCheckin = await reopenedCheckinRepo
            .getCheckinForSeriesOccurrence(
              gymSeriesId,
              DateTime.utc(2026, 12, 14),
            );
        expect(savedCheckin?.outcome, CheckinOutcome.ranOver);
        expect(savedCheckin?.actualDurationMin, 80);

        expect(
          await reopenedProfileRepo.getCountdownFormat(userId),
          CountdownFormat.hm,
        );
        expect(await reopenedProfileRepo.isEveningDumpEnabled(userId), isFalse);
        expect(
          await reopenedProfileRepo.isNewWeekPromptEnabled(userId),
          isFalse,
        );
        expect(await reopenedProfileRepo.isCheckinEnabled(userId), isFalse);
        expect(await reopenedProfileRepo.isSlackNoteEnabled(userId), isFalse);
        expect(
          await reopenedProfileRepo.getWeekStart(userId),
          WeekStart.sunday,
        );
        expect(
          await reopenedProfileRepo.watchNudgeSettings(userId).first,
          const NudgeSettings(
            countdownFormat: CountdownFormat.hm,
            eveningDumpEnabled: false,
            newWeekPromptEnabled: false,
            checkinEnabled: false,
            slackNoteEnabled: false,
            weekStart: WeekStart.sunday,
          ),
        );

        final savedTodo = await reopenedTodoRepo.getTodo(todo.id);
        expect(savedTodo?.whenSlot, TodoWhenSlot.evening);

        final savedDump = await reopenedDumpRepo.getDumpTask(dump.id);
        expect(savedDump?.whenSlot, DumpWhenSlot.afternoon);
        expect(savedDump?.dueDate, DateTime.utc(2026, 12, 19));
      },
    );
  });
}
