import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// Month `"This month"` key-value summary card matching Figma `2176:70379`,
/// including `"Dump tasks cleared"`.
class MonthSummaryCard extends StatelessWidget {
  const MonthSummaryCard({required this.data, super.key});

  final MonthChartData data;

  @override
  Widget build(BuildContext context) {
    final avgPlanned = formatDurationLower(data.avgPlannedMin);
    final avgFree = formatDurationLower(data.avgFreeMin);
    final fixedVsFlex = '${data.fixedPercent}% · ${data.flexiblePercent}%';

    final busiest = data.busiestDay;
    final busiestText = busiest == null
        ? 'None'
        : '${weekdayShortName(busiest.weekday)}, ${busiest.date.day} '
              '${monthShortName(busiest.date.month)} · '
              '${formatDurationLower(busiest.budget.plannedMin)}';

    final dumpWord = data.clearedDumpCount == 1 ? 'task' : 'tasks';
    final dumpText = '${data.clearedDumpCount} $dumpWord';

    final summary =
        'Monthly summary for ${data.range.formatCompactSubtitle()}: '
        'average planned per day $avgPlanned, average free per day $avgFree, '
        'Fixed versus Flexible $fixedVsFlex, busiest day $busiestText, '
        'dump tasks cleared $dumpText.';

    return ChartsCard(
      key: const Key('charts_month_summary_card'),
      title: 'This month',
      subtitle: data.range.formatCompactSubtitle(),
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _SummaryRow(label: 'Avg planned per day', value: avgPlanned),
          const SizedBox(height: PlanBPrimitives.spacing2 + 2),
          _SummaryRow(label: 'Avg free per day', value: avgFree),
          const SizedBox(height: PlanBPrimitives.spacing2 + 2),
          _SummaryRow(label: 'Fixed vs Flexible', value: fixedVsFlex),
          const SizedBox(height: PlanBPrimitives.spacing2 + 2),
          _SummaryRow(label: 'Busiest day', value: busiestText),
          const SizedBox(height: PlanBPrimitives.spacing2 + 2),
          _SummaryRow(
            key: const Key('charts_month_dump_cleared_row'),
            label: 'Dump tasks cleared',
            value: dumpText,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    if (textScale >= 1.65) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: PlanBTypography.bodyBold.copyWith(color: colors.textDefault),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            label,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textDefault,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
