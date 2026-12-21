import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';
import 'package:planb/features/home/presentation/home_fresh_start_card.dart';
import 'package:planb/features/home/presentation/home_over_budget_banner.dart';
import 'package:planb/features/home/presentation/home_past_task_checkin_card.dart';
import 'package:planb/features/home/presentation/home_slack_note_card.dart';
import 'package:planb/features/home/presentation/home_wind_down_card.dart';

/// Renders up to two priority Home cards in strict order:
/// `Over by > Slack > Check-in > Fresh start > Wind-down`.
class HomePriorityCardStack extends StatelessWidget {
  const HomePriorityCardStack({
    required this.revampSnapshot,
    required this.onOverByTaskTap,
    required this.onSlackSuggestionTap,
    required this.onCheckinAsPlanned,
    required this.onCheckinSkipped,
    required this.onCheckinRanOver,
    required this.onCheckinDismiss,
    required this.onFreshStartPlanWeek,
    required this.onFreshStartNotNow,
    required this.onWindDownPlanTomorrow,
    required this.onWindDownDumpOnMind,
    super.key,
  });

  final HomeRevampSnapshot revampSnapshot;
  final ValueChanged<DayTask> onOverByTaskTap;
  final ValueChanged<SlackSuggestion> onSlackSuggestionTap;
  final ValueChanged<DayTask> onCheckinAsPlanned;
  final ValueChanged<DayTask> onCheckinSkipped;
  final void Function(DayTask task, int actualDurationMin) onCheckinRanOver;
  final ValueChanged<DayTask> onCheckinDismiss;
  final VoidCallback onFreshStartPlanWeek;
  final VoidCallback onFreshStartNotNow;
  final VoidCallback onWindDownPlanTomorrow;
  final VoidCallback onWindDownDumpOnMind;

  @override
  Widget build(BuildContext context) {
    final visible = revampSnapshot.visibleCards;
    if (visible.isEmpty) return const SizedBox.shrink();

    final children = <Widget>[];
    for (final card in visible) {
      final widget = _buildCard(card);
      if (widget == null) continue;
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: PlanBPrimitives.spacing3));
      }
      children.add(widget);
    }

    if (children.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const Key('home_priority_card_stack'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget? _buildCard(HomePriorityCard card) {
    return switch (card) {
      HomePriorityCard.overBy => HomeOverBudgetBanner(
        snapshot: revampSnapshot.daySnapshot,
        onTaskTap: onOverByTaskTap,
      ),
      HomePriorityCard.slack => HomeSlackNoteCard(
        availableMin: revampSnapshot.slackStatus.availableMin,
        suggestions: revampSnapshot.slackSuggestions,
        onSuggestionTap: onSlackSuggestionTap,
      ),
      HomePriorityCard.checkin => () {
        final task = revampSnapshot.pendingCheckinTask;
        if (task == null) return null;
        return HomePastTaskCheckinCard(
          task: task,
          onAsPlanned: () => onCheckinAsPlanned(task),
          onSkipped: () => onCheckinSkipped(task),
          onRanOver: (actualMin) => onCheckinRanOver(task, actualMin),
          onDismiss: () => onCheckinDismiss(task),
        );
      }(),
      HomePriorityCard.freshStart => HomeFreshStartCard(
        evaluation: revampSnapshot.freshStart,
        weeklyDumpFit: revampSnapshot.weeklyDumpFit,
        onPlanMyWeek: onFreshStartPlanWeek,
        onNotNow: onFreshStartNotNow,
      ),
      HomePriorityCard.windDown => HomeWindDownCard(
        lastFixedEndMinute: revampSnapshot.dayPhase.lastFixedEndMinute,
        countdownFormat: revampSnapshot.countdownFormat,
        onPlanTomorrow: onWindDownPlanTomorrow,
        onDumpOnMind: onWindDownDumpOnMind,
      ),
    };
  }
}
