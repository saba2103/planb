import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P01 placeholder for the Charts tab (`/charts`).
class ChartsPlaceholderScreen extends StatelessWidget {
  const ChartsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      children: [
        PlanBTitleBar.brand(onCtaPressed: () {}, onAvatarTap: () {}),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('charts_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing6,
              vertical: PlanBPrimitives.spacing4,
            ),
            children: [
              Text(
                'Charts',
                style: PlanBTypography.h4.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing1),
              Text(
                'Where your hours actually go',
                style: PlanBTypography.bodyRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              const Wrap(
                spacing: PlanBPrimitives.spacing2,
                runSpacing: PlanBPrimitives.spacing2,
                children: [
                  PlanBChipSm(label: 'Day', selected: true),
                  PlanBChipSm(label: 'Week'),
                  PlanBChipSm(label: 'Month'),
                ],
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              for (final cardTitle in const [
                'Fixed vs Flexible',
                'Planned vs completed',
                'By label',
                'Available time by hour',
              ]) ...[
                Container(
                  padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                  decoration: BoxDecoration(
                    color: colors.surfaceDefault,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border9,
                    ),
                    border: Border.all(color: colors.borderDefault),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cardTitle,
                        style: PlanBTypography.displayBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing3),
                      const HatchedFill(
                        height: PlanBPrimitives.size11,
                        borderRadius: BorderRadius.all(
                          Radius.circular(PlanBPrimitives.border8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
              ],
              const PlanBFooter(tagline: PlanBFooter.chartsTagline),
            ],
          ),
        ),
      ],
    );
  }
}
