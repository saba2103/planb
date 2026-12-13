import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _MonthWeekFilter { fixed, flexible, available }

/// Month `"Fixed vs Flexible by week"` horizontal stacked strips matching
/// Figma `2176:70399`, with tappable legend and row inspection.
class MonthWeeklyBreakdownCard extends StatefulWidget {
  const MonthWeeklyBreakdownCard({required this.data, super.key});

  final MonthChartData data;

  @override
  State<MonthWeeklyBreakdownCard> createState() =>
      _MonthWeeklyBreakdownCardState();
}

class _MonthWeeklyBreakdownCardState extends State<MonthWeeklyBreakdownCard> {
  _MonthWeekFilter? _filter;
  int? _selectedWeekIdx;

  void _toggleFilter(_MonthWeekFilter filter) {
    setState(() {
      _selectedWeekIdx = null;
      _filter = _filter == filter ? null : filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;
    final availableColor = chartsAvailableBarColor(theme);

    final summary =
        'Fixed versus Flexible by week: '
        '${formatDurationLower(data.totalFixedMin)} Fixed, '
        '${formatDurationLower(data.totalFlexibleMin)} Flexible, '
        '${formatDurationLower(data.totalAvailableMin)} Available across '
        '${data.weeklyBuckets.length} weeks.';

    return ChartsCard(
      key: const Key('charts_month_weekly_card'),
      title: 'Fixed vs Flexible by week',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < data.weeklyBuckets.length; i++) ...[
            _WeekStripRow(
              bucket: data.weeklyBuckets[i],
              availableColor: availableColor,
              filter: _filter,
              selected: _selectedWeekIdx == i,
              onTap: () => setState(() {
                _filter = null;
                _selectedWeekIdx = _selectedWeekIdx == i ? null : i;
              }),
            ),
            if (i < data.weeklyBuckets.length - 1)
              const SizedBox(height: PlanBPrimitives.spacing2),
          ],
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_month_weekly_legend_fixed'),
                swatchColor: colors.semanticFixed,
                label: 'Fixed',
                selected: _filter == _MonthWeekFilter.fixed,
                dimmed: _filter != null && _filter != _MonthWeekFilter.fixed,
                onTap: () => _toggleFilter(_MonthWeekFilter.fixed),
              ),
              ChartsLegendChip(
                key: const Key('charts_month_weekly_legend_flexible'),
                swatchColor: colors.semanticFlexible,
                label: 'Flexible',
                selected: _filter == _MonthWeekFilter.flexible,
                dimmed: _filter != null && _filter != _MonthWeekFilter.flexible,
                onTap: () => _toggleFilter(_MonthWeekFilter.flexible),
              ),
              ChartsLegendChip(
                key: const Key('charts_month_weekly_legend_available'),
                swatchColor: availableColor,
                swatchBorderColor: theme.isDark ? colors.borderDefault : null,
                label: 'Available',
                selected: _filter == _MonthWeekFilter.available,
                dimmed:
                    _filter != null && _filter != _MonthWeekFilter.available,
                onTap: () => _toggleFilter(_MonthWeekFilter.available),
              ),
            ],
          ),
          if (_selectedWeekIdx != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Builder(
              builder: (context) {
                final b = data.weeklyBuckets[_selectedWeekIdx!];
                return ChartsSelectionReadout(
                  text:
                      '${b.label} (${b.startDate.day}\u2013${b.endDate.day} '
                      '${monthShortName(b.endDate.month)}): '
                      '${formatDurationLower(b.fixedMin)} Fixed · '
                      '${formatDurationLower(b.flexibleMin)} Flexible · '
                      '${formatDurationLower(b.availableMin)} Free',
                );
              },
            ),
          ] else if (_filter != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(
              text: switch (_filter!) {
                _MonthWeekFilter.fixed =>
                  'Month Fixed total: '
                      '${formatDurationLower(data.totalFixedMin)}',
                _MonthWeekFilter.flexible =>
                  'Month Flexible total: '
                      '${formatDurationLower(data.totalFlexibleMin)}',
                _MonthWeekFilter.available =>
                  'Month Available total: '
                      '${formatDurationLower(data.totalAvailableMin)}',
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekStripRow extends StatelessWidget {
  const _WeekStripRow({
    required this.bucket,
    required this.availableColor,
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final MonthWeekBucket bucket;
  final Color availableColor;
  final _MonthWeekFilter? filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final total = bucket.fixedMin + bucket.flexibleMin + bucket.availableMin;

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${bucket.label}: ${formatDurationLower(bucket.fixedMin)} Fixed, '
          '${formatDurationLower(bucket.flexibleMin)} Flexible, '
          '${formatDurationLower(bucket.availableMin)} Available',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: PlanBPrimitives.spacing1,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  bucket.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: selected ? colors.textDefault : colors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                  child: SizedBox(
                    height: PlanBPrimitives.size6,
                    child: total <= 0
                        ? ColoredBox(color: availableColor)
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (bucket.fixedMin > 0)
                                Expanded(
                                  flex: bucket.fixedMin,
                                  child: ColoredBox(
                                    color:
                                        filter == null ||
                                            filter == _MonthWeekFilter.fixed
                                        ? colors.semanticFixed
                                        : colors.semanticFixed.withValues(
                                            alpha: 0.25,
                                          ),
                                  ),
                                ),
                              if (bucket.flexibleMin > 0)
                                Expanded(
                                  flex: bucket.flexibleMin,
                                  child: ColoredBox(
                                    color:
                                        filter == null ||
                                            filter == _MonthWeekFilter.flexible
                                        ? colors.semanticFlexible
                                        : colors.semanticFlexible.withValues(
                                            alpha: 0.25,
                                          ),
                                  ),
                                ),
                              if (bucket.availableMin > 0)
                                Expanded(
                                  flex: bucket.availableMin,
                                  child: ColoredBox(
                                    color:
                                        filter == null ||
                                            filter == _MonthWeekFilter.available
                                        ? availableColor
                                        : availableColor.withValues(
                                            alpha: 0.25,
                                          ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
