import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';

/// 4 KPI summary cards (`Planned`, `Fixed`, `Flexible`, `Free`) shown at the
/// top of the Week Overview, matching Figma `2175:70416`.
class WeekKpiRow extends StatelessWidget {
  const WeekKpiRow({required this.data, super.key});

  final WeekChartData data;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final flexibleTextColor = theme.isDark
        ? colors.semanticFlexible
        : PlanBPrimitives.primaryWarning600;

    final tiles = <Widget>[
      _KpiTile(
        key: const Key('charts_week_kpi_planned'),
        value: formatDurationLower(data.plannedMin),
        label: 'Planned',
        valueColor: colors.textBrand,
      ),
      _KpiTile(
        key: const Key('charts_week_kpi_fixed'),
        value: formatDurationLower(data.fixedMin),
        label: 'Fixed',
        valueColor: colors.semanticFixed,
      ),
      _KpiTile(
        key: const Key('charts_week_kpi_flexible'),
        value: formatDurationLower(data.flexibleMin),
        label: 'Flexible',
        valueColor: flexibleTextColor,
      ),
      _KpiTile(
        key: const Key('charts_week_kpi_free'),
        value: formatDurationLower(data.availableMin),
        label: 'Free',
        valueColor: colors.textSecondary,
      ),
    ];

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (textScale >= 1.45) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(child: tiles[1]),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Row(
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(child: tiles[3]),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          Expanded(child: tiles[i]),
          if (i < tiles.length - 1)
            const SizedBox(width: PlanBPrimitives.spacing2),
        ],
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.value,
    required this.label,
    required this.valueColor,
    super.key,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final cardSurface = theme.isDark
        ? colors.surfaceTertiaryLight
        : colors.surfaceDefault;
    final cardBorder = theme.isDark
        ? colors.borderDefault
        : colors.borderTertiaryLight;

    return Semantics(
      label: '$value $label',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing2,
          vertical: PlanBPrimitives.spacing2 + 2,
        ),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: PlanBTypography.displayBold.copyWith(color: valueColor),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlanBTypography.captionsSmMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
