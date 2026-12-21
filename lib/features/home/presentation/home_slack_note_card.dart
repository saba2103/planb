import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';

/// Soft Slack warning card (R1 Home revamp, Figma `2196:78725`) shown when
/// `slack_note_enabled` and `SlackCalculator` reports under 1 hour of
/// unplanned time today (and the day is not over 24h).
class HomeSlackNoteCard extends StatelessWidget {
  const HomeSlackNoteCard({
    required this.availableMin,
    required this.suggestions,
    required this.onSuggestionTap,
    super.key,
  });

  final int availableMin;
  final List<SlackSuggestion> suggestions;
  final ValueChanged<SlackSuggestion> onSuggestionTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final headline = availableMin > 0
        ? 'Only ${formatDurationLower(availableMin)} of slack left today'
        : 'No slack left today';
    final bodyColor = theme.isDark
        ? colors.textDefault.withValues(alpha: 0.85)
        : colors.textSecondary;

    return Container(
      key: const Key('home_slack_note_card'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing4,
        vertical: PlanBPrimitives.spacing4,
      ),
      decoration: BoxDecoration(
        color: colors.colorsWarningLight,
        border: Border.all(color: colors.semanticFlexible),
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: PlanBPrimitives.size2,
                height: PlanBPrimitives.size2,
                decoration: BoxDecoration(
                  color: colors.semanticFlexible,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  headline,
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            'Plans with no breathing room break on the first surprise. '
            'Keep about an hour free.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: bodyColor,
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            Wrap(
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                for (final suggestion in suggestions)
                  _SlackSuggestionChip(
                    key: ValueKey<String>(
                      'home_slack_${suggestion.kind.name}_'
                      '${suggestion.task.id}',
                    ),
                    label: suggestion.chipLabel,
                    onTap: () => onSuggestionTap(suggestion),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SlackSuggestionChip extends StatelessWidget {
  const _SlackSuggestionChip({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: colors.surfaceDefault,
        shape: StadiumBorder(
          side: BorderSide(color: colors.borderTertiaryLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing2,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: PlanBTypography.captionsMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.textDefault,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
