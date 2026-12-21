import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';

/// Countdown payoff card (R1 Home revamp, Figma `2196:78718`) naming what the
/// remaining hours today are for:
/// - Line 1: top label with planned time still ahead today
///   (`"4h of it is for Work"`)
/// - Line 2: next upcoming Fixed task (`"Next Fixed task · 11 AM · in 2h 45m"`)
///
/// Each line hides automatically when there is nothing to say.
class HomeCountdownPayoffCard extends StatelessWidget {
  const HomeCountdownPayoffCard({
    required this.payoff,
    super.key,
    this.onNextFixedTap,
  });

  final CountdownPayoff payoff;
  final ValueChanged<DayTask>? onNextFixedTap;

  @override
  Widget build(BuildContext context) {
    if (!payoff.hasContent) return const SizedBox.shrink();

    final theme = context.planB;
    final colors = theme.colors;
    final topLabel = payoff.topLabel;
    final nextFixed = payoff.nextFixed;
    final barColor = topLabel != null
        ? LabelColour.resolveOrNoLabel(topLabel.colourKey, theme.brightness)
        : colors.semanticFixed;
    final canTap = nextFixed != null && onNextFixedTap != null;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: PlanBMetrics.layoutMinTapTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing4,
          vertical: PlanBPrimitives.spacing3,
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: PlanBPrimitives.spacing1,
                constraints: const BoxConstraints(
                  minHeight: PlanBPrimitives.size12,
                ),
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (topLabel != null)
                      Text(
                        topLabel.headline,
                        key: const Key('home_payoff_top_label'),
                        style: PlanBTypography.bodyBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    if (topLabel != null && nextFixed != null)
                      const SizedBox(height: PlanBPrimitives.border4),
                    if (nextFixed != null)
                      Text(
                        nextFixed.subtitle,
                        key: const Key('home_payoff_next_fixed'),
                        style: PlanBTypography.captionsRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (nextFixed != null) ...[
                const SizedBox(width: PlanBPrimitives.spacing2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing3,
                    vertical: PlanBPrimitives.spacing1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.colorsErrorLight,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border100,
                    ),
                  ),
                  child: Text(
                    'Fixed',
                    style: PlanBTypography.captionsSmBold.copyWith(
                      color: colors.semanticFixed,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Material(
      key: const Key('home_countdown_payoff_card'),
      color: colors.surfaceSecondary,
      borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      clipBehavior: Clip.antiAlias,
      child: canTap
          ? Semantics(
              button: true,
              label:
                  '${topLabel?.headline ?? ''} ${nextFixed.subtitle}. '
                  'Tap to open next Fixed task.',
              child: InkWell(
                onTap: () => onNextFixedTap!(nextFixed.task),
                child: content,
              ),
            )
          : content,
    );
  }
}
