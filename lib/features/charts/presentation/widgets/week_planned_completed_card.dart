import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _WeekCompFilter { planned, completed }

/// Week `"Planned vs completed"` grouped bar chart rendered with `fl_chart`
/// `BarChart`, matching Figma `2175:70486`. Future days show planned only.
class WeekPlannedCompletedCard extends StatefulWidget {
  const WeekPlannedCompletedCard({required this.data, super.key});

  final WeekChartData data;

  @override
  State<WeekPlannedCompletedCard> createState() =>
      _WeekPlannedCompletedCardState();
}

class _WeekPlannedCompletedCardState extends State<WeekPlannedCompletedCard> {
  _WeekCompFilter? _filter;
  int? _selectedDayIndex;

  void _toggleFilter(_WeekCompFilter filter) {
    setState(() {
      _selectedDayIndex = null;
      _filter = _filter == filter ? null : filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;
    final total = data.totalCompletion;

    final plannedColor = theme.isDark
        ? colors.textBrand.withValues(alpha: 0.35)
        : PlanBPrimitives.secondaryBlue100;
    final completedColor = colors.surfaceBrand;

    final maxCount = data.days.fold<double>(
      1,
      (prev, d) => math.max(prev, d.completion.plannedCount.toDouble()),
    );
    final minBaseline = maxCount * 0.03;

    final summary =
        'Planned versus completed this week: ${total.plannedCount} tasks '
        'planned, ${total.completedCount} completed '
        '(${formatDurationLower(total.completedMin)} of '
        '${formatDurationLower(total.plannedMin)}). Future days show as '
        'planned only.';

    final effectivePlanned = _filter == _WeekCompFilter.completed
        ? plannedColor.withValues(alpha: 0.3)
        : plannedColor;
    final effectiveCompleted = _filter == _WeekCompFilter.planned
        ? completedColor.withValues(alpha: 0.3)
        : completedColor;

    final barGroups = <BarChartGroupData>[
      for (var i = 0; i < data.days.length; i++)
        () {
          final c = data.days[i].completion;
          final plannedY = c.plannedCount.toDouble();
          // Keep a subtle baseline cap when completed == 0 on planned days
          // matching Figma `2175:70499`, while future days stay strictly 0 in
          // data & readouts.
          final completedY = c.completedCount > 0
              ? c.completedCount.toDouble()
              : (c.plannedCount > 0 ? minBaseline : 0.0);

          return BarChartGroupData(
            x: i,
            barsSpace: 3,
            barRods: [
              BarChartRodData(
                toY: plannedY,
                width: 10,
                color: effectivePlanned,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
              ),
              BarChartRodData(
                toY: completedY,
                width: 10,
                color: effectiveCompleted,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
              ),
            ],
          );
        }(),
    ];

    return ChartsCard(
      key: const Key('charts_week_planned_completed_card'),
      title: 'Planned vs completed',
      subtitle: 'this week',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: SizedBox(
              height: 124,
              width: double.infinity,
              child: BarChart(
                BarChartData(
                  maxY: maxCount * 1.08,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (_, _, _, _) => null,
                    ),
                    touchCallback: (event, response) {
                      if (event is! FlTapUpEvent) return;
                      final idx = response?.spot?.touchedBarGroupIndex;
                      if (idx == null || idx < 0 || idx >= data.days.length) {
                        return;
                      }
                      setState(() {
                        _filter = null;
                        _selectedDayIndex = _selectedDayIndex == idx
                            ? null
                            : idx;
                      });
                    },
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= data.days.length) {
                            return const SizedBox.shrink();
                          }
                          final day = data.days[idx];
                          final highlight =
                              day.isToday || _selectedDayIndex == idx;
                          return Padding(
                            padding: const EdgeInsets.only(
                              top: PlanBPrimitives.spacing1,
                            ),
                            child: Text(
                              weekdayInitial(day.weekday),
                              style:
                                  (highlight
                                          ? PlanBTypography.captionsSmBold
                                          : PlanBTypography.captionsSmMedium)
                                      .copyWith(
                                        color: highlight
                                            ? colors.textBrand
                                            : colors.textSecondary,
                                      ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: barGroups,
                ),
                duration: Duration.zero,
              ),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_week_comp_legend_planned'),
                swatchColor: plannedColor,
                valueText: '${total.plannedCount}',
                label: 'planned',
                selected: _filter == _WeekCompFilter.planned,
                dimmed: _filter == _WeekCompFilter.completed,
                onTap: () => _toggleFilter(_WeekCompFilter.planned),
              ),
              ChartsLegendChip(
                key: const Key('charts_week_comp_legend_completed'),
                swatchColor: completedColor,
                valueText: '${total.completedCount}',
                label: 'completed',
                selected: _filter == _WeekCompFilter.completed,
                dimmed: _filter == _WeekCompFilter.planned,
                onTap: () => _toggleFilter(_WeekCompFilter.completed),
              ),
            ],
          ),
          if (_selectedDayIndex != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Builder(
              builder: (context) {
                final d = data.days[_selectedDayIndex!];
                final suffix = d.isFuture
                    ? ' (upcoming · planned only)'
                    : ' · ${d.completion.completedCount} completed';
                return ChartsSelectionReadout(
                  text:
                      '${weekdayShortName(d.weekday)}, ${d.date.day} '
                      '${monthShortName(d.date.month)}: '
                      '${d.completion.plannedCount} planned$suffix',
                );
              },
            ),
          ] else if (_filter != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(
              text: _filter == _WeekCompFilter.planned
                  ? 'Planned: ${total.plannedCount} tasks '
                        '(${formatDurationLower(total.plannedMin)})'
                  : 'Completed: ${total.completedCount} tasks '
                        '(${formatDurationLower(total.completedMin)})',
            ),
          ],
        ],
      ),
    );
  }
}
