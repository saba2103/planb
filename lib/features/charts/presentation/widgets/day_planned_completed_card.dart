import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _CompletionSlice { completed, remaining }

/// Day `"Planned vs completed"` donut card rendered with `fl_chart` `PieChart`,
/// matching Figma `2175:70201` / `2183:75208`.
class DayPlannedCompletedCard extends StatefulWidget {
  const DayPlannedCompletedCard({required this.data, super.key});

  final DayChartData data;

  @override
  State<DayPlannedCompletedCard> createState() =>
      _DayPlannedCompletedCardState();
}

class _DayPlannedCompletedCardState extends State<DayPlannedCompletedCard> {
  _CompletionSlice? _selected;

  void _toggle(_CompletionSlice slice) {
    setState(() {
      _selected = _selected == slice ? null : slice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;
    final comp = data.completion;
    final trackColor = chartsAvailableBarColor(theme);
    final completedColor = colors.surfaceBrand;

    final subtitle = data.isToday
        ? 'so far today'
        : (data.isFuture ? 'planned only' : 'completed');

    final description = data.isFuture
        ? '${comp.plannedCount} ${comp.plannedCount == 1 ? 'task' : 'tasks'} '
              'planned. Future time shows as planned only.'
        : data.isToday
        ? '${comp.completedCount} of ${comp.plannedCount} tasks have passed '
              'their end time today.'
        : '${comp.completedCount} of ${comp.plannedCount} tasks completed '
              'on this day.';

    final summary =
        'Planned versus completed: ${data.completionPercent} percent. '
        '${comp.completedCount} of ${comp.plannedCount} tasks completed '
        '(${formatDurationLower(comp.completedMin)} of '
        '${formatDurationLower(comp.plannedMin)}). $description';

    final completedCount = comp.completedCount;
    final remainingCount = comp.remainingCount;
    final sections = <PieChartSectionData>[
      if (completedCount > 0)
        PieChartSectionData(
          value: completedCount.toDouble(),
          color: _selected == _CompletionSlice.remaining
              ? completedColor.withValues(alpha: 0.35)
              : completedColor,
          radius: _selected == _CompletionSlice.completed ? 16 : 13,
          showTitle: false,
        ),
      if (remainingCount > 0 || completedCount == 0)
        PieChartSectionData(
          value: (remainingCount > 0 ? remainingCount : 1).toDouble(),
          color: _selected == _CompletionSlice.completed
              ? trackColor.withValues(alpha: 0.45)
              : trackColor,
          radius: _selected == _CompletionSlice.remaining ? 16 : 13,
          showTitle: false,
        ),
    ];

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackVertically = textScale >= 1.6;

    final donutWidget = RepaintBoundary(
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: 0,
                centerSpaceRadius: 38,
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions) return;
                    if (event is! FlTapUpEvent) return;
                    final idx = response?.touchedSection?.touchedSectionIndex;
                    if (idx == null || idx < 0) return;
                    if (completedCount > 0 && idx == 0) {
                      _toggle(_CompletionSlice.completed);
                    } else {
                      _toggle(_CompletionSlice.remaining);
                    }
                  },
                ),
                sections: sections,
              ),
              duration: Duration.zero,
            ),
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing2,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${comp.completedCount}/${comp.plannedCount}',
                        style: PlanBTypography.h6.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        data.isFuture ? 'upcoming' : 'completed',
                        style: PlanBTypography.captionsSmMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final detailColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${data.completionPercent}%',
          key: const Key('charts_day_completion_percent'),
          style: PlanBTypography.h5.copyWith(color: colors.textBrand),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          description,
          style: PlanBTypography.captionsRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Tasks complete on their own once their time is up.',
          style: PlanBTypography.captionsSmMedium.copyWith(
            color: colors.textDefault,
          ),
        ),
      ],
    );

    return ChartsCard(
      key: const Key('charts_day_planned_completed_card'),
      title: 'Planned vs completed',
      subtitle: subtitle,
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (stackVertically)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: donutWidget),
                const SizedBox(height: PlanBPrimitives.spacing3),
                detailColumn,
              ],
            )
          else
            Row(
              children: [
                donutWidget,
                const SizedBox(width: PlanBPrimitives.spacing4),
                Expanded(child: detailColumn),
              ],
            ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_day_legend_completed'),
                swatchColor: completedColor,
                valueText: formatDurationLower(comp.completedMin),
                label: 'Completed',
                selected: _selected == _CompletionSlice.completed,
                dimmed:
                    _selected != null &&
                    _selected != _CompletionSlice.completed,
                onTap: () => _toggle(_CompletionSlice.completed),
              ),
              ChartsLegendChip(
                key: const Key('charts_day_legend_remaining'),
                swatchColor: trackColor,
                swatchBorderColor: theme.isDark ? colors.borderDefault : null,
                valueText: formatDurationLower(comp.remainingMin),
                label: data.isFuture ? 'Planned' : 'Remaining',
                selected: _selected == _CompletionSlice.remaining,
                dimmed:
                    _selected != null &&
                    _selected != _CompletionSlice.remaining,
                onTap: () => _toggle(_CompletionSlice.remaining),
              ),
            ],
          ),
          if (_selected != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(
              text: _selected == _CompletionSlice.completed
                  ? 'Completed: ${comp.completedCount} tasks '
                        '(${formatDurationLower(comp.completedMin)})'
                  : '${data.isFuture ? 'Planned' : 'Remaining'}: '
                        '${comp.remainingCount} tasks '
                        '(${formatDurationLower(comp.remainingMin)})',
            ),
          ],
        ],
      ),
    );
  }
}
