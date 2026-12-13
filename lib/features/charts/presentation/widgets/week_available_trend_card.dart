import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// Week `"Available time trend"` vertical green bar chart rendered with
/// `fl_chart` `BarChart`, matching Figma `2175:70521`.
class WeekAvailableTrendCard extends StatefulWidget {
  const WeekAvailableTrendCard({required this.data, super.key});

  final WeekChartData data;

  @override
  State<WeekAvailableTrendCard> createState() => _WeekAvailableTrendCardState();
}

class _WeekAvailableTrendCardState extends State<WeekAvailableTrendCard> {
  int? _selectedDayIndex;
  bool _highlightWeekends = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final data = widget.data;
    final barColor = colors.colorsGreen;

    final maxHours = data.days.fold<double>(
      1,
      (prev, d) => math.max(prev, d.budget.availableMin / 60.0),
    );

    final dayDescriptions = data.days
        .map(
          (d) =>
              '${weekdayShortName(d.weekday)} '
              '${formatDurationLower(d.budget.availableMin)}',
        )
        .join(', ');
    final summary =
        'Available time trend in hours free: $dayDescriptions. '
        '${data.availableTrendInsight}';

    final barGroups = <BarChartGroupData>[
      for (var i = 0; i < data.days.length; i++)
        () {
          final day = data.days[i];
          final hours = day.budget.availableMin / 60.0;
          final isWeekend =
              day.weekday == DateTime.saturday ||
              day.weekday == DateTime.sunday;
          final dimmed = _highlightWeekends && !isWeekend;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: hours,
                width: _selectedDayIndex == i ? 12 : 9,
                color: dimmed ? barColor.withValues(alpha: 0.3) : barColor,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
              ),
            ],
          );
        }(),
    ];

    return ChartsCard(
      key: const Key('charts_week_available_trend_card'),
      title: 'Available time trend',
      subtitle: 'hours free',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: BarChart(
                BarChartData(
                  maxY: math.max(maxHours * 1.15, 2),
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
                        _selectedDayIndex = _selectedDayIndex == idx
                            ? null
                            : idx;
                      });
                    },
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= data.days.length) {
                            return const SizedBox.shrink();
                          }
                          final availMin = data.days[idx].budget.availableMin;
                          final roundedHours = (availMin / 60).round();
                          final compact = availMin > 0 && availMin < 60
                              ? '${availMin}m'
                              : '${roundedHours}h';
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: PlanBPrimitives.spacing1,
                            ),
                            child: Text(
                              compact,
                              style: PlanBTypography.captionsSmBold.copyWith(
                                color: _selectedDayIndex == idx
                                    ? colors.textDefault
                                    : colors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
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
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            data.availableTrendInsight,
            key: const Key('charts_week_available_insight'),
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_week_avail_legend_all'),
                swatchColor: barColor,
                valueText: formatDurationLower(data.availableMin),
                label: 'Free total',
                selected: !_highlightWeekends && _selectedDayIndex == null,
                onTap: () => setState(() {
                  _highlightWeekends = false;
                  _selectedDayIndex = null;
                }),
              ),
              ChartsLegendChip(
                key: const Key('charts_week_avail_legend_weekends'),
                swatchColor: barColor,
                label: 'Highlight weekends',
                selected: _highlightWeekends,
                onTap: () => setState(() {
                  _selectedDayIndex = null;
                  _highlightWeekends = !_highlightWeekends;
                }),
              ),
            ],
          ),
          if (_selectedDayIndex != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Builder(
              builder: (context) {
                final d = data.days[_selectedDayIndex!];
                return ChartsSelectionReadout(
                  text:
                      '${weekdayFullName(d.weekday)}: '
                      '${formatDurationLower(d.budget.availableMin)} free '
                      '(${formatDurationLower(d.budget.plannedMin)} planned)',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
