import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_phase.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/fresh_start.dart';
import 'package:planb/core/time/slack_calculator.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/nudge_settings.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Priority-ordered Home cards (R1 Home revamp, D03).
///
/// Strict display priority when several apply:
/// `Over by > Slack > Check-in > Fresh start > Wind-down`.
/// At most two are displayed at once.
enum HomePriorityCard {
  overBy('over_by'),
  slack('slack_note'),
  checkin('past_task_checkin'),
  freshStart('fresh_start'),
  windDown('wind_down');

  HomePriorityCard(this.analyticsKey);

  final String analyticsKey;
}

/// Top labeled category still ahead today for the Countdown payoff line 1
/// (`"4h of it is for Work"`).
@immutable
class CountdownPayoffLabel {
  const CountdownPayoffLabel({
    required this.labelId,
    required this.labelName,
    required this.colourKey,
    required this.remainingMin,
  });

  final String labelId;
  final String labelName;
  final String colourKey;
  final int remainingMin;

  /// Copy matching Figma `2196:78721` (e.g. `"4h of it is for Work"`).
  String get headline =>
      '${formatDurationLower(remainingMin)} of it is for $labelName';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountdownPayoffLabel &&
          labelId == other.labelId &&
          labelName == other.labelName &&
          colourKey == other.colourKey &&
          remainingMin == other.remainingMin;

  @override
  int get hashCode => Object.hash(labelId, labelName, colourKey, remainingMin);
}

/// Next upcoming Fixed task today for the Countdown payoff line 2
/// (`"Next Fixed task · 11 AM · in 2h 45m"`).
@immutable
class CountdownPayoffNextFixed {
  const CountdownPayoffNextFixed({
    required this.task,
    required this.startMinute,
    required this.minutesUntilStart,
  });

  final DayTask task;
  final int startMinute;
  final int minutesUntilStart;

  /// Copy matching Figma `2196:78722`
  /// (e.g. `"Next Fixed task · 11 AM · in 2h 45m"`).
  String get subtitle =>
      'Next Fixed task \u00B7 ${formatMinuteOfDay(startMinute)} '
      '\u00B7 in ${formatDurationLower(minutesUntilStart)}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountdownPayoffNextFixed &&
          task == other.task &&
          startMinute == other.startMinute &&
          minutesUntilStart == other.minutesUntilStart;

  @override
  int get hashCode => Object.hash(task, startMinute, minutesUntilStart);
}

/// Calculated payoff context displayed directly under the Home countdown.
@immutable
class CountdownPayoff {
  const CountdownPayoff({this.topLabel, this.nextFixed});

  static const CountdownPayoff empty = CountdownPayoff();

  final CountdownPayoffLabel? topLabel;
  final CountdownPayoffNextFixed? nextFixed;

  bool get hasContent => topLabel != null || nextFixed != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CountdownPayoff &&
          topLabel == other.topLabel &&
          nextFixed == other.nextFixed;

  @override
  int get hashCode => Object.hash(topLabel, nextFixed);
}

/// One-tap suggestion kinds offered in the R1 Slack note card.
enum SlackSuggestionKind { shorten, moveToTomorrow }

/// A one-tap Flexible-task suggestion inside the Slack note card.
@immutable
class SlackSuggestion {
  const SlackSuggestion.shorten({
    required this.task,
    required int this.targetDurationMin,
  }) : kind = SlackSuggestionKind.shorten;

  const SlackSuggestion.moveToTomorrow({required this.task})
    : kind = SlackSuggestionKind.moveToTomorrow,
      targetDurationMin = null;

  final SlackSuggestionKind kind;
  final DayTask task;
  final int? targetDurationMin;

  /// Chip label matching Figma `2196:78732` / `2196:78734`.
  String get chipLabel => switch (kind) {
    SlackSuggestionKind.shorten =>
      'Shorten ${task.title} \u00B7 '
          '${formatDurationLower(targetDurationMin!)}',
    SlackSuggestionKind.moveToTomorrow => 'Move ${task.title} to tomorrow',
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlackSuggestion &&
          kind == other.kind &&
          task == other.task &&
          targetDurationMin == other.targetDurationMin;

  @override
  int get hashCode => Object.hash(kind, task, targetDurationMin);
}

/// Complete, pure-Dart R1 Home revamp state derived from P04/P11 domain rules.
@immutable
class HomeRevampSnapshot {
  const HomeRevampSnapshot._({
    required this.daySnapshot,
    required this.settings,
    required this.payoff,
    required this.slackStatus,
    required this.slackSuggestions,
    required this.dayPhase,
    required this.pendingCheckinTask,
    required this.freshStart,
    required this.weeklyDumpFit,
    required this.applicableCards,
    required this.visibleCards,
  });

  /// Builds a deterministic [HomeRevampSnapshot] from pure inputs.
  factory HomeRevampSnapshot.build({
    required HomeDaySnapshot daySnapshot,
    required DateTime zonedNow,
    required NudgeSettings settings,
    required CheckinIndex checkinIndex,
    required FreshStartEvaluation freshStart,
    required DumpFitResult weeklyDumpFit,
    Set<String> dismissedCheckinKeys = const <String>{},
  }) {
    final nowMinute = zonedNow.hour * minutesPerHour + zonedNow.minute;
    final todayTasks = <DayTask>[
      ...daySnapshot.timedTasks,
      ...daySnapshot.untimedTasks,
    ];

    final payoff = computeCountdownPayoff(
      daySnapshot: daySnapshot,
      nowMinuteOfDay: nowMinute,
    );

    final slackStatus = SlackStatus(
      date: daySnapshot.date,
      budget: daySnapshot.budget,
      thresholdMin: SlackCalculator.defaultLowSlackThresholdMin,
    );

    final slackSuggestions = slackStatus.shouldShowSlackNote
        ? computeSlackSuggestions(
            daySnapshot: daySnapshot,
            zonedNow: zonedNow,
            availableMin: slackStatus.availableMin,
          )
        : const <SlackSuggestion>[];

    final dayPhase = DayPhaseCalculator.evaluateAt(
      date: daySnapshot.date,
      tasks: todayTasks,
      now: zonedNow,
    );

    final pendingCheckinTask = settings.checkinEnabled
        ? selectPendingCheckinTask(
            timedTasks: daySnapshot.timedTasks,
            zonedNow: zonedNow,
            checkinIndex: checkinIndex,
            dismissedCheckinKeys: dismissedCheckinKeys,
          )
        : null;

    final applicable = <HomePriorityCard>[
      if (daySnapshot.isOverBudget) HomePriorityCard.overBy,
      if (settings.slackNoteEnabled && slackStatus.shouldShowSlackNote)
        HomePriorityCard.slack,
      if (settings.checkinEnabled && pendingCheckinTask != null)
        HomePriorityCard.checkin,
      if (settings.newWeekPromptEnabled && freshStart.shouldShow)
        HomePriorityCard.freshStart,
      if (dayPhase.isWindDown) HomePriorityCard.windDown,
    ];

    final visible = applicable.take(maxVisibleCards).toList(growable: false);

    return HomeRevampSnapshot._(
      daySnapshot: daySnapshot,
      settings: settings,
      payoff: payoff,
      slackStatus: slackStatus,
      slackSuggestions: List<SlackSuggestion>.unmodifiable(slackSuggestions),
      dayPhase: dayPhase,
      pendingCheckinTask: pendingCheckinTask,
      freshStart: freshStart,
      weeklyDumpFit: weeklyDumpFit,
      applicableCards: List<HomePriorityCard>.unmodifiable(applicable),
      visibleCards: List<HomePriorityCard>.unmodifiable(visible),
    );
  }

  /// Maximum number of priority cards displayed simultaneously on Home.
  static const int maxVisibleCards = 2;

  final HomeDaySnapshot daySnapshot;
  final NudgeSettings settings;
  final CountdownPayoff payoff;
  final SlackStatus slackStatus;
  final List<SlackSuggestion> slackSuggestions;
  final DayPhaseSnapshot dayPhase;
  final DayTask? pendingCheckinTask;
  final FreshStartEvaluation freshStart;
  final DumpFitResult weeklyDumpFit;

  /// All priority cards whose show rules currently hold, in priority order.
  final List<HomePriorityCard> applicableCards;

  /// At most [maxVisibleCards] (`2`) priority cards actually rendered on Home.
  final List<HomePriorityCard> visibleCards;

  CountdownFormat get countdownFormat => settings.countdownFormat;

  bool get isWindDown => dayPhase.isWindDown;

  /// Whether the Countdown payoff strip under the countdown should be shown.
  ///
  /// PRODUCT-QUESTION: Countdown payoff is hidden when `countdown_format` is
  /// `off` (no countdown for "it" to refer to) and during Wind-down (matching
  /// Figma `2195:76044`, where the evening wind-down replaces urgency framing).
  /// Confirm if payoff should ever appear while in wind-down or with countdown
  /// off.
  bool get shouldShowPayoff =>
      countdownFormat != CountdownFormat.off &&
      !isWindDown &&
      payoff.hasContent;

  /// Computes the Countdown payoff (top remaining label + next Fixed task).
  static CountdownPayoff computeCountdownPayoff({
    required HomeDaySnapshot daySnapshot,
    required int nowMinuteOfDay,
  }) {
    final labelTotals = <String, _LabelAheadAccumulator>{};
    DayTask? nextFixed;

    for (final task in daySnapshot.timedTasks) {
      final start = task.startMinute!;
      final end = task.endMinute!;

      if (end > nowMinuteOfDay && task.label != null) {
        final effectiveStart = math.max(start, nowMinuteOfDay);
        final remaining = end - effectiveStart;
        if (remaining > 0) {
          final lbl = task.label!;
          final existing = labelTotals[lbl.id];
          labelTotals[lbl.id] = _LabelAheadAccumulator(
            labelId: lbl.id,
            labelName: lbl.name,
            colourKey: lbl.colourKey,
            remainingMin: (existing?.remainingMin ?? 0) + remaining,
            earliestStartMin: existing == null
                ? effectiveStart
                : math.min(existing.earliestStartMin, effectiveStart),
          );
        }
      }

      if (task.kind == TaskKind.fixed && start > nowMinuteOfDay) {
        if (nextFixed == null ||
            start < nextFixed.startMinute! ||
            (start == nextFixed.startMinute! &&
                DayTask.compare(task, nextFixed) < 0)) {
          nextFixed = task;
        }
      }
    }

    // Untimed tasks today have not ended yet; include their full planned
    // duration in remaining labeled time ahead today.
    for (final task in daySnapshot.untimedTasks) {
      final lbl = task.label;
      if (lbl == null || task.durationMin <= 0) continue;
      final existing = labelTotals[lbl.id];
      labelTotals[lbl.id] = _LabelAheadAccumulator(
        labelId: lbl.id,
        labelName: lbl.name,
        colourKey: lbl.colourKey,
        remainingMin: (existing?.remainingMin ?? 0) + task.durationMin,
        earliestStartMin: existing?.earliestStartMin ?? minutesPerDay,
      );
    }

    CountdownPayoffLabel? topLabel;
    if (labelTotals.isNotEmpty) {
      final sorted = labelTotals.values.toList(growable: false)
        ..sort((a, b) {
          final durCmp = b.remainingMin.compareTo(a.remainingMin);
          if (durCmp != 0) return durCmp;
          final startCmp = a.earliestStartMin.compareTo(b.earliestStartMin);
          if (startCmp != 0) return startCmp;
          return a.labelName.toLowerCase().compareTo(b.labelName.toLowerCase());
        });
      final best = sorted.first;
      topLabel = CountdownPayoffLabel(
        labelId: best.labelId,
        labelName: best.labelName,
        colourKey: best.colourKey,
        remainingMin: best.remainingMin,
      );
    }

    final nextFixedInfo = nextFixed == null
        ? null
        : CountdownPayoffNextFixed(
            task: nextFixed,
            startMinute: nextFixed.startMinute!,
            minutesUntilStart: nextFixed.startMinute! - nowMinuteOfDay,
          );

    return CountdownPayoff(topLabel: topLabel, nextFixed: nextFixedInfo);
  }

  /// Builds up to two one-tap Slack suggestions from today's Flexible tasks
  /// still ahead (`!hasTaskEnded`):
  /// 1. Shorten the longest upcoming Flexible task (when duration >= 30m).
  /// 2. Move a Flexible task to tomorrow (preferring a different task).
  static List<SlackSuggestion> computeSlackSuggestions({
    required HomeDaySnapshot daySnapshot,
    required DateTime zonedNow,
    required int availableMin,
  }) {
    final upcomingFlexible = daySnapshot.flexibleTasks
        .where((task) => !hasTaskEnded(task, zonedNow))
        .toList(growable: false);
    if (upcomingFlexible.isEmpty) {
      return const <SlackSuggestion>[];
    }

    final byLongest = List<DayTask>.from(upcomingFlexible)
      ..sort((a, b) {
        final durCmp = b.durationMin.compareTo(a.durationMin);
        if (durCmp != 0) return durCmp;
        return DayTask.compare(a, b);
      });

    final suggestions = <SlackSuggestion>[];

    // 1. Shorten longest upcoming Flexible task (leaving at least 15m).
    DayTask? shortenedTask;
    for (final candidate in byLongest) {
      if (candidate.durationMin >= 30) {
        shortenedTask = candidate;
        break;
      }
    }
    if (shortenedTask != null) {
      final deficit =
          (SlackCalculator.defaultLowSlackThresholdMin - availableMin).clamp(
            15,
            SlackCalculator.defaultLowSlackThresholdMin,
          );
      final roundedCut = ((deficit + 14) ~/ 15) * 15;
      final maxCut = shortenedTask.durationMin - 15;
      final cut = roundedCut.clamp(15, maxCut);
      final targetDuration = shortenedTask.durationMin - cut;
      suggestions.add(
        SlackSuggestion.shorten(
          task: shortenedTask,
          targetDurationMin: targetDuration,
        ),
      );
    }

    // 2. Move a Flexible task to tomorrow (prefer a distinct task).
    DayTask? moveTask;
    for (final candidate in byLongest) {
      if (shortenedTask == null || candidate.id != shortenedTask.id) {
        moveTask = candidate;
        break;
      }
    }
    moveTask ??= shortenedTask;
    if (moveTask != null) {
      suggestions.add(SlackSuggestion.moveToTomorrow(task: moveTask));
    }

    return suggestions;
  }

  /// Selects the single most recent past timed Flexible task today without an
  /// active check-in or session dismissal. Never selects Fixed or untimed
  /// tasks.
  static DayTask? selectPendingCheckinTask({
    required List<DayTask> timedTasks,
    required DateTime zonedNow,
    required CheckinIndex checkinIndex,
    Set<String> dismissedCheckinKeys = const <String>{},
  }) {
    DayTask? mostRecent;
    for (final task in timedTasks) {
      if (task.kind != TaskKind.flexible) continue;
      if (!task.isTimed) continue;
      if (!hasTaskEnded(task, zonedNow)) continue;
      if (checkinIndex.forTask(task) != null) continue;
      final key = TaskCheckinModel.targetKeyForDayTask(task);
      if (dismissedCheckinKeys.contains(key)) continue;

      if (mostRecent == null) {
        mostRecent = task;
        continue;
      }
      final endCmp = task.endMinute!.compareTo(mostRecent.endMinute!);
      if (endCmp > 0) {
        mostRecent = task;
      } else if (endCmp == 0) {
        final startCmp = task.startMinute!.compareTo(mostRecent.startMinute!);
        if (startCmp > 0 ||
            (startCmp == 0 && DayTask.compare(task, mostRecent) > 0)) {
          mostRecent = task;
        }
      }
    }
    return mostRecent;
  }
}

class _LabelAheadAccumulator {
  const _LabelAheadAccumulator({
    required this.labelId,
    required this.labelName,
    required this.colourKey,
    required this.remainingMin,
    required this.earliestStartMin,
  });

  final String labelId;
  final String labelName;
  final String colourKey;
  final int remainingMin;
  final int earliestStartMin;
}
