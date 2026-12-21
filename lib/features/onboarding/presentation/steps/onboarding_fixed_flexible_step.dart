import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Step 3 of 9 — Fixed / Flexible / Available concept slide matching Figma
/// `PlanB/Onboarding-FixedFlexible` (`2178:70975`).
class OnboardingFixedFlexibleStep extends StatelessWidget {
  const OnboardingFixedFlexibleStep({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Fixed or Flexible?',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Every task is one or the other.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        _ConceptCard(
          badgeColor: colors.semanticFixed,
          badgeIcon: Icons.lock_outline_rounded,
          badgeIconColor: colors.iconOnBrand,
          title: 'Fixed',
          description:
              'Locked to its time. Work 9\u20136, a doctor\u2019s visit, '
              'sleep.',
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        _ConceptCard(
          badgeColor: colors.semanticFlexible,
          badgeIcon: Icons.swap_horiz_rounded,
          badgeIconColor: PlanBPrimitives.primaryNeutral1000,
          title: 'Flexible',
          description:
              'Can move or drop if the day changes. Gym 1h, reading, errands.',
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
          decoration: BoxDecoration(
            color: colors.surfaceTertiaryLight,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: colors.borderDefault),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Available',
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              Text(
                'Whatever is left of your 24h. When something new comes up, '
                'look at your Flexible tasks and decide what moves.',
                style: PlanBTypography.paragraphSmRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConceptCard extends StatelessWidget {
  const _ConceptCard({
    required this.badgeColor,
    required this.badgeIcon,
    required this.badgeIconColor,
    required this.title,
    required this.description,
  });

  final Color badgeColor;
  final IconData badgeIcon;
  final Color badgeIconColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(PlanBPrimitives.spacing2),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
                ),
                child: Icon(
                  badgeIcon,
                  size: PlanBPrimitives.size9,
                  color: badgeIconColor,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Text(
                  title,
                  style: PlanBTypography.displayBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            description,
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
