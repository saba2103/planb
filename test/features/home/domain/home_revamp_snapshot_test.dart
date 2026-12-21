import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/nudge_settings.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

LabelModel _label(String id, String name, String colourKey) {
  final ts = DateTime.utc(2026, 12);
  return LabelModel(
    id: id,
    userId: 'u1',
    name: name,
    colourKey: colourKey,
    createdAt: ts,
    updatedAt: ts,
  );
}

DumpFitResult _emptyFit() => DumpFitResult(
  freeBlocks: const <FreeSlot>[],
  fittingTasks: const <DumpFitMatch>[],
  untimedTasks: const <DumpTaskModel>[],
  tooLongTasks: const <DumpFitMatch>[],
);

void main() {
  final tuesday = DateTime.utc(2026, 12, 15);
  final wednesday = DateTime.utc(2026, 12, 16);
  final monday = DateTime.utc(2026, 12, 14);

  final lblSleep = _label('l-sleep', 'Sleep', 'green');
  final lblWork = _label('l-work', 'Work', 'blue');
  final lblRoutine = _label('l-routine', 'Routine', 'yellow');
  final lblChill = _label('l-chill', 'Chill', 'pink');

  group('formatHoursMinutesLeftToday', () {
    test('formats hours and minutes cleanly and clamps at midnight', () {
      const policy = DayPolicy();
      expect(
        formatHoursMinutesLeftToday(
          DateTime.utc(2026, 12, 15, 7, 13),
          policy: policy,
        ),
        '16h 47m',
      );
      expect(
        formatHoursMinutesLeftToday(
          DateTime.utc(2026, 12, 15, 23, 15),
          policy: policy,
        ),
        '45m',
      );
      expect(
        formatHoursMinutesLeftToday(
          DateTime.utc(2026, 12, 15, 23, 59, 30),
          policy: policy,
        ),
        '0m',
      );
    });
  });

  group('CountdownPayoff', () {
    test(
      'computes top remaining label and next Fixed task including in-progress',
      () {
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: -60,
            durationMin: 480, // ends 7:00 AM
          ),
          DayTask(
            id: 'ready',
            title: 'Getting Ready',
            label: lblRoutine,
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 480, // 8:00 AM - 10:30 AM (150m)
            durationMin: 150,
          ),
          DayTask(
            id: 'work',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 660, // 11:00 AM - 3:00 PM (240m)
            durationMin: 240,
          ),
        ];

        final daySnap = HomeDaySnapshot.build(date: tuesday, tasks: tasks);
        final revamp = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 8, 15), // 8:15 AM
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );

        expect(revamp.shouldShowPayoff, isTrue);
        expect(revamp.payoff.topLabel?.headline, '4h of it is for Work');
        expect(
          revamp.payoff.nextFixed?.subtitle,
          'Next Fixed task \u00B7 11 AM \u00B7 in 2h 45m',
        );
      },
    );

    test(
      'hides each line independently and hides whole payoff when off/wind-down',
      () {
        // Untimed labeled task only -> top label shown, next Fixed hidden.
        final untimedTasks = <DayTask>[
          DayTask(
            id: 'u1',
            title: 'Deep writing',
            label: lblWork,
            kind: TaskKind.flexible,
            date: tuesday,
            durationMin: 120,
          ),
        ];
        final untimedSnap = HomeDaySnapshot.build(
          date: tuesday,
          tasks: untimedTasks,
        );
        final untimedRevamp = HomeRevampSnapshot.build(
          daySnapshot: untimedSnap,
          zonedNow: DateTime(2026, 12, 15, 10),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(untimedRevamp.shouldShowPayoff, isTrue);
        expect(untimedRevamp.payoff.topLabel?.headline, '2h of it is for Work');
        expect(untimedRevamp.payoff.nextFixed, isNull);

        // Unlabeled Fixed task only -> top label hidden, next Fixed shown.
        final unlabeledFixed = <DayTask>[
          DayTask(
            id: 'f1',
            title: 'Dentist',
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 900, // 3 PM
            durationMin: 60,
          ),
        ];
        final fixedSnap = HomeDaySnapshot.build(
          date: tuesday,
          tasks: unlabeledFixed,
        );
        final fixedRevamp = HomeRevampSnapshot.build(
          daySnapshot: fixedSnap,
          zonedNow: DateTime(2026, 12, 15, 13, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(fixedRevamp.payoff.topLabel, isNull);
        expect(
          fixedRevamp.payoff.nextFixed?.subtitle,
          'Next Fixed task \u00B7 3 PM \u00B7 in 1h 30m',
        );

        // Countdown off -> payoff hidden.
        final offRevamp = HomeRevampSnapshot.build(
          daySnapshot: fixedSnap,
          zonedNow: DateTime(2026, 12, 15, 13, 30),
          settings: const NudgeSettings(countdownFormat: CountdownFormat.off),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(offRevamp.shouldShowPayoff, isFalse);

        // Empty day -> payoff has no content.
        final emptySnap = HomeDaySnapshot.build(
          date: tuesday,
          tasks: const <DayTask>[],
        );
        final emptyRevamp = HomeRevampSnapshot.build(
          daySnapshot: emptySnap,
          zonedNow: DateTime(2026, 12, 15, 9),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(emptyRevamp.payoff.hasContent, isFalse);
        expect(emptyRevamp.shouldShowPayoff, isFalse);
      },
    );
  });

  group('Slack note & suggestions', () {
    test(
      'picks longest upcoming Flexible to shorten and distinct task to move',
      () {
        // Total planned = 1400m -> 40m slack left (< 60m).
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 0,
            durationMin: 480,
          ),
          DayTask(
            id: 'work',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 540,
            durationMin: 740,
          ),
          DayTask(
            id: 'chill',
            title: 'Chill',
            label: lblChill,
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 1280, // 9:20 PM - 10:50 PM (90m)
            durationMin: 90,
          ),
          DayTask(
            id: 'gym',
            title: 'Gym',
            label: lblRoutine,
            kind: TaskKind.flexible,
            date: tuesday,
            durationMin: 90, // untimed (still ahead)
          ),
        ];

        final daySnap = HomeDaySnapshot.build(date: tuesday, tasks: tasks);
        final revamp = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 12),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );

        expect(revamp.slackStatus.availableMin, 40);
        expect(revamp.visibleCards, <HomePriorityCard>[HomePriorityCard.slack]);
        expect(revamp.slackSuggestions.length, 2);
        expect(revamp.slackSuggestions[0].kind, SlackSuggestionKind.shorten);
        expect(revamp.slackSuggestions[0].task.id, 'chill');
        expect(revamp.slackSuggestions[0].targetDurationMin, 60);
        expect(revamp.slackSuggestions[0].chipLabel, 'Shorten Chill · 1h');
        expect(
          revamp.slackSuggestions[1].kind,
          SlackSuggestionKind.moveToTomorrow,
        );
        expect(revamp.slackSuggestions[1].task.id, 'gym');
        expect(revamp.slackSuggestions[1].chipLabel, 'Move Gym to tomorrow');
      },
    );

    test('hides Slack note when day is over 24h or setting is disabled', () {
      final overTasks = <DayTask>[
        DayTask(
          id: 't1',
          title: 'Long Fixed',
          kind: TaskKind.fixed,
          date: tuesday,
          startMinute: 0,
          durationMin: 1200,
        ),
        DayTask(
          id: 't2',
          title: 'Extra Flex',
          kind: TaskKind.flexible,
          date: tuesday,
          durationMin: 300, // total 1500m -> over by 1h
        ),
      ];
      final overSnap = HomeDaySnapshot.build(date: tuesday, tasks: overTasks);
      final overRevamp = HomeRevampSnapshot.build(
        daySnapshot: overSnap,
        zonedNow: DateTime(2026, 12, 15, 10),
        settings: const NudgeSettings(),
        checkinIndex: CheckinIndex.empty,
        freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
        weeklyDumpFit: _emptyFit(),
      );
      expect(overRevamp.visibleCards, <HomePriorityCard>[
        HomePriorityCard.overBy,
      ]);

      final tightTasks = <DayTask>[
        DayTask(
          id: 't1',
          title: 'Full Day',
          kind: TaskKind.fixed,
          date: tuesday,
          startMinute: 0,
          durationMin: 1400,
        ),
      ];
      final tightSnap = HomeDaySnapshot.build(date: tuesday, tasks: tightTasks);
      final disabledRevamp = HomeRevampSnapshot.build(
        daySnapshot: tightSnap,
        zonedNow: DateTime(2026, 12, 15, 10),
        settings: const NudgeSettings(slackNoteEnabled: false),
        checkinIndex: CheckinIndex.empty,
        freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
        weeklyDumpFit: _emptyFit(),
      );
      expect(disabledRevamp.visibleCards, isEmpty);
    });
  });

  group('Past task check-in selection', () {
    test(
      'selects only the most recent past timed Flexible task without check-in',
      () {
        final tasks = <DayTask>[
          DayTask(
            id: 'fixed-ended',
            title: 'Standup',
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: 600, // 10:00 - 11:00 (ended)
            durationMin: 60,
          ),
          DayTask(
            id: 'flex-earlier',
            title: 'Morning Stretch',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 420, // 7:00 - 7:30 (ended)
            durationMin: 30,
          ),
          DayTask(
            id: 'flex-latest',
            title: 'Getting Ready',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 480, // 8:00 - 10:30 (ended, most recent Flexible)
            durationMin: 150,
          ),
          DayTask(
            id: 'flex-upcoming',
            title: 'Lunch',
            kind: TaskKind.flexible,
            date: tuesday,
            startMinute: 840, // 2:00 PM (upcoming)
            durationMin: 60,
          ),
          DayTask(
            id: 'flex-untimed',
            title: 'Read',
            kind: TaskKind.flexible,
            date: tuesday,
            durationMin: 45,
          ),
        ];

        final daySnap = HomeDaySnapshot.build(date: tuesday, tasks: tasks);
        final revamp = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 11, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(revamp.pendingCheckinTask?.id, 'flex-latest');

        // Once flex-latest has a check-in, falls back to flex-earlier.
        final ts = DateTime.utc(2026, 12, 15, 11);
        final checkedIn = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 11, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.fromCheckins(<TaskCheckinModel>[
            TaskCheckinModel(
              id: 'c1',
              userId: 'u1',
              taskId: 'flex-latest',
              occurrenceDate: tuesday,
              outcome: CheckinOutcome.asPlanned,
              createdAt: ts,
              updatedAt: ts,
            ),
          ]),
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(checkedIn.pendingCheckinTask?.id, 'flex-earlier');

        // Session dismissal skips flex-latest without DB check-in.
        final dismissed = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 11, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
          dismissedCheckinKeys: <String>{
            TaskCheckinModel.targetKeyForDayTask(tasks[2]),
          },
        );
        expect(dismissed.pendingCheckinTask?.id, 'flex-earlier');

        // Disabled setting hides check-in completely.
        final disabled = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 15, 11, 30),
          settings: const NudgeSettings(checkinEnabled: false),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(disabled.pendingCheckinTask, isNull);
      },
    );
  });

  group('Priority ordering, 2-card cap, midnight Sleep & untimed day', () {
    test(
      'enforces Over by > Slack > Check-in > Fresh start > Wind-down (max 2)',
      () {
        // Monday 9:30 PM: Slack + Check-in + Fresh start + Wind-down all apply.
        final tasks = <DayTask>[
          DayTask(
            id: 'sleep-today',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: monday,
            startMinute: -60,
            durationMin: 480, // ends 7 AM
          ),
          DayTask(
            id: 'work-today',
            title: 'Work',
            label: lblWork,
            kind: TaskKind.fixed,
            date: monday,
            startMinute: 540,
            durationMin: 720, // 9 AM - 9 PM (last Fixed ends 9 PM -> wind-down)
          ),
          DayTask(
            id: 'past-flex',
            title: 'Gym',
            kind: TaskKind.flexible,
            date: monday,
            startMinute: 1200, // 8 PM - 9 PM (ended -> check-in)
            durationMin: 60,
          ),
          DayTask(
            id: 'future-flex',
            title: 'Chill',
            kind: TaskKind.flexible,
            date: monday,
            startMinute: 1300, // 9:40 PM - 11:40 PM (120m -> total 1380 -> 60m?
            durationMin: 140, // total 1400m -> 40m slack!)
          ),
          // Tomorrow's midnight-crossing Sleep must NOT block wind-down.
          DayTask(
            id: 'sleep-tomorrow',
            title: 'Sleep',
            label: lblSleep,
            kind: TaskKind.fixed,
            date: tuesday,
            startMinute: -60,
            durationMin: 480,
          ),
        ];

        final daySnap = HomeDaySnapshot.build(date: monday, tasks: tasks);
        final freshMonday = FreshStartCalculator.evaluateForDate(date: monday);

        final allFour = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 14, 21, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: freshMonday,
          weeklyDumpFit: _emptyFit(),
        );
        expect(allFour.applicableCards, <HomePriorityCard>[
          HomePriorityCard.slack,
          HomePriorityCard.checkin,
          HomePriorityCard.freshStart,
          HomePriorityCard.windDown,
        ]);
        expect(allFour.visibleCards, <HomePriorityCard>[
          HomePriorityCard.slack,
          HomePriorityCard.checkin,
        ]);

        // Disable Slack -> Check-in + Fresh start become top 2.
        final noSlack = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 14, 21, 30),
          settings: const NudgeSettings(slackNoteEnabled: false),
          checkinIndex: CheckinIndex.empty,
          freshStart: freshMonday,
          weeklyDumpFit: _emptyFit(),
        );
        expect(noSlack.visibleCards, <HomePriorityCard>[
          HomePriorityCard.checkin,
          HomePriorityCard.freshStart,
        ]);

        // Disable Slack + Check-in -> Fresh start + Wind-down become top 2.
        final freshAndWindDown = HomeRevampSnapshot.build(
          daySnapshot: daySnap,
          zonedNow: DateTime(2026, 12, 14, 21, 30),
          settings: const NudgeSettings(
            slackNoteEnabled: false,
            checkinEnabled: false,
          ),
          checkinIndex: CheckinIndex.empty,
          freshStart: freshMonday,
          weeklyDumpFit: _emptyFit(),
        );
        expect(freshAndWindDown.visibleCards, <HomePriorityCard>[
          HomePriorityCard.freshStart,
          HomePriorityCard.windDown,
        ]);

        // Over 24h -> Over by wins over Slack and pairs with Check-in (max 2).
        final overTasks = <DayTask>[
          ...tasks,
          DayTask(
            id: 'extra-untimed',
            title: 'Extra',
            kind: TaskKind.flexible,
            date: monday,
            durationMin: 120,
          ),
        ];
        final overSnap = HomeDaySnapshot.build(date: monday, tasks: overTasks);
        final overRevamp = HomeRevampSnapshot.build(
          daySnapshot: overSnap,
          zonedNow: DateTime(2026, 12, 14, 21, 30),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: freshMonday,
          weeklyDumpFit: _emptyFit(),
        );
        expect(overRevamp.visibleCards, <HomePriorityCard>[
          HomePriorityCard.overBy,
          HomePriorityCard.checkin,
        ]);
      },
    );

    test(
      'untimed day never triggers wind-down or past check-in; midnight Sleep '
      'on tomorrow does not block tonight wind-down',
      () {
        final untimedDay = HomeDaySnapshot.build(
          date: tuesday,
          tasks: <DayTask>[
            DayTask(
              id: 'u-fixed',
              title: 'Tax filing',
              kind: TaskKind.fixed,
              date: tuesday,
              durationMin: 120,
            ),
            DayTask(
              id: 'u-flex',
              title: 'Reading',
              kind: TaskKind.flexible,
              date: tuesday,
              durationMin: 60,
            ),
          ],
        );
        final untimedRevamp = HomeRevampSnapshot.build(
          daySnapshot: untimedDay,
          zonedNow: DateTime(2026, 12, 15, 22),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(untimedRevamp.isWindDown, isFalse);
        expect(untimedRevamp.pendingCheckinTask, isNull);
        expect(untimedRevamp.visibleCards, isEmpty);

        // Midnight-crossing Sleep on wednesday with last Fixed on tuesday at
        // 8 PM.
        final sleepCrossing = HomeDaySnapshot.build(
          date: tuesday,
          tasks: <DayTask>[
            DayTask(
              id: 'fixed-work',
              title: 'Work',
              kind: TaskKind.fixed,
              date: tuesday,
              startMinute: 600,
              durationMin: 600, // ends 8 PM
            ),
            DayTask(
              id: 'sleep-wed',
              title: 'Sleep',
              kind: TaskKind.fixed,
              date: wednesday,
              startMinute: -60,
              durationMin: 480,
            ),
          ],
        );
        final eveningRevamp = HomeRevampSnapshot.build(
          daySnapshot: sleepCrossing,
          zonedNow: DateTime(2026, 12, 15, 21),
          settings: const NudgeSettings(),
          checkinIndex: CheckinIndex.empty,
          freshStart: FreshStartCalculator.evaluateForDate(date: tuesday),
          weeklyDumpFit: _emptyFit(),
        );
        expect(eveningRevamp.isWindDown, isTrue);
        expect(eveningRevamp.dayPhase.lastFixedEndMinute, 1200);
        expect(eveningRevamp.visibleCards, <HomePriorityCard>[
          HomePriorityCard.windDown,
        ]);
      },
    );
  });
}
