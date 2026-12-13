import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/rrule_recurrence_engine.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:timezone/timezone.dart' as tz;

const _userId = '11111111-1111-4111-8111-111111111111';
final _ts = DateTime.utc(2026, 12, 13, 8);

LabelModel _label({
  String id = 'lbl-work',
  String name = 'Work',
  String colourKey = 'blue',
}) => LabelModel(
  id: id,
  userId: _userId,
  name: name,
  colourKey: colourKey,
  createdAt: _ts,
  updatedAt: _ts,
);

DayTask _dayTask({
  required String id,
  required DateTime date,
  required int durationMin,
  String title = 'Task',
  TaskKind kind = TaskKind.fixed,
  int? startMinute,
  LabelModel? label,
  String? seriesId,
  DateTime? occurrenceDate,
  int? remindOffsetMin,
  bool isException = false,
}) => DayTask(
  id: id,
  title: title,
  label: label,
  kind: kind,
  date: date,
  startMinute: startMinute,
  durationMin: durationMin,
  seriesId: seriesId,
  occurrenceDate: occurrenceDate,
  remindOffsetMin: remindOffsetMin,
  isException: isException,
);

TodoModel _todo({
  required String id,
  required DateTime date,
  String title = 'Todo',
  DateTime? doneAt,
  int sortOrder = 0,
  DateTime? deletedAt,
}) => TodoModel(
  id: id,
  userId: _userId,
  title: title,
  date: date,
  doneAt: doneAt,
  sortOrder: sortOrder,
  createdAt: _ts,
  updatedAt: _ts,
  deletedAt: deletedAt,
);

void main() {
  group('Clock and clockProvider', () {
    test('SystemClock returns current local and UTC time', () {
      const clock = SystemClock();
      final before = DateTime.now();
      final now = clock.now();
      final nowUtc = clock.nowUtc();
      final after = DateTime.now();

      expect(!now.isBefore(before), isTrue);
      expect(!now.isAfter(after.add(const Duration(seconds: 1))), isTrue);
      expect(nowUtc.isUtc, isTrue);
    });

    test('FakeClock supports deterministic time and advance', () {
      final fake = FakeClock(DateTime.utc(2026, 12, 13, 9, 30));
      expect(fake.now(), DateTime.utc(2026, 12, 13, 9, 30));
      expect(fake.nowUtc(), DateTime.utc(2026, 12, 13, 9, 30));

      fake.advance(const Duration(hours: 2, minutes: 15));
      expect(fake.now(), DateTime.utc(2026, 12, 13, 11, 45));

      fake.current = DateTime.utc(2026, 12, 14);
      expect(fake.now(), DateTime.utc(2026, 12, 14));
    });

    test('clockProvider defaults to SystemClock and can be overridden', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(clockProvider), isA<SystemClock>());

      final fake = FakeClock(DateTime.utc(2026, 12, 13, 12));
      final overridden = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(fake)],
      );
      addTearDown(overridden.dispose);
      expect(
        overridden.read(clockProvider).now(),
        DateTime.utc(2026, 12, 13, 12),
      );
    });
  });

  group('date_math helpers', () {
    test(
      'dateOnly, addDays, daysBetween, isSameCalendarDate, formatIsoDate',
      () {
        final d = dateOnly(DateTime(2026, 3, 8, 17, 45));
        expect(d, DateTime.utc(2026, 3, 8));
        expect(addDays(d, 1), DateTime.utc(2026, 3, 9));
        expect(addDays(d, -1), DateTime.utc(2026, 3, 7));
        expect(
          daysBetween(DateTime.utc(2026, 3, 8), DateTime.utc(2026, 3, 15)),
          7,
        );
        expect(
          daysBetween(DateTime.utc(2026, 3, 15), DateTime.utc(2026, 3, 8)),
          -7,
        );
        expect(isSameCalendarDate(DateTime(2026, 3, 8, 23, 59), d), isTrue);
        expect(isSameCalendarDate(DateTime.utc(2026, 3, 9), d), isFalse);
        expect(formatIsoDate(DateTime.utc(2026, 3, 8)), '2026-03-08');
      },
    );

    test(
      'wallClockDateTime handles negative, normal, and overflow offsets',
      () {
        final d = DateTime.utc(2026, 12, 14);
        expect(wallClockDateTime(d, -60), DateTime(2026, 12, 13, 23));
        expect(wallClockDateTime(d, 0), DateTime(2026, 12, 14));
        expect(wallClockDateTime(d, 420), DateTime(2026, 12, 14, 7));
        expect(wallClockDateTime(d, 1440), DateTime(2026, 12, 15));
      },
    );
  });

  group('DayPolicy (including America/New_York DST)', () {
    test('fromProfile reads timeZone and falls back to UTC', () {
      expect(DayPolicy.fromProfile(null).timeZone, 'UTC');

      final profile = ProfileModel(
        id: _userId,
        userId: _userId,
        displayName: 'Saba',
        timeZone: 'America/New_York',
        createdAt: _ts,
        updatedAt: _ts,
      );
      final policy = DayPolicy.fromProfile(profile);
      expect(policy.timeZone, 'America/New_York');
      expect(policy.budgetMinutesPerDay, 1440);
      expect(policy, const DayPolicy(timeZone: 'America/New_York'));
      expect(
        policy.hashCode,
        const DayPolicy(timeZone: 'America/New_York').hashCode,
      );
      expect(policy.toString(), contains('America/New_York'));

      final blankProfile = profile.copyWith(timeZone: '   ');
      expect(DayPolicy.fromProfile(blankProfile).timeZone, 'UTC');
    });

    test('unknown timezone falls back safely to UTC', () {
      const policy = DayPolicy(timeZone: 'Mars/Olympus_Mons');
      expect(policy.resolveLocation(), tz.UTC);
    });

    test(
      'DST spring-forward (23h) and fall-back (25h) still have 24h budget',
      () {
        const nyPolicy = DayPolicy(timeZone: 'America/New_York');

        // 2026-03-08: US Eastern springs forward 02:00 EST -> 03:00 EDT (23h).
        final springForward = DateTime.utc(2026, 3, 8);
        expect(
          nyPolicy.realDayLength(springForward),
          const Duration(hours: 23),
        );
        expect(nyPolicy.budgetMinutesForDate(springForward), 1440);

        // 2026-11-01: US Eastern falls back 02:00 EDT -> 01:00 EST (25h day).
        final fallBack = DateTime.utc(2026, 11);
        expect(nyPolicy.realDayLength(fallBack), const Duration(hours: 25));
        expect(nyPolicy.budgetMinutesForDate(fallBack), 1440);

        // Standard day: 24h real day length, 24h budget.
        final standard = DateTime.utc(2026, 12, 13);
        expect(nyPolicy.realDayLength(standard), const Duration(hours: 24));
        expect(nyPolicy.budgetMinutesForDate(standard), 1440);

        // Clock at 2026-03-08 04:30 UTC is 2026-03-07 23:30 EST in New York.
        final clock = FakeClock(DateTime.utc(2026, 3, 8, 4, 30));
        expect(nyPolicy.today(clock), DateTime.utc(2026, 3, 7));
      },
    );
  });

  group('DayTask value type & helpers', () {
    test('timed, untimed, midnight-crossing, factories, copyWith, compare', () {
      final workLabel = _label();
      final sleep = _dayTask(
        id: 'sleep-1',
        title: 'Sleep',
        date: DateTime.utc(2026, 12, 14),
        startMinute: -60,
        durationMin: 480,
        label: workLabel,
        seriesId: 'series-sleep',
        occurrenceDate: DateTime.utc(2026, 12, 14),
        remindOffsetMin: 10,
      );

      expect(sleep.isTimed, isTrue);
      expect(sleep.isUntimed, isFalse);
      expect(sleep.isRepeating, isTrue);
      expect(sleep.crossesMidnight, isTrue);
      expect(sleep.endMinute, 420);
      expect(sleep.startDateTime, DateTime(2026, 12, 13, 23));
      expect(sleep.endDateTime, DateTime(2026, 12, 14, 7));

      final untimed = _dayTask(
        id: 'read-1',
        title: 'Read',
        kind: TaskKind.flexible,
        date: DateTime.utc(2026, 12, 14),
        durationMin: 45,
      );
      expect(untimed.isTimed, isFalse);
      expect(untimed.isUntimed, isTrue);
      expect(untimed.isRepeating, isFalse);
      expect(untimed.crossesMidnight, isFalse);
      expect(untimed.startDateTime, isNull);
      expect(untimed.endDateTime, isNull);
      expect(untimed.endMinute, isNull);

      final updated = sleep.copyWith(
        title: 'Long Sleep',
        clearLabel: true,
        clearStartMinute: true,
        clearSeriesId: true,
        clearOccurrenceDate: true,
        clearRemindOffsetMin: true,
        isException: true,
      );
      expect(updated.title, 'Long Sleep');
      expect(updated.label, isNull);
      expect(updated.startMinute, isNull);
      expect(updated.seriesId, isNull);
      expect(updated.occurrenceDate, isNull);
      expect(updated.remindOffsetMin, isNull);
      expect(updated.isException, isTrue);
      expect(updated == sleep, isFalse);
      expect(sleep, sleep.copyWith());
      expect(sleep.hashCode, sleep.copyWith().hashCode);
      expect(sleep.toString(), contains('Sleep'));

      // normalizeMidnightCrossing shifts 11 PM (8h) on Dec 13 -> Dec 14 at -60.
      final normalized = DayTask.normalizeMidnightCrossing(
        date: DateTime.utc(2026, 12, 13),
        startMinute: 1380,
        durationMin: 480,
      );
      expect(normalized.date, DateTime.utc(2026, 12, 14));
      expect(normalized.startMinute, -60);

      // Normal task ending at midnight stays on the same day.
      final sameDay = DayTask.normalizeMidnightCrossing(
        date: DateTime.utc(2026, 12, 13),
        startMinute: 1380,
        durationMin: 60,
      );
      expect(sameDay.date, DateTime.utc(2026, 12, 13));
      expect(sameDay.startMinute, 1380);

      final untimedNorm = DayTask.normalizeMidnightCrossing(
        date: DateTime.utc(2026, 12, 13),
        startMinute: null,
        durationMin: 60,
      );
      expect(untimedNorm.startMinute, isNull);

      // Factories from TaskModel and TaskSeriesModel.
      final model = TaskModel(
        id: 't-1',
        userId: _userId,
        title: 'Standup',
        labelId: workLabel.id,
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 14),
        startMinute: 540,
        durationMin: 30,
        createdAt: _ts,
        updatedAt: _ts,
      );
      final fromModel = DayTask.fromTaskModel(model, label: workLabel);
      expect(fromModel.id, 't-1');
      expect(fromModel.label, workLabel);

      final series = TaskSeriesModel(
        id: 's-1',
        userId: _userId,
        title: 'Gym',
        kind: TaskKind.flexible,
        startMinute: 420,
        durationMin: 60,
        rrule: 'FREQ=DAILY',
        startsOn: DateTime.utc(2026, 12),
        createdAt: _ts,
        updatedAt: _ts,
      );
      final fromSeries = DayTask.fromSeriesOccurrence(
        series,
        DateTime.utc(2026, 12, 14),
      );
      expect(fromSeries.id, 's-1_2026-12-14');
      expect(fromSeries.isRepeating, isTrue);

      // Compare ordering: date -> timed before untimed -> start -> duration
      // -> title -> id.
      final list = [
        untimed,
        _dayTask(
          id: 'b',
          title: 'B',
          date: DateTime.utc(2026, 12, 14),
          startMinute: 600,
          durationMin: 60,
        ),
        _dayTask(
          id: 'a2',
          title: 'A',
          date: DateTime.utc(2026, 12, 14),
          startMinute: 600,
          durationMin: 60,
        ),
        _dayTask(
          id: 'a1',
          title: 'A',
          date: DateTime.utc(2026, 12, 14),
          startMinute: 600,
          durationMin: 60,
        ),
        _dayTask(
          id: 'short',
          title: 'Z',
          date: DateTime.utc(2026, 12, 14),
          startMinute: 600,
          durationMin: 30,
        ),
        sleep,
        _dayTask(
          id: 'prev',
          title: 'Prev',
          date: DateTime.utc(2026, 12, 13),
          startMinute: 900,
          durationMin: 60,
        ),
      ]..sort(DayTask.compare);
      expect(list.map((t) => t.id).toList(), [
        'prev',
        'sleep-1',
        'short',
        'a1',
        'a2',
        'b',
        'read-1',
      ]);
    });
  });

  group('DayBudget (table-driven)', () {
    final day = DateTime.utc(2026, 12, 13);
    final nextDay = DateTime.utc(2026, 12, 14);
    final sleepNextDay = _dayTask(
      id: 'sleep-14',
      title: 'Sleep',
      date: nextDay,
      startMinute: -60, // 11 PM Dec 13 -> 7 AM Dec 14 (8h)
      durationMin: 480,
    );

    final cases =
        <
          ({
            String name,
            DateTime date,
            List<DayTask> tasks,
            DayPolicy policy,
            int fixedMin,
            int flexibleMin,
            int plannedMin,
            int availableMin,
            int overByMin,
            int untimedMin,
            int taskCount,
            List<String> countsTomorrowIds,
          })
        >[
          (
            name: 'empty day',
            date: day,
            tasks: const [],
            policy: const DayPolicy(),
            fixedMin: 0,
            flexibleMin: 0,
            plannedMin: 0,
            availableMin: 1440,
            overByMin: 0,
            untimedMin: 0,
            taskCount: 0,
            countsTomorrowIds: const [],
          ),
          (
            name: '24h exactly',
            date: day,
            tasks: [
              _dayTask(id: 'f1', date: day, startMinute: 0, durationMin: 960),
              _dayTask(
                id: 'fl1',
                kind: TaskKind.flexible,
                date: day,
                startMinute: 960,
                durationMin: 480,
              ),
            ],
            policy: const DayPolicy(),
            fixedMin: 960,
            flexibleMin: 480,
            plannedMin: 1440,
            availableMin: 0,
            overByMin: 0,
            untimedMin: 0,
            taskCount: 2,
            countsTomorrowIds: const [],
          ),
          (
            name: 'over 24h by 1h 30m',
            date: day,
            tasks: [
              _dayTask(id: 'f1', date: day, startMinute: 0, durationMin: 900),
              _dayTask(
                id: 'fl1',
                kind: TaskKind.flexible,
                date: day,
                startMinute: 900,
                durationMin: 540,
              ),
              _dayTask(
                id: 'fl2',
                kind: TaskKind.flexible,
                date: day,
                durationMin: 90,
              ),
            ],
            policy: const DayPolicy(),
            fixedMin: 900,
            flexibleMin: 630,
            plannedMin: 1530,
            availableMin: 0,
            overByMin: 90,
            untimedMin: 90,
            taskCount: 3,
            countsTomorrowIds: const [],
          ),
          (
            name: 'untimed tasks (both Fixed and Flexible) count in totals',
            date: day,
            tasks: [
              _dayTask(id: 'uf', date: day, durationMin: 120),
              _dayTask(
                id: 'ufl',
                kind: TaskKind.flexible,
                date: day,
                durationMin: 60,
              ),
            ],
            policy: const DayPolicy(),
            fixedMin: 120,
            flexibleMin: 60,
            plannedMin: 180,
            availableMin: 1260,
            overByMin: 0,
            untimedMin: 180,
            taskCount: 2,
            countsTomorrowIds: const [],
          ),
          (
            name:
                'midnight-crossing sleep on evening before '
                '(0 min, countsTomorrow)',
            date: day,
            tasks: [sleepNextDay],
            policy: const DayPolicy(),
            fixedMin: 0,
            flexibleMin: 0,
            plannedMin: 0,
            availableMin: 1440,
            overByMin: 0,
            untimedMin: 0,
            taskCount: 0,
            countsTomorrowIds: const ['sleep-14'],
          ),
          (
            name: 'midnight-crossing sleep on end day (counts all 8h = 480m)',
            date: nextDay,
            tasks: [sleepNextDay],
            policy: const DayPolicy(),
            fixedMin: 480,
            flexibleMin: 0,
            plannedMin: 480,
            availableMin: 960,
            overByMin: 0,
            untimedMin: 0,
            taskCount: 1,
            countsTomorrowIds: const [],
          ),
          (
            name: 'DST spring-forward day in America/New_York still uses 24h budget',
            date: DateTime.utc(2026, 3, 8),
            tasks: [
              _dayTask(
                id: 'sleep-dst',
                date: DateTime.utc(2026, 3, 8),
                startMinute: -60,
                durationMin: 480,
              ),
            ],
            policy: const DayPolicy(timeZone: 'America/New_York'),
            fixedMin: 480,
            flexibleMin: 0,
            plannedMin: 480,
            availableMin: 960,
            overByMin: 0,
            untimedMin: 0,
            taskCount: 1,
            countsTomorrowIds: const [],
          ),
        ];

    for (final c in cases) {
      test(c.name, () {
        final budget = DayBudget.compute(
          date: c.date,
          tasks: c.tasks,
          policy: c.policy,
        );
        expect(budget.fixedMin, c.fixedMin);
        expect(budget.flexibleMin, c.flexibleMin);
        expect(budget.plannedMin, c.plannedMin);
        expect(budget.availableMin, c.availableMin);
        expect(budget.overByMin, c.overByMin);
        expect(budget.untimedMin, c.untimedMin);
        expect(budget.taskCount, c.taskCount);
        expect(budget.isOverBudget, c.overByMin > 0);
        expect(budget.isEmpty, c.taskCount == 0);
        expect(
          budget.countsTomorrow.map((t) => t.id).toList(),
          c.countsTomorrowIds,
        );
      });
    }

    test('equality, hashCode, and toString', () {
      final a = DayBudget.compute(date: day, tasks: [sleepNextDay]);
      final b = DayBudget.compute(date: day, tasks: [sleepNextDay]);
      final c = DayBudget.compute(date: day, tasks: const []);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == c, isFalse);
      expect(a.toString(), contains('countsTomorrow: 1'));
    });
  });

  group('FreeSlots (table-driven)', () {
    final day = DateTime.utc(2026, 12, 13);
    final nextDay = DateTime.utc(2026, 12, 14);

    final cases =
        <
          ({
            String name,
            List<DayTask> tasks,
            List<DayTask> countsTomorrow,
            List<(int, int, int)> expected,
          })
        >[
          (
            name: 'empty day -> single 24H slot 12 AM to 12 AM',
            tasks: const [],
            countsTomorrow: const [],
            expected: const [(0, 1440, 1440)],
          ),
          (
            name: 'untimed tasks only -> single 24H slot',
            tasks: [
              _dayTask(id: 'u1', date: day, durationMin: 120),
              _dayTask(
                id: 'u2',
                kind: TaskKind.flexible,
                date: day,
                durationMin: 60,
              ),
            ],
            countsTomorrow: const [],
            expected: const [(0, 1440, 1440)],
          ),
          (
            name: 'overlapping Flexible tasks merge cleanly',
            tasks: [
              _dayTask(
                id: 'fl1',
                kind: TaskKind.flexible,
                date: day,
                startMinute: 600, // 10 AM - 12 PM
                durationMin: 120,
              ),
              _dayTask(
                id: 'fl2',
                kind: TaskKind.flexible,
                date: day,
                startMinute: 660, // 11 AM - 1 PM
                durationMin: 120,
              ),
              _dayTask(
                id: 'u',
                kind: TaskKind.flexible,
                date: day,
                durationMin: 90, // untimed ignored
              ),
            ],
            countsTomorrow: const [],
            expected: const [(0, 600, 600), (780, 1440, 660)],
          ),
          (
            name: 'back-to-back tasks leave no zero-length gap',
            tasks: [
              _dayTask(id: 't1', date: day, startMinute: 480, durationMin: 120),
              _dayTask(id: 't2', date: day, startMinute: 600, durationMin: 120),
            ],
            countsTomorrow: const [],
            expected: const [(0, 480, 480), (720, 1440, 720)],
          ),
          (
            name: 'full 24h day has zero free slots',
            tasks: [
              _dayTask(id: 'all', date: day, startMinute: 0, durationMin: 1440),
            ],
            countsTomorrow: const [],
            expected: const [],
          ),
          (
            name:
                'midnight-crossing sleep on evening before blocks '
                '11 PM - 12 AM',
            tasks: [
              _dayTask(
                id: 'sleep-next',
                date: nextDay,
                startMinute: -60,
                durationMin: 480,
              ),
            ],
            countsTomorrow: const [],
            expected: const [(0, 1380, 1380)],
          ),
          (
            name: 'explicit countsTomorrow list blocks 11 PM - 12 AM',
            tasks: [
              _dayTask(
                id: 'morning',
                date: day,
                startMinute: 0,
                durationMin: 420,
              ),
            ],
            countsTomorrow: [
              _dayTask(
                id: 'sleep-next',
                date: nextDay,
                startMinute: -60,
                durationMin: 480,
              ),
            ],
            expected: const [(420, 1380, 960)],
          ),
        ];

    for (final c in cases) {
      test(c.name, () {
        final slots = FreeSlots.compute(
          date: day,
          tasks: c.tasks,
          countsTomorrow: c.countsTomorrow,
        );
        expect(
          slots.map((s) => (s.start, s.end, s.length)).toList(),
          c.expected,
        );
        for (final slot in slots) {
          expect(slot.durationMin, slot.length);
        }
      });
    }

    test('FreeSlot equality, hashCode, toString', () {
      const a = FreeSlot(startMinute: 0, endMinute: 600);
      const b = FreeSlot(startMinute: 0, endMinute: 600);
      const c = FreeSlot(startMinute: 600, endMinute: 1440);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == c, isFalse);
      expect(a.toString(), 'FreeSlot(start: 0, end: 600, length: 600)');
    });
  });

  group('FixedOverlapChecker (including repeat occurrences)', () {
    final day = DateTime.utc(2026, 12, 14); // Monday
    const engine = RruleRecurrenceEngine();
    final standupSeries = TaskSeriesModel(
      id: 'series-standup',
      userId: _userId,
      title: 'Daily Standup',
      kind: TaskKind.fixed,
      startMinute: 600, // 10:00 - 10:30
      durationMin: 30,
      rrule: 'FREQ=WEEKLY;BYDAY=MO,WE,FR',
      startsOn: DateTime.utc(2026, 12),
      createdAt: _ts,
      updatedAt: _ts,
    );
    final expanded = engine.expandSeries(standupSeries, from: day, to: day);
    final existing = <DayTask>[
      ...expanded,
      _dayTask(
        id: 'flex-10',
        title: 'Flexible Reading',
        kind: TaskKind.flexible,
        date: day,
        startMinute: 600,
        durationMin: 60,
      ),
      _dayTask(
        id: 'untimed-fixed',
        title: 'Untimed Fixed',
        date: day,
        durationMin: 60,
      ),
      _dayTask(
        id: 'sleep-next',
        title: 'Sleep',
        date: DateTime.utc(2026, 12, 15),
        startMinute: -60, // 11 PM Dec 14 - 7 AM Dec 15
        durationMin: 480,
      ),
    ];

    final cases =
        <
          ({
            String name,
            DayTask candidate,
            String? ignoreTaskId,
            List<String> expectedConflictIds,
          })
        >[
          (
            name: 'timed Fixed conflicts with repeat occurrence',
            candidate: _dayTask(
              id: 'cand',
              date: day,
              startMinute: 615,
              durationMin: 45,
            ),
            ignoreTaskId: null,
            expectedConflictIds: const ['series-standup_2026-12-14'],
          ),
          (
            name:
                'back-to-back Fixed after repeat occurrence does not conflict',
            candidate: _dayTask(
              id: 'cand',
              date: day,
              startMinute: 630,
              durationMin: 30,
            ),
            ignoreTaskId: null,
            expectedConflictIds: const [],
          ),
          (
            name: 'Flexible candidate overlapping Fixed never conflicts',
            candidate: _dayTask(
              id: 'cand',
              kind: TaskKind.flexible,
              date: day,
              startMinute: 600,
              durationMin: 30,
            ),
            ignoreTaskId: null,
            expectedConflictIds: const [],
          ),
          (
            name: 'untimed Fixed candidate never conflicts',
            candidate: _dayTask(id: 'cand', date: day, durationMin: 60),
            ignoreTaskId: null,
            expectedConflictIds: const [],
          ),
          (
            name: 'ignoreTaskId excludes task being edited',
            candidate: _dayTask(
              id: 'series-standup_2026-12-14',
              date: day,
              startMinute: 600,
              durationMin: 30,
            ),
            ignoreTaskId: 'series-standup_2026-12-14',
            expectedConflictIds: const [],
          ),
          (
            name:
                'late-evening Fixed overlaps next day midnight-crossing Sleep',
            candidate: _dayTask(
              id: 'late-call',
              date: day,
              startMinute: 1350, // 10:30 PM - 11:30 PM
              durationMin: 60,
            ),
            ignoreTaskId: null,
            expectedConflictIds: const ['sleep-next'],
          ),
        ];

    for (final c in cases) {
      test(c.name, () {
        final conflicts = FixedOverlapChecker.findConflicts(
          candidate: c.candidate,
          existing: existing,
          ignoreTaskId: c.ignoreTaskId,
        );
        expect(conflicts.map((t) => t.id).toList(), c.expectedConflictIds);
        expect(
          FixedOverlapChecker.hasConflict(
            candidate: c.candidate,
            existing: existing,
            ignoreTaskId: c.ignoreTaskId,
          ),
          c.expectedConflictIds.isNotEmpty,
        );
      });
    }
  });

  group('Completion rules & planned vs completed', () {
    final day = DateTime.utc(2026, 12, 13);
    final timedTask = _dayTask(
      id: 'work',
      title: 'Work',
      date: day,
      startMinute: 540, // 9:00 AM
      durationMin: 60, // ends 10:00 AM
    );
    final untimedTask = _dayTask(
      id: 'read',
      title: 'Read',
      kind: TaskKind.flexible,
      date: day,
      durationMin: 45,
    );
    final sleepTask = _dayTask(
      id: 'sleep',
      title: 'Sleep',
      date: DateTime.utc(2026, 12, 14),
      startMinute: -60, // 11 PM Dec 13 -> 7 AM Dec 14
      durationMin: 480,
    );

    final cases = <({String name, DayTask task, DateTime now, bool expected})>[
      (
        name: 'timed: 1 second before end minute is NOT completed',
        task: timedTask,
        now: DateTime(2026, 12, 13, 9, 59, 59),
        expected: false,
      ),
      (
        name: 'timed: at exact end minute IS completed',
        task: timedTask,
        now: DateTime(2026, 12, 13, 10),
        expected: true,
      ),
      (
        name: 'timed: 1 minute after end minute IS completed',
        task: timedTask,
        now: DateTime(2026, 12, 13, 10, 1),
        expected: true,
      ),
      (
        name: 'untimed: 23:59:59 on same day is NOT completed',
        task: untimedTask,
        now: DateTime(2026, 12, 13, 23, 59, 59),
        expected: false,
      ),
      (
        name: 'untimed: 00:00:00 next day IS completed',
        task: untimedTask,
        now: DateTime(2026, 12, 14),
        expected: true,
      ),
      (
        name: 'midnight-crossing: 06:59:59 on end day is NOT completed',
        task: sleepTask,
        now: DateTime(2026, 12, 14, 6, 59, 59),
        expected: false,
      ),
      (
        name: 'midnight-crossing: 07:00:00 on end day IS completed',
        task: sleepTask,
        now: DateTime(2026, 12, 14, 7),
        expected: true,
      ),
    ];

    for (final c in cases) {
      test(c.name, () {
        expect(isTaskCompleted(c.task, c.now), c.expected);
        expect(isTaskCompletedAt(c.task, clock: FakeClock(c.now)), c.expected);
      });
    }

    test('isTaskCompletedAt respects DayPolicy timezone across DST', () {
      const ny = DayPolicy(timeZone: 'America/New_York');
      final dstTask = _dayTask(
        id: 'dst-work',
        date: DateTime.utc(2026, 3, 8),
        startMinute: 540, // 9:00 AM EDT
        durationMin: 60, // ends 10:00 AM EDT = 14:00 UTC
      );
      expect(
        isTaskCompletedAt(
          dstTask,
          clock: FakeClock(DateTime.utc(2026, 3, 8, 13, 59, 59)),
          policy: ny,
        ),
        isFalse,
      );
      expect(
        isTaskCompletedAt(
          dstTask,
          clock: FakeClock(DateTime.utc(2026, 3, 8, 14)),
          policy: ny,
        ),
        isTrue,
      );
    });

    test(
      'computeCompletionSummary aggregates planned vs completed over range',
      () {
        final tasks = [
          _dayTask(
            id: 'out-before',
            date: DateTime.utc(2026, 12, 12),
            startMinute: 480,
            durationMin: 60,
          ),
          timedTask, // 60m Fixed, ends Dec 13 10:00
          _dayTask(
            id: 'flex-done',
            kind: TaskKind.flexible,
            date: day,
            startMinute: 660, // 11:00 - 12:00
            durationMin: 60,
          ),
          untimedTask, // 45m Flexible, ends Dec 14 00:00
          sleepTask, // 480m Fixed, ends Dec 14 07:00
          _dayTask(
            id: 'out-after',
            date: DateTime.utc(2026, 12, 15),
            startMinute: 480,
            durationMin: 60,
          ),
        ];

        final clock = FakeClock(DateTime(2026, 12, 13, 12, 30));
        final summary = computeCompletionSummary(
          tasks: tasks,
          now: clock.now(),
          from: DateTime.utc(2026, 12, 13),
          to: DateTime.utc(2026, 12, 14),
        );
        expect(summary.plannedMin, 645);
        expect(summary.completedMin, 120);
        expect(summary.remainingMin, 525);
        expect(summary.plannedCount, 4);
        expect(summary.completedCount, 2);
        expect(summary.remainingCount, 2);
        expect(summary.fixedPlannedMin, 540);
        expect(summary.fixedCompletedMin, 60);
        expect(summary.flexiblePlannedMin, 105);
        expect(summary.flexibleCompletedMin, 60);
        expect(summary.completionRatio, closeTo(120 / 645, 1e-9));

        final sameSummary = computeCompletionSummary(
          tasks: tasks,
          now: clock.now(),
          from: DateTime.utc(2026, 12, 13),
          to: DateTime.utc(2026, 12, 14),
        );
        expect(summary, sameSummary);

        final empty = computeCompletionSummary(
          tasks: const [],
          now: clock.now(),
        );
        expect(empty.completionRatio, 0.0);
        expect(summary == empty, isFalse);
        expect(summary.hashCode, isNonZero);
        expect(summary.toString(), contains('completedMin: 120'));
      },
    );
  });

  group('Todo overdue rules across date boundary', () {
    test('todo becomes overdue as FakeClock crosses midnight', () {
      final todo = _todo(id: 'td-1', date: DateTime.utc(2026, 12, 13));
      final clock = FakeClock(DateTime.utc(2026, 12, 13, 23, 59, 59));
      const policy = DayPolicy();

      expect(isTodoOverdueNow(todo, clock: clock, policy: policy), isFalse);
      expect(isTodoOverdueNow(todo, clock: clock), isFalse);

      clock.advance(const Duration(seconds: 2)); // 2026-12-14 00:00:01 UTC
      expect(isTodoOverdueNow(todo, clock: clock, policy: policy), isTrue);
      expect(isTodoOverdueNow(todo, clock: clock), isTrue);
    });

    test(
      'overdueTodoCount and overdueTodos handle done, deleted, future, sort',
      () {
        final today = DateTime.utc(2026, 12, 14);
        final todos = [
          _todo(id: 'past-2', date: DateTime.utc(2026, 12, 13), sortOrder: 2),
          _todo(id: 'past-1', date: DateTime.utc(2026, 12, 13), sortOrder: 1),
          _todo(id: 'past-1b', date: DateTime.utc(2026, 12, 13), sortOrder: 1),
          _todo(id: 'oldest', date: DateTime.utc(2026, 12, 11)),
          _todo(
            id: 'past-done',
            date: DateTime.utc(2026, 12, 12),
            doneAt: DateTime.utc(2026, 12, 12, 18),
          ),
          _todo(
            id: 'past-deleted',
            date: DateTime.utc(2026, 12, 12),
            deletedAt: DateTime.utc(2026, 12, 12, 19),
          ),
          _todo(id: 'today', date: today),
          _todo(id: 'tomorrow', date: DateTime.utc(2026, 12, 15)),
        ];

        expect(overdueTodoCount(todos, today), 4);
        expect(overdueTodos(todos, today).map((t) => t.id).toList(), [
          'oldest',
          'past-1',
          'past-1b',
          'past-2',
        ]);
      },
    );
  });

  group('Countdown (hoursLeftToday, 5 decimals, DST)', () {
    final cases =
        <
          ({
            String name,
            DateTime now,
            DayPolicy? policy,
            double expectedHours,
            String expectedFormatted,
          })
        >[
          (
            name: '00:00:00 UTC -> 24.00000',
            now: DateTime.utc(2026, 12, 13),
            policy: const DayPolicy(),
            expectedHours: 24.0,
            expectedFormatted: '24.00000',
          ),
          (
            name: '12:00:00 UTC -> 12.00000',
            now: DateTime.utc(2026, 12, 13, 12),
            policy: const DayPolicy(),
            expectedHours: 12.0,
            expectedFormatted: '12.00000',
          ),
          (
            name: '23:59:59 UTC -> 0.00028',
            now: DateTime.utc(2026, 12, 13, 23, 59, 59),
            policy: const DayPolicy(),
            expectedHours: 1 / 3600,
            expectedFormatted: '0.00028',
          ),
          (
            name: 'UTC without DayPolicy -> 12.00000',
            now: DateTime.utc(2026, 12, 13, 12),
            policy: null,
            expectedHours: 12.0,
            expectedFormatted: '12.00000',
          ),
          (
            name: 'Local DateTime without DayPolicy at 12:00:00 -> 12.00000',
            now: DateTime(2026, 12, 13, 12),
            policy: null,
            expectedHours: 12.0,
            expectedFormatted: '12.00000',
          ),
          (
            name:
                'America/New_York DST spring-forward 00:00:00 EST -> 23.00000',
            // 2026-03-08 00:00:00 EST = 2026-03-08 05:00:00 UTC
            now: DateTime.utc(2026, 3, 8, 5),
            policy: const DayPolicy(timeZone: 'America/New_York'),
            expectedHours: 23.0,
            expectedFormatted: '23.00000',
          ),
          (
            name:
                'America/New_York DST spring-forward 01:30:00 EST -> 21.50000',
            // 2026-03-08 01:30:00 EST = 2026-03-08 06:30:00 UTC
            now: DateTime.utc(2026, 3, 8, 6, 30),
            policy: const DayPolicy(timeZone: 'America/New_York'),
            expectedHours: 21.5,
            expectedFormatted: '21.50000',
          ),
          (
            name:
                'America/New_York DST spring-forward 12:00:00 EDT -> 12.00000',
            // 2026-03-08 12:00:00 EDT = 2026-03-08 16:00:00 UTC
            now: DateTime.utc(2026, 3, 8, 16),
            policy: const DayPolicy(timeZone: 'America/New_York'),
            expectedHours: 12.0,
            expectedFormatted: '12.00000',
          ),
          (
            name: 'America/New_York DST fall-back 00:00:00 EDT -> 25.00000',
            // 2026-11-01 00:00:00 EDT = 2026-11-01 04:00:00 UTC
            now: DateTime.utc(2026, 11, 1, 4),
            policy: const DayPolicy(timeZone: 'America/New_York'),
            expectedHours: 25.0,
            expectedFormatted: '25.00000',
          ),
        ];

    for (final c in cases) {
      test(c.name, () {
        final clock = FakeClock(c.now);
        expect(
          hoursLeftToday(c.now, policy: c.policy),
          closeTo(c.expectedHours, 1e-9),
        );
        expect(
          hoursLeftTodayFromClock(clock, policy: c.policy),
          closeTo(c.expectedHours, 1e-9),
        );
        expect(
          formatHoursLeftToday(c.now, policy: c.policy),
          c.expectedFormatted,
        );
        expect(
          formatHoursLeftLabel(c.now, policy: c.policy),
          '${c.expectedFormatted} hours left today',
        );
      });
    }

    test('TZDateTime passed directly without policy respects DST', () {
      const nyPolicy = DayPolicy(timeZone: 'America/New_York');
      final nyLoc = nyPolicy.resolveLocation();
      final springMidnight = tz.TZDateTime(nyLoc, 2026, 3, 8);
      expect(hoursLeftToday(springMidnight), closeTo(23.0, 1e-9));
      expect(formatHoursLeftToday(springMidnight), '23.00000');
    });
  });

  group('Duration & time-range formatting (Figma copy)', () {
    test('formatDurationUpper matches Figma chips', () {
      const cases = <(int, String)>[
        (0, '0M'),
        (-10, '0M'),
        (45, '45M'),
        (240, '4H'),
        (330, '5H 30M'),
        (1440, '24H'),
      ];
      for (final (min, expected) in cases) {
        expect(formatDurationUpper(min), expected, reason: 'min=$min');
      }
    });

    test('formatDurationLower matches Figma summaries', () {
      const cases = <(int, String)>[
        (0, '0h'),
        (-5, '0h'),
        (45, '45m'),
        (480, '8h'),
        (90, '1h 30m'),
        (1160, '19h 20m'),
      ];
      for (final (min, expected) in cases) {
        expect(formatDurationLower(min), expected, reason: 'min=$min');
      }
    });

    test('formatDurationLong matches Task Detail pills', () {
      const cases = <(int, String)>[
        (0, '0 mins'),
        (1, '1 min'),
        (45, '45 mins'),
        (60, '1 hour'),
        (180, '3 hours'),
        (90, '1h 30m'),
      ];
      for (final (min, expected) in cases) {
        expect(formatDurationLong(min), expected, reason: 'min=$min');
      }
    });

    test('formatMinuteOfDay, formatTimeRange, formatTaskTimeRange', () {
      expect(formatTimeRange(660, 840), '11 AM \u2013 2 PM');
      expect(formatTimeRange(900, 1230), '3 PM \u2013 8:30 PM');
      expect(formatTimeRange(0, 1440), '12 AM \u2013 12 AM');
      expect(formatTimeRange(-60, 420), '11 PM \u2013 7 AM');
      expect(formatMinuteOfDay(720), '12 PM');
      expect(formatMinuteOfDay(754), '12:34 PM');

      final timed = _dayTask(
        id: 't',
        date: DateTime.utc(2026, 12, 13),
        startMinute: 660,
        durationMin: 180,
      );
      final untimed = _dayTask(
        id: 'u',
        date: DateTime.utc(2026, 12, 13),
        durationMin: 60,
      );
      expect(formatTaskTimeRange(timed), '11 AM \u2013 2 PM');
      expect(formatTaskTimeRange(untimed), isNull);
    });
  });
}
