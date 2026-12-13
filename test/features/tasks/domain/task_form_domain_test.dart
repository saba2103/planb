import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

void main() {
  const engine = RruleRecurrenceEngine();
  final tuesday = DateTime.utc(2026, 12, 9); // Wednesday actually? Let's check:
  // 2026-12-08 is Tuesday, 2026-12-09 is Wednesday.
  final anchorTue = DateTime.utc(2026, 12, 8);
  final anchorWed = tuesday;

  group('TaskRepeatConfig', () {
    test('round-trips every preset through RRULE and TaskSeriesModel', () {
      final ts = DateTime.utc(2026, 12, 8);
      final cases = <TaskRepeatConfig>[
        TaskRepeatConfig.daily(),
        TaskRepeatConfig.weekly(anchorTue),
        TaskRepeatConfig.weekdays(),
        TaskRepeatConfig.chosenWeekdays(const <RecurrenceWeekday>{
          RecurrenceWeekday.monday,
          RecurrenceWeekday.wednesday,
          RecurrenceWeekday.friday,
        }),
        TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.weekly,
          interval: 2,
          weekdays: const <RecurrenceWeekday>{
            RecurrenceWeekday.tuesday,
            RecurrenceWeekday.thursday,
          },
          endType: CustomRepeatEndType.afterCount,
        ),
        TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.monthly,
          monthlyDay: 15,
          endType: CustomRepeatEndType.onDate,
          endDate: DateTime.utc(2027, 3, 31),
        ),
        TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.daily,
          interval: 3,
        ),
      ];

      for (final config in cases) {
        final spec = config.toRecurrenceSpec(anchorTue);
        expect(spec, isNotNull);
        final rrule = engine.buildRrule(spec!);
        final series = TaskSeriesModel(
          id: 's1',
          userId: 'u1',
          title: 'Test',
          kind: TaskKind.fixed,
          durationMin: 60,
          rrule: rrule,
          startsOn: anchorTue,
          endsOn: config.effectiveEndsOn(),
          createdAt: ts,
          updatedAt: ts,
        );
        final parsed = TaskRepeatConfig.fromSeries(series, engine);
        expect(parsed.preset, config.preset);
        expect(parsed.toRecurrenceSpec(anchorTue), spec);
      }
    });

    test('produces calm Figma summary strings for all presets & custom', () {
      expect(
        const TaskRepeatConfig.none().summary(anchorTue),
        'Does not repeat',
      );
      expect(TaskRepeatConfig.daily().summary(anchorTue), 'Daily');
      expect(
        TaskRepeatConfig.weekly(anchorTue).summary(anchorTue),
        'Weekly · Every Tuesday',
      );
      expect(TaskRepeatConfig.weekdays().summary(anchorTue), 'Mon – Fri');
      expect(
        TaskRepeatConfig.chosenWeekdays(const <RecurrenceWeekday>{
          RecurrenceWeekday.monday,
          RecurrenceWeekday.wednesday,
          RecurrenceWeekday.friday,
        }).summary(anchorTue),
        'Mon, Wed, Fri',
      );
      expect(
        TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.weekly,
          interval: 2,
          weekdays: const <RecurrenceWeekday>{
            RecurrenceWeekday.tuesday,
            RecurrenceWeekday.thursday,
          },
          endType: CustomRepeatEndType.afterCount,
        ).summary(anchorTue),
        'Every 2 weeks on Tue and Thu · 10 times',
      );
      expect(
        TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.monthly,
          monthlyDay: 9,
          endType: CustomRepeatEndType.onDate,
          endDate: DateTime.utc(2027, 3, 31),
        ).summary(anchorWed),
        'Every month on day 9 · until 31 Mar 2027',
      );
    });
  });

  group('TaskReminderOption', () {
    test('defaults to 10 min for timed Fixed and Off for Flexible/untimed', () {
      expect(defaultRemindOffsetMin(kind: TaskKind.fixed, hasTime: true), 10);
      expect(
        defaultRemindOffsetMin(kind: TaskKind.fixed, hasTime: false),
        isNull,
      );
      expect(
        defaultRemindOffsetMin(kind: TaskKind.flexible, hasTime: true),
        isNull,
      );
      expect(
        defaultRemindOffsetMin(kind: TaskKind.flexible, hasTime: false),
        isNull,
      );
      expect(formatReminderOffset(null), 'Off');
      expect(formatReminderOffset(0), 'At start');
      expect(formatReminderOffset(15), '15 min before');
      expect(formatReminderOffset(60), '1 hour before');
    });
  });

  group('TaskFormState validation, midnight rule, and conflict detection', () {
    test(
      'normalizes midnight-crossing tasks onto end day with negative start',
      () {
        final sleep = TaskFormState(
          title: 'Sleep',
          date: anchorTue,
          startMinute: 23 * 60, // 11 PM Tue
          durationMin: 8 * 60, // 8h -> 7 AM Wed
        );
        expect(sleep.crossesMidnight, isTrue);
        expect(sleep.storageSchedule.date, anchorWed);
        expect(sleep.storageSchedule.startMinute, -60);
        expect(sleep.effectiveCountDate, anchorWed);

        // Loading that stored task back restores display Tue + 11:00 PM!
        final stored = TaskModel(
          id: 't-sleep',
          userId: 'u1',
          title: 'Sleep',
          kind: TaskKind.fixed,
          date: anchorWed,
          startMinute: -60,
          durationMin: 480,
          createdAt: anchorTue,
          updatedAt: anchorTue,
        );
        final loaded = TaskFormState.fromEditTarget(
          target: TaskEditTarget.oneOff(stored),
          recurrenceEngine: engine,
        );
        expect(loaded.date, anchorTue);
        expect(loaded.startMinute, 23 * 60);
        expect(loaded.crossesMidnight, isTrue);
      },
    );

    test('validates empty title, invalid duration, and invalid repeat end', () {
      final invalid = TaskFormState(
        date: anchorTue,
        durationMin: 0,
        repeat: TaskRepeatConfig.custom(
          frequency: RecurrenceFrequency.daily,
          endType: CustomRepeatEndType.onDate,
          endDate: DateTime.utc(2026, 12),
        ),
      );
      final v = invalid.validate();
      expect(v.isValid, isFalse);
      expect(v.titleError, isNotNull);
      expect(v.durationError, isNotNull);
      expect(v.repeatError, isNotNull);
    });

    test('detectFormConflict flags only timed Fixed vs timed Fixed', () {
      final existing = <DayTask>[
        DayTask(
          id: 'fixed-travel',
          title: 'Travel',
          kind: TaskKind.fixed,
          date: anchorTue,
          startMinute: 630, // 10:30 AM - 11:00 AM
          durationMin: 30,
        ),
        DayTask(
          id: 'flex-lunch',
          title: 'Lunch',
          kind: TaskKind.flexible,
          date: anchorTue,
          startMinute: 780, // 1:00 PM - 2:00 PM
          durationMin: 60,
        ),
      ];

      // Timed Fixed overlaps Timed Fixed -> conflict + suggested 11 AM!
      final clashing = TaskFormState(
        title: 'Team call',
        date: anchorTue,
        startMinute: 630,
      );
      final conflict = detectFormConflict(
        state: clashing,
        existingTasks: existing,
        recurrenceEngine: engine,
      );
      expect(conflict, isNotNull);
      expect(conflict!.conflictingTask.title, 'Travel');
      expect(conflict.suggestedStartMinute, 660); // 11:00 AM

      // Flexible overlapping Timed Fixed -> no conflict.
      expect(
        detectFormConflict(
          state: clashing.copyWith(kind: TaskKind.flexible),
          existingTasks: existing,
          recurrenceEngine: engine,
        ),
        isNull,
      );

      // Untimed Fixed -> no conflict.
      expect(
        detectFormConflict(
          state: clashing.copyWith(clearStartMinute: true),
          existingTasks: existing,
          recurrenceEngine: engine,
        ),
        isNull,
      );

      // Timed Fixed overlapping Flexible -> no conflict.
      expect(
        detectFormConflict(
          state: TaskFormState(
            title: 'Client review',
            date: anchorTue,
            startMinute: 780,
          ),
          existingTasks: existing,
          recurrenceEngine: engine,
        ),
        isNull,
      );

      // Timed Fixed repeating task detects conflict on a future occurrence!
      final futureFixed = <DayTask>[
        DayTask(
          id: 'future-fixed',
          title: 'Board sync',
          kind: TaskKind.fixed,
          date: addDays(anchorTue, 2), // Thu
          startMinute: 600,
          durationMin: 60,
        ),
      ];
      final repeatingDraft = TaskFormState(
        title: 'Daily standup',
        date: anchorTue,
        startMinute: 600,
        durationMin: 30,
        repeat: TaskRepeatConfig.daily(),
      );
      final repeatConflict = detectFormConflict(
        state: repeatingDraft,
        existingTasks: futureFixed,
        recurrenceEngine: engine,
      );
      expect(repeatConflict, isNotNull);
      expect(repeatConflict!.conflictingTask.title, 'Board sync');
      expect(repeatConflict.conflictDate, addDays(anchorTue, 2));
    });

    test(
      'computeFormBudgetImpact projects available and over-24h accurately',
      () {
        final workLabel = LabelModel(
          id: 'l-work',
          userId: 'u1',
          name: 'Work',
          colourKey: 'blue',
          createdAt: anchorTue,
          updatedAt: anchorTue,
        );
        final existing = <DayTask>[
          DayTask(
            id: 't1',
            title: 'Work',
            kind: TaskKind.fixed,
            date: anchorTue,
            startMinute: 540,
            durationMin: 1200, // 20h
          ),
        ];
        final fits = computeFormBudgetImpact(
          state: TaskFormState(
            title: 'Gym',
            date: anchorTue,
            startMinute: 60,
            durationMin: 120,
          ),
          existingTasks: existing,
          selectedLabel: workLabel,
        );
        expect(fits.isOverBudget, isFalse);
        expect(fits.availableAfterMin, 120); // 2h left

        final over = computeFormBudgetImpact(
          state: TaskFormState(
            title: 'Marathon',
            date: anchorTue,
            startMinute: 60,
            durationMin: 300, // 5h -> total 25h -> over by 1h
          ),
          existingTasks: existing,
        );
        expect(over.isOverBudget, isTrue);
        expect(over.overByMin, 60);
      },
    );
  });

  group('PlanBAnalytics privacy & duration buckets', () {
    test('durationBucket maps all ranges cleanly', () {
      expect(durationBucket(10), '<=15m');
      expect(durationBucket(15), '<=15m');
      expect(durationBucket(30), '16-30m');
      expect(durationBucket(60), '31-60m');
      expect(durationBucket(90), '1-2h');
      expect(durationBucket(180), '2-4h');
      expect(durationBucket(480), '>4h');
    });

    test('task_created and task_edited never contain title property', () {
      final recorder = RecordingPlanBAnalytics()
        ..trackTaskCreated(
          kind: TaskKind.fixed,
          durationMin: 45,
          hasTime: true,
          repeatType: 'daily',
          hasLabel: true,
          fromDump: true,
        )
        ..trackTaskEdited(
          kind: TaskKind.flexible,
          durationMin: 90,
          hasTime: false,
          repeatType: 'none',
          hasLabel: false,
          fromDump: false,
          editScope: SeriesEditScope.thisAndFollowing,
        );

      expect(recorder.events, hasLength(2));
      expect(recorder.events[0].event, 'task_created');
      expect(recorder.events[0].properties, <String, Object?>{
        'kind': 'fixed',
        'duration_bucket': '31-60m',
        'has_time': true,
        'repeat_type': 'daily',
        'has_label': true,
        'from_dump': true,
      });
      expect(recorder.events[0].properties.containsKey('title'), isFalse);

      expect(recorder.events[1].event, 'task_edited');
      expect(recorder.events[1].properties, <String, Object?>{
        'kind': 'flexible',
        'duration_bucket': '1-2h',
        'has_time': false,
        'repeat_type': 'none',
        'has_label': false,
        'from_dump': false,
        'edit_scope': 'thisAndFollowing',
      });
      expect(recorder.events[1].properties.containsKey('title'), isFalse);
    });
  });
}
