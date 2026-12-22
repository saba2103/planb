import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/domain/research_note.dart';

void main() {
  const engine = RruleRecurrenceEngine();

  OnboardingHeadStartCopy copyFor(OnboardingDraft draft) =>
      headStartCopy(computeOnboardingSummary(draft, engine));

  group('headStartCopy', () {
    test('default routine: 20h 30m planned on weekdays, 13h on weekends', () {
      final copy = copyFor(OnboardingDraft.initial());
      expect(copy.title, 'Your weekday is already 20h 30m planned');
      expect(
        copy.subtitle,
        'That’s your head start. Let’s place the 3h 30m '
        'that’s left.',
      );
      expect(
        copy.weekendLine,
        'Weekends have more free time: about 13h available.',
      );
    });

    test('weekday-only items do not count on the weekend', () {
      final base = OnboardingDraft.initial();
      final summary = computeOnboardingSummary(base, engine);
      // Weekend drops Commute (30m) and Work (9h).
      expect(
        summary.weekdayBudget.plannedMin - summary.weekendBudget.plannedMin,
        570,
      );
    });

    test('midnight-crossing sleep counts in full on each day', () {
      final base = OnboardingDraft.initial();
      for (final sleep in const [
        OnboardingSleepDraft(),
        OnboardingSleepDraft(
          bedtimeMinute: 22 * 60 + 30,
          wakeMinute: 6 * 60 + 30,
        ),
        OnboardingSleepDraft(bedtimeMinute: 60, wakeMinute: 9 * 60),
      ]) {
        final summary = computeOnboardingSummary(
          base.copyWith(sleep: sleep),
          engine,
        );
        expect(summary.weekdayBudget.fixedMin, 1170, reason: '$sleep');
        expect(summary.weekendBudget.fixedMin, 600, reason: '$sleep');
      }

      final longSleep = computeOnboardingSummary(
        base.copyWith(
          sleep: const OnboardingSleepDraft(bedtimeMinute: 22 * 60),
        ),
        engine,
      );
      expect(
        headStartCopy(longSleep).title,
        'Your weekday is already 21h 30m planned',
      );
    });

    test('a Mon–Fri routine crossing midnight counts on Tue–Sat', () {
      final shift = OnboardingRoutineItemDraft(
        id: 'night_shift',
        title: 'Night shift',
        startMinute: 22 * 60,
        durationMin: 6 * 60,
        weekdays: OnboardingRoutineItemDraft.mondayToFriday,
        enabled: true,
        isCustom: true,
      );
      expect(
        engine.buildRrule(shift.toRecurrenceSpec()),
        'FREQ=WEEKLY;BYDAY=TU,WE,TH,FR,SA',
      );

      final draft = OnboardingDraft(
        step: OnboardingStep.summary,
        displayName: '',
        labels: OnboardingDraft.defaultStarterLabels,
        sleep: const OnboardingSleepDraft(
          bedtimeMinute: 6 * 60 + 30,
          wakeMinute: 14 * 60,
        ),
        routineItems: [shift],
      );
      final summary = computeOnboardingSummary(draft, engine);
      // Weekday: sleep 7h 30m + shift 6h. Saturday still has Friday's shift.
      expect(summary.weekdayBudget.fixedMin, 810);
      expect(summary.weekendBudget.fixedMin, 810);
      expect(
        headStartCopy(summary).title,
        'Your weekday is already 13h 30m planned',
      );
    });

    test('daily routine crossing midnight keeps FREQ=DAILY', () {
      final item = OnboardingRoutineItemDraft(
        id: 'late',
        title: 'Late reading',
        startMinute: 23 * 60 + 30,
        durationMin: 60,
        weekdays: OnboardingRoutineItemDraft.allWeekdays,
        enabled: true,
      );
      expect(engine.buildRrule(item.toRecurrenceSpec()), 'FREQ=DAILY');
    });

    test('over-budget and full-day routines get calm copy', () {
      final base = OnboardingDraft.initial();
      OnboardingRoutineItemDraft extra(int minutes) =>
          OnboardingRoutineItemDraft(
            id: 'extra',
            title: 'Side project',
            startMinute: 18 * 60,
            durationMin: minutes,
            weekdays: OnboardingRoutineItemDraft.allWeekdays,
            enabled: true,
            isCustom: true,
          );

      final over = copyFor(
        base.copyWith(routineItems: [...base.routineItems, extra(6 * 60)]),
      );
      expect(over.title, 'Your weekday is already 26h 30m planned');
      expect(
        over.subtitle,
        'That’s more than 24 hours. Go back to trim your routine.',
      );

      final full = copyFor(
        base.copyWith(routineItems: [...base.routineItems, extra(210)]),
      );
      expect(full.title, 'Your weekday is already 24h planned');
      expect(full.subtitle, startsWith('That’s your whole day.'));
    });
  });

  group('ResearchNote', () {
    test('offloading cites Risko & Gilbert 2016', () {
      expect(ResearchNote.offloading.source, contains('Risko & Gilbert, 2016'));
    });

    test('24h step cites planning fallacy research', () {
      expect(ResearchNote.planningFallacy.source, contains('Buehler'));
      expect(ResearchNote.planningFallacy.body, contains('underestimate'));
    });
  });
}
