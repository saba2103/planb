import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _WeekAllocFilter { fixed, flexible, available }

/// Week `"Time allocation"` stacked daily bar chart rendered with `fl_chart`
/// `BarChart`, matching Figma `2175:70429`.
class WeekTimeAllocationCard extends StatefulWidget {
  const WeekTimeAllocationCard({required this.data, super.key});

  final WeekChartData data;

  @override
  State<WeekTimeAllocationCard> createState() => _WeekTimeAllocationCardState();
}

class _WeekTimeAllocationCardState extends State<WeekTimeAllocationCard> {
  _WeekAllocFilter? _filter;
  int? _selectedDayIndex;

  void _toggleFilter(_WeekAllocFilter filter) {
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
    final availableColor = chartsAvailableBarColor(theme);

    final maxHours = data.days.fold<double>(
      24,
      (prev, d) => math.max(
        prev,
        (d.budget.fixedMin + d.budget.flexibleMin + d.budget.availableMin) / 60,
      ),
    );

    final summary =
        'Weekly time allocation: ${formatDurationLower(data.fixedMin)} Fixed, '
        '${formatDurationLower(data.flexibleMin)} Flexible, and '
        '${formatDurationLower(data.availableMin)} Available across 7 days.';

    Color effectiveColor(Color base, _WeekAllocFilter kind) {
      if (_filter == null || _filter == kind) return base;
      return base.withValues(alpha: 0.25);
    }

    final barGroups = <BarChartGroupData>[
      for (var i = 0; i < data.days.length; i++)
        () {
          final b = data.days[i].budget;
          final fixedH = b.fixedMin / 60.0;
          final flexH = b.flexibleMin / 60.0;
          final availH = b.availableMin / 60.0;
          final totalH = fixedH + flexH + availH;

          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: totalH,
                width: _selectedDayIndex == i ? 30 : 26,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border7),
                color: availableColor,
                rodStackItems: [
                  if (fixedH > 0)
                    BarChartRodStackItem(
                      0,
                      fixedH,
                      effectiveColor(
                        colors.semanticFixed,
                        _WeekAllocFilter.fixed,
                      ),
                    ),
                  if (flexH > 0)
                    BarChartRodStackItem(
                      fixedH,
                      fixedH + flexH,
                      effectiveColor(
                        colors.semanticFlexible,
                        _WeekAllocFilter.flexible,
                      ),
                    ),
                  if (availH > 0)
                    BarChartRodStackItem(
                      fixedH + flexH,
                      totalH,
                      effectiveColor(
                        availableColor,
                        _WeekAllocFilter.available,
                      ),
                    ),
                ],
              ),
            ],
          );
        }(),
    ];

    return ChartsCard(
      key: const Key('charts_week_allocation_card'),
      title: 'Time allocation',
      subtitle: 'hours per day',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: SizedBox(
              height: 180,
              width: double.infinity,
              child: BarChart(
                BarChartData(
                  maxY: maxHours,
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
                        reservedSize: 24,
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
                              top: PlanBPrimitives.spacing1 + 2,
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
                key: const Key('charts_week_alloc_legend_fixed'),
                swatchColor: colors.semanticFixed,
                label: 'Fixed',
                selected: _filter == _WeekAllocFilter.fixed,
                dimmed: _filter != null && _filter != _WeekAllocFilter.fixed,
                onTap: () => _toggleFilter(_WeekAllocFilter.fixed),
              ),
              ChartsLegendChip(
                key: const Key('charts_week_alloc_legend_flexible'),
                swatchColor: colors.semanticFlexible,
                label: 'Flexible',
                selected: _filter == _WeekAllocFilter.flexible,
                dimmed: _filter != null && _filter != _WeekAllocFilter.flexible,
                onTap: () => _toggleFilter(_WeekAllocFilter.flexible),
              ),
              ChartsLegendChip(
                key: const Key('charts_week_alloc_legend_available'),
                swatchColor: availableColor,
                swatchBorderColor: theme.isDark ? colors.borderDefault : null,
                label: 'Available',
                selected: _filter == _WeekAllocFilter.available,
                dimmed:
                    _filter != null && _filter != _WeekAllocFilter.available,
                onTap: () => _toggleFilter(_WeekAllocFilter.available),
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
                      '${weekdayShortName(d.weekday)}, ${d.date.day} '
                      '${monthShortName(d.date.month)}: '
                      '${formatDurationLower(d.budget.fixedMin)} Fixed · '
                      '${formatDurationLower(d.budget.flexibleMin)} Flexible · '
                      '${formatDurationLower(d.budget.availableMin)} Free',
                );
              },
            ),
          ] else if (_filter != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(text: _filterReadout(data)),
          ],
        ],
      ),
    );
  }

  String _filterReadout(WeekChartData data) {
    return switch (_filter!) {
      _WeekAllocFilter.fixed =>
        'Fixed total: ${formatDurationLower(data.fixedMin)} '
            '(avg ${formatDurationLower((data.fixedMin / 7).round())}/day)',
      _WeekAllocFilter.flexible =>
        'Flexible total: ${formatDurationLower(data.flexibleMin)} '
            '(avg ${formatDurationLower((data.flexibleMin / 7).round())}/day)',
      _WeekAllocFilter.available =>
        'Available total: ${formatDurationLower(data.availableMin)} '
            '(avg ${formatDurationLower((data.availableMin / 7).round())}/day)',
    };
  }
}
