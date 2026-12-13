import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/hatched_fill.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

/// Date label, 24h Fixed / Flexible / Available duration strip, and legend
/// matching Figma Molecules/Time Strip (with "Flexible" terminology).
class HomeDurationStrip extends StatelessWidget {
  const HomeDurationStrip({required this.budget, super.key});

  final DayBudget budget;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final radius = BorderRadius.circular(PlanBPrimitives.border8);

    final fixedLabel = formatDurationLower(budget.fixedMin);
    final flexibleLabel = formatDurationLower(budget.flexibleMin);
    final availableLabel = formatDurationLower(budget.availableMin);

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final wrapLegend = textScale >= 1.35;

    final legendItems = <Widget>[
      _LegendItem(
        swatch: Container(
          width: PlanBPrimitives.size4,
          height: PlanBPrimitives.size4,
          decoration: BoxDecoration(
            color: colors.semanticFixed,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        duration: fixedLabel,
        label: 'Fixed',
      ),
      _LegendItem(
        swatch: Container(
          width: PlanBPrimitives.size4,
          height: PlanBPrimitives.size4,
          decoration: BoxDecoration(
            color: colors.semanticFlexible,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        duration: flexibleLabel,
        label: 'Flexible',
      ),
      _LegendItem(
        swatch: Container(
          width: PlanBPrimitives.size4,
          height: PlanBPrimitives.size4,
          decoration: BoxDecoration(
            color: colors.surfaceTertiaryLight2,
            border: Border.all(color: colors.borderDisabled),
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        duration: availableLabel,
        label: 'Available',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          formatHomeDate(budget.date),
          key: const Key('home_date_label'),
          style: PlanBTypography.bodySemiBold.copyWith(
            color: colors.textDefault,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Semantics(
          label:
              'Daily duration strip: $fixedLabel Fixed, '
              '$flexibleLabel Flexible, $availableLabel Available.',
          child: SizedBox(
            width: double.infinity,
            height: PlanBPrimitives.size13,
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  HatchedFill(borderRadius: radius),
                  if (budget.plannedMin > 0)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (budget.fixedMin > 0)
                          Expanded(
                            flex: budget.fixedMin,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.semanticFixed,
                                borderRadius: radius,
                              ),
                            ),
                          ),
                        if (budget.flexibleMin > 0)
                          Expanded(
                            flex: budget.flexibleMin,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.semanticFlexible,
                                borderRadius: radius,
                              ),
                            ),
                          ),
                        if (budget.availableMin > 0)
                          Spacer(flex: budget.availableMin),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        if (wrapLegend)
          Wrap(
            spacing: PlanBPrimitives.spacing3,
            runSpacing: PlanBPrimitives.spacing1,
            children: legendItems,
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: legendItems,
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.swatch,
    required this.duration,
    required this.label,
  });

  final Widget swatch;
  final String duration;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: PlanBPrimitives.spacing1),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: duration,
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  color: colors.textDefault,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(
                text: ' $label',
                style: PlanBTypography.paragraphSmRegular.copyWith(
                  color: colors.textDefault,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
