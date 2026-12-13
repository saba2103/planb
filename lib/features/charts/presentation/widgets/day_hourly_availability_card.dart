import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _HourlyFilter { busy, free }

/// Day `"Available time by hour"` 24-column strip matching Figma
/// `2175:70267` / `2183:75274`, painted inside a single [RepaintBoundary]
/// with tap hit-testing and tappable `Planned` / `Free` legend.
class DayHourlyAvailabilityCard extends StatefulWidget {
  const DayHourlyAvailabilityCard({required this.data, super.key});

  final DayChartData data;

  @override
  State<DayHourlyAvailabilityCard> createState() =>
      _DayHourlyAvailabilityCardState();
}

class _DayHourlyAvailabilityCardState extends State<DayHourlyAvailabilityCard> {
  int? _selectedHour;
  _HourlyFilter? _filter;

  void _toggleFilter(_HourlyFilter filter) {
    setState(() {
      _selectedHour = null;
      _filter = _filter == filter ? null : filter;
    });
  }

  void _selectHourFromTap(double localX, double width) {
    if (width <= 0) return;
    final hour = ((localX / width) * 24).floor().clamp(0, 23);
    setState(() {
      _filter = null;
      _selectedHour = _selectedHour == hour ? null : hour;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;
    final freeColor = chartsAvailableBarColor(theme);
    final busyBaseColor = colors.surfaceBrand;

    final subtitle = data.isToday
        ? 'today'
        : data.range.formatCompactSubtitle();

    final summary =
        'Available time by hour for $subtitle. ${data.freeBlocksSummary}.';

    return ChartsCard(
      key: const Key('charts_day_hourly_card'),
      title: 'Available time by hour',
      subtitle: subtitle,
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _selectHourFromTap(
                  details.localPosition.dx,
                  constraints.maxWidth,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: PlanBMetrics.layoutMinTapTarget,
                  ),
                  child: Center(
                    child: RepaintBoundary(
                      child: SizedBox(
                        width: double.infinity,
                        height: PlanBPrimitives.size12,
                        child: CustomPaint(
                          painter: _HourlyBarsPainter(
                            bins: data.hourlyBins,
                            busyBaseColor: busyBaseColor,
                            freeColor: freeColor,
                            selectedBorderColor: colors.borderInvert,
                            selectedHour: _selectedHour,
                            filter: _filter,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final tick in const [
                '12 AM',
                '6 AM',
                '12 PM',
                '6 PM',
                '12 AM',
              ])
                Text(
                  tick,
                  style: PlanBTypography.captionsSmMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            data.freeBlocksSummary,
            key: const Key('charts_day_free_blocks_summary'),
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_day_hourly_legend_busy'),
                swatchColor: busyBaseColor,
                label: 'Planned',
                selected: _filter == _HourlyFilter.busy,
                dimmed: _filter == _HourlyFilter.free,
                onTap: () => _toggleFilter(_HourlyFilter.busy),
              ),
              ChartsLegendChip(
                key: const Key('charts_day_hourly_legend_free'),
                swatchColor: freeColor,
                swatchBorderColor: theme.isDark ? colors.borderDefault : null,
                label: 'Free',
                selected: _filter == _HourlyFilter.free,
                dimmed: _filter == _HourlyFilter.busy,
                onTap: () => _toggleFilter(_HourlyFilter.free),
              ),
            ],
          ),
          if (_selectedHour != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Builder(
              builder: (context) {
                final bin = data.hourlyBins[_selectedHour!];
                final range = formatTimeRange(
                  bin.hour * 60,
                  (bin.hour + 1) * 60,
                );
                return ChartsSelectionReadout(
                  text:
                      '$range: ${formatDurationLower(bin.busyMin)} planned · '
                      '${formatDurationLower(bin.freeMin)} free',
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _HourlyBarsPainter extends CustomPainter {
  const _HourlyBarsPainter({
    required this.bins,
    required this.busyBaseColor,
    required this.freeColor,
    required this.selectedBorderColor,
    required this.selectedHour,
    required this.filter,
  });

  final List<HourlyAvailabilityBin> bins;
  final Color busyBaseColor;
  final Color freeColor;
  final Color selectedBorderColor;
  final int? selectedHour;
  final _HourlyFilter? filter;

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty || size.width <= 0 || size.height <= 0) return;
    const count = 24;
    const gap = 2.0;
    final barWidth = ((size.width - gap * (count - 1)) / count).clamp(
      2.0,
      size.width,
    );
    const radius = Radius.circular(PlanBPrimitives.border5);
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = selectedBorderColor;

    for (var i = 0; i < count && i < bins.length; i++) {
      final bin = bins[i];
      final left = i * (barWidth + gap);
      final rect = Rect.fromLTWH(left, 0, barWidth, size.height);
      final rrect = RRect.fromRectAndRadius(rect, radius);

      final Color baseColor;
      if (bin.isFullyFree) {
        baseColor = freeColor;
      } else {
        final alpha = (0.35 + bin.busyFraction * 0.65).clamp(0.35, 1.0);
        baseColor = busyBaseColor.withValues(alpha: alpha);
      }

      var effectiveAlpha = baseColor.a;
      if (filter == _HourlyFilter.busy && bin.isFullyFree) {
        effectiveAlpha *= 0.25;
      } else if (filter == _HourlyFilter.free && !bin.isFullyFree) {
        effectiveAlpha *= 0.25;
      }

      fillPaint.color = baseColor.withValues(alpha: effectiveAlpha);
      canvas.drawRRect(rrect, fillPaint);

      if (selectedHour == i) {
        canvas.drawRRect(rrect, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyBarsPainter oldDelegate) =>
      oldDelegate.bins != bins ||
      oldDelegate.busyBaseColor != busyBaseColor ||
      oldDelegate.freeColor != freeColor ||
      oldDelegate.selectedBorderColor != selectedBorderColor ||
      oldDelegate.selectedHour != selectedHour ||
      oldDelegate.filter != filter;
}
