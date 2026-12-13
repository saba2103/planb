import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _AllocationSegment { fixed, flexible, available }

/// Day `"Fixed vs Flexible"` card matching Figma `2175:70180` / `2183:75187`.
class DayFixedFlexibleCard extends StatefulWidget {
  const DayFixedFlexibleCard({
    required this.budget,
    this.subtitleOverride,
    super.key,
  });

  final DayBudget budget;
  final String? subtitleOverride;

  @override
  State<DayFixedFlexibleCard> createState() => _DayFixedFlexibleCardState();
}

class _DayFixedFlexibleCardState extends State<DayFixedFlexibleCard> {
  _AllocationSegment? _selected;

  void _toggle(_AllocationSegment segment) {
    setState(() {
      _selected = _selected == segment ? null : segment;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final budget = widget.budget;
    final availableColor = chartsAvailableBarColor(theme);

    final fixedText = formatDurationLower(budget.fixedMin);
    final flexibleText = formatDurationLower(budget.flexibleMin);
    final availableText = formatDurationLower(budget.availableMin);
    final subtitle =
        widget.subtitleOverride ??
        (budget.isOverBudget
            ? 'Over by ${formatDurationLower(budget.overByMin)}'
            : '${formatDurationLower(budget.budgetMin)} day');

    final overSuffix = budget.isOverBudget
        ? ' Over budget by ${formatDurationLower(budget.overByMin)}.'
        : '';
    final summary =
        'Fixed versus Flexible for 24-hour day: '
        '$fixedText Fixed, $flexibleText Flexible, $availableText Available.'
        '$overSuffix';

    final totalBarMin =
        budget.fixedMin + budget.flexibleMin + budget.availableMin;

    return ChartsCard(
      key: const Key('charts_day_fixed_flexible_card'),
      title: 'Fixed vs Flexible',
      subtitle: subtitle,
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            child: SizedBox(
              height: PlanBPrimitives.size11,
              width: double.infinity,
              child: totalBarMin <= 0
                  ? ColoredBox(color: availableColor)
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (budget.fixedMin > 0)
                          Expanded(
                            flex: budget.fixedMin,
                            child: GestureDetector(
                              onTap: () => _toggle(_AllocationSegment.fixed),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 140),
                                opacity:
                                    _selected == null ||
                                        _selected == _AllocationSegment.fixed
                                    ? 1.0
                                    : 0.35,
                                child: ColoredBox(color: colors.semanticFixed),
                              ),
                            ),
                          ),
                        if (budget.flexibleMin > 0)
                          Expanded(
                            flex: budget.flexibleMin,
                            child: GestureDetector(
                              onTap: () => _toggle(_AllocationSegment.flexible),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 140),
                                opacity:
                                    _selected == null ||
                                        _selected == _AllocationSegment.flexible
                                    ? 1.0
                                    : 0.35,
                                child: ColoredBox(
                                  color: colors.semanticFlexible,
                                ),
                              ),
                            ),
                          ),
                        if (budget.availableMin > 0)
                          Expanded(
                            flex: budget.availableMin,
                            child: GestureDetector(
                              onTap: () =>
                                  _toggle(_AllocationSegment.available),
                              child: AnimatedOpacity(
                                duration: const Duration(milliseconds: 140),
                                opacity:
                                    _selected == null ||
                                        _selected ==
                                            _AllocationSegment.available
                                    ? 1.0
                                    : 0.35,
                                child: ColoredBox(color: availableColor),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing1,
            children: [
              ChartsLegendChip(
                key: const Key('charts_day_legend_fixed'),
                swatchColor: colors.semanticFixed,
                valueText: fixedText,
                label: 'Fixed',
                selected: _selected == _AllocationSegment.fixed,
                dimmed:
                    _selected != null && _selected != _AllocationSegment.fixed,
                onTap: () => _toggle(_AllocationSegment.fixed),
              ),
              ChartsLegendChip(
                key: const Key('charts_day_legend_flexible'),
                swatchColor: colors.semanticFlexible,
                valueText: flexibleText,
                label: 'Flexible',
                selected: _selected == _AllocationSegment.flexible,
                dimmed:
                    _selected != null &&
                    _selected != _AllocationSegment.flexible,
                onTap: () => _toggle(_AllocationSegment.flexible),
              ),
              ChartsLegendChip(
                key: const Key('charts_day_legend_available'),
                swatchColor: availableColor,
                swatchBorderColor: theme.isDark ? colors.borderDefault : null,
                valueText: availableText,
                label: 'Available',
                selected: _selected == _AllocationSegment.available,
                dimmed:
                    _selected != null &&
                    _selected != _AllocationSegment.available,
                onTap: () => _toggle(_AllocationSegment.available),
              ),
            ],
          ),
          if (_selected != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(text: _readoutText(budget)),
          ],
        ],
      ),
    );
  }

  String _readoutText(DayBudget budget) {
    final denom = budget.budgetMin > 0 ? budget.budgetMin : 1440;
    return switch (_selected!) {
      _AllocationSegment.fixed =>
        'Fixed: ${formatDurationLower(budget.fixedMin)} '
            '(${(budget.fixedMin * 100 / denom).round()}% of 24h)',
      _AllocationSegment.flexible =>
        'Flexible: ${formatDurationLower(budget.flexibleMin)} '
            '(${(budget.flexibleMin * 100 / denom).round()}% of 24h)',
      _AllocationSegment.available =>
        'Available: ${formatDurationLower(budget.availableMin)} '
            '(${(budget.availableMin * 100 / denom).round()}% of 24h)',
    };
  }
}
