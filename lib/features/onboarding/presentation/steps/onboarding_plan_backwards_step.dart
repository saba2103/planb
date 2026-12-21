import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/hatched_fill.dart';
import 'package:planb/features/onboarding/domain/research_note.dart';
import 'package:planb/features/onboarding/presentation/widgets/why_this_works.dart';

/// Step 2 of 9 — Plan Backwards concept slide matching the R5 revamp frame
/// `Revamp/Onboarding-Planbackwards(copy)` (`2195:78945`).
class OnboardingPlanBackwardsStep extends StatelessWidget {
  const OnboardingPlanBackwardsStep({required this.displayName, super.key});

  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final greetingName = (displayName != null && displayName!.trim().isNotEmpty)
        ? '${displayName!.trim()}!'
        : 'there!';
    final barRadius = BorderRadius.circular(PlanBPrimitives.border7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Start with the 24 hours you have',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'People underestimate how long things take. Seeing all 24 hours '
          'keeps your plan honest.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: colors.borderTertiaryLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: PlanBPrimitives.spacing3,
                runSpacing: PlanBPrimitives.spacing2,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Hello,',
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      Text(
                        greetingName,
                        style: PlanBTypography.h6.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '16.78631',
                        style: PlanBTypography.h6.copyWith(
                          color: colors.textDefault,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      Text(
                        'hours left today',
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              Semantics(
                label: 'Sample day split: 8h Fixed, 5h Flexible, 11h Available',
                child: SizedBox(
                  height: PlanBPrimitives.size10,
                  child: ClipRRect(
                    borderRadius: barRadius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        HatchedFill(borderRadius: barRadius),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 8,
                              child: ColoredBox(color: colors.semanticFixed),
                            ),
                            Expanded(
                              flex: 5,
                              child: ColoredBox(color: colors.semanticFlexible),
                            ),
                            const Spacer(flex: 11),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              Wrap(
                spacing: PlanBPrimitives.spacing3,
                runSpacing: PlanBPrimitives.spacing2,
                children: [
                  _LegendDot(color: colors.semanticFixed, label: '8h Fixed'),
                  _LegendDot(
                    color: colors.semanticFlexible,
                    label: '5h Flexible',
                  ),
                  _LegendDot(
                    color: colors.semanticAvailableHatch,
                    label: '11h Available',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Text(
          'The countdown ticks in decimal hours on purpose. Your day is '
          'finite: spend it on purpose.',
          style: PlanBTypography.paragraphSmMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        const WhyThisWorksLink(note: ResearchNote.planningFallacy),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: PlanBPrimitives.size1,
          height: PlanBPrimitives.size1,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing1),
        Text(
          label,
          style: PlanBTypography.captionsMedium.copyWith(
            color: colors.textDefault,
          ),
        ),
      ],
    );
  }
}
