import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

void main() {
  const engine = RruleRecurrenceEngine();

  group('OnboardingStep', () {
    test('has 9 steps with Skip on Steps 1-5 and Back on Steps 2-9', () {
      expect(OnboardingStep.totalSteps, 9);
      expect(OnboardingStep.values, const [
        OnboardingStep.name,
        OnboardingStep.planBackwards,
        OnboardingStep.fixedFlexible,
        OnboardingStep.todoDump,
        OnboardingStep.labels,
        OnboardingStep.sleep,
        OnboardingStep.routine,
        OnboardingStep.notifications,
        OnboardingStep.summary,
      ]);
      for (final step in OnboardingStep.values) {
        expect(step.stepNumber, step.index + 1);
        expect(step.showsSkip, step.index <= 4);
        expect(step.canGoBack, step.index > 0);
      }
      expect(OnboardingStep.name.previous, isNull);
      expect(OnboardingStep.summary.next, isNull);
      expect(OnboardingStep.fromIndex(-5), OnboardingStep.name);
      expect(OnboardingStep.fromIndex(99), OnboardingStep.summary);
    });
  });

  group('OnboardingSleepDraft', () {
    test('default 11:00 PM to 7:00 AM crosses midnight and counts 8h', () {
      const sleep = OnboardingSleepDraft();
      expect(sleep.isValid, isTrue);
      expect(sleep.crossesMidnight, isTrue);
      expect(sleep.durationMin, 480);
      expect(sleep.storageStartMinute, -60);
      expect(sleep.formattedBedtime, '11:00 PM');
      expect(sleep.formattedWakeTime, '7:00 AM');
    });

    test('same-day sleep (1:00 AM to 8:00 AM) uses positive startMinute', () {
      const sleep = OnboardingSleepDraft(bedtimeMinute: 60, wakeMinute: 8 * 60);
      expect(sleep.isValid, isTrue);
      expect(sleep.crossesMidnight, isFalse);
      expect(sleep.durationMin, 420);
      expect(sleep.storageStartMinute, 60);
      expect(sleep.formattedBedtime, '1:00 AM');
      expect(sleep.formattedWakeTime, '8:00 AM');
    });

    test('identical bedtime and wake time is invalid with 0 duration', () {
      const sleep = OnboardingSleepDraft(bedtimeMinute: 420);
      expect(sleep.isValid, isFalse);
      expect(sleep.durationMin, 0);
    });
  });

  group('OnboardingRoutineItemDraft & RRULEs', () {
    test('default routine items match Figma copy and RRULE specs', () {
      final items = OnboardingDraft.defaultRoutineItems();
      expect(items, hasLength(6));

      expect(items[0].title, 'Getting Ready');
      expect(items[0].subtitle, '7:30 AM \u00B7 1h \u00B7 Daily');
      expect(items[0].enabled, isTrue);
      expect(engine.buildRrule(items[0].toRecurrenceSpec()), 'FREQ=DAILY');

      expect(items[1].title, 'Commute');
      expect(items[1].subtitle, '8:30 AM \u00B7 30m \u00B7 Mon\u2013Fri');
      expect(items[1].enabled, isTrue);
      expect(
        engine.buildRrule(items[1].toRecurrenceSpec()),
        'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
      );

      expect(items[2].title, 'Work');
      expect(
        items[2].subtitle,
        '9 AM \u2013 6 PM \u00B7 9h \u00B7 Mon\u2013Fri',
      );
      expect(items[2].enabled, isTrue);
      expect(
        engine.buildRrule(items[2].toRecurrenceSpec()),
        'FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR',
      );

      expect(items[3].title, 'Lunch');
      expect(items[3].subtitle, '1 PM \u00B7 1h \u00B7 Daily');
      expect(items[3].enabled, isTrue);
      // Lunch is Flexible; every other starter item is Fixed (Q17).
      expect(items[3].kind, TaskKind.flexible);
      expect(
        items.where((i) => i.id != 'lunch').map((i) => i.kind),
        everyElement(TaskKind.fixed),
      );

      expect(items[4].title, 'Dinner');
      expect(items[4].subtitle, '8 PM \u00B7 1h \u00B7 Daily');
      expect(items[4].enabled, isTrue);

      expect(items[5].title, 'Workout');
      expect(items[5].subtitle, '6:30 AM \u00B7 1h \u00B7 Mon, Wed, Fri');
      expect(items[5].enabled, isFalse);
      expect(
        engine.buildRrule(items[5].toRecurrenceSpec()),
        'FREQ=WEEKLY;BYDAY=MO,WE,FR',
      );
    });

    test(
      'midnight-crossing custom routine normalizes startMinute negative',
      () {
        final item = OnboardingRoutineItemDraft(
          id: 'night_shift',
          title: 'Night shift',
          startMinute: 22 * 60,
          durationMin: 6 * 60,
          weekdays: OnboardingRoutineItemDraft.mondayToFriday,
          enabled: true,
          isCustom: true,
        );
        expect(item.crossesMidnight, isTrue);
        expect(item.storageStartMinute, -120);
      },
    );
  });

  group('OnboardingDraft JSON & computeOnboardingSummary', () {
    test('round-trips full draft cleanly through JSON', () {
      final draft = OnboardingDraft.initial(displayName: 'Saba').copyWith(
        step: OnboardingStep.routine,
        sleep: const OnboardingSleepDraft(
          bedtimeMinute: 22 * 60 + 30,
          wakeMinute: 6 * 60 + 30,
        ),
        skippedIntro: true,
        hasRequestedNotifications: true,
      );

      final encoded = draft.encodeJson();
      final decoded = OnboardingDraft.tryDecodeJson(encoded);
      expect(decoded, equals(draft));
      expect(OnboardingDraft.tryDecodeJson('not-json'), isNull);
      final lunch = decoded!.routineItems.firstWhere((i) => i.id == 'lunch');
      expect(lunch.kind, TaskKind.flexible);

      // A draft saved before `kind` existed keeps its items Fixed.
      final old = lunch.toJson()..remove('kind');
      expect(OnboardingRoutineItemDraft.fromJson(old).kind, TaskKind.fixed);
    });

    test('computes typical weekday and weekend budgets with DayBudget', () {
      final draft = OnboardingDraft.initial(displayName: 'Saba');
      final summary = computeOnboardingSummary(draft, engine);

      // Sleep 8h + Getting Ready 1h + Commute 30m + Work 9h + Lunch 1h +
      // Dinner 1h = 20h 30m (1230 min); Available = 3h 30m (210 min).
      expect(summary.weekdayBudget.fixedMin, 1170);
      expect(summary.weekdayBudget.flexibleMin, 60); // Lunch
      expect(summary.weekdayBudget.availableMin, 210);
      expect(summary.weekdayBudget.overByMin, 0);
      expect(summary.weekdaySegments, hasLength(6));
      expect(summary.weekdaySegments.first.title, 'Sleep');
      expect(summary.weekdaySegments.first.colourKey, 'green');

      // Weekend excludes Mon-Fri Commute (30m) and Work (9h):
      // Sleep 8h + Getting Ready 1h + Lunch 1h + Dinner 1h = 11h (660 min);
      // Available = 13h (780 min).
      expect(summary.weekendBudget.fixedMin, 600);
      expect(summary.weekendBudget.flexibleMin, 60);
      expect(summary.weekendBudget.availableMin, 780);
    });

    test('reports over-budget when routine exceeds 24h', () {
      final base = OnboardingDraft.initial();
      final heavy = base.copyWith(
        routineItems: [
          ...base.routineItems,
          OnboardingRoutineItemDraft(
            id: 'extra',
            title: 'Side project',
            startMinute: 18 * 60,
            durationMin: 6 * 60,
            weekdays: OnboardingRoutineItemDraft.allWeekdays,
            enabled: true,
            isCustom: true,
          ),
        ],
      );
      final summary = computeOnboardingSummary(heavy, engine);
      expect(summary.weekdayBudget.isOverBudget, isTrue);
      expect(summary.weekdayBudget.availableMin, 0);
      expect(summary.weekdayBudget.overByMin, 150);
    });
  });

  group('DayPolicy.normalizeTimeZone', () {
    test('validates known IANA identifiers and falls back to UTC', () {
      expect(DayPolicy.normalizeTimeZone('Asia/Kolkata'), 'Asia/Kolkata');
      expect(
        DayPolicy.normalizeTimeZone('America/New_York'),
        'America/New_York',
      );
      expect(DayPolicy.normalizeTimeZone(''), 'UTC');
      expect(DayPolicy.normalizeTimeZone(null), 'UTC');
      expect(DayPolicy.normalizeTimeZone('Not/A_Zone'), 'UTC');
    });
  });
}
