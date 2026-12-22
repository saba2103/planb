import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _MonthHeatFilter { busy, light }

/// Month `"Planned hours per day"` calendar heatmap painted in a single
/// [RepaintBoundary] + [CustomPainter] for <16 ms/frame performance even on
/// busy months, matching Figma `2176:70290`.
class MonthHeatmapCard extends StatefulWidget {
  const MonthHeatmapCard({
    required this.data,
    required this.onOpenDay,
    super.key,
  });

  final MonthChartData data;
  final ValueChanged<DateTime> onOpenDay;

  @override
  State<MonthHeatmapCard> createState() => _MonthHeatmapCardState();
}

class _MonthHeatmapCardState extends State<MonthHeatmapCard> {
  static const double _cellHeight = 38;
  static const double _cellGap = 6;

  int? _selectedDayIndex;
  _MonthHeatFilter? _filter;

  int get _rowCount =>
      ((widget.data.leadingEmptyCells + widget.data.days.length) + 6) ~/ 7;

  void _handleTap(Offset localPosition, double totalWidth) {
    if (totalWidth <= 0) return;
    final cellWidth = (totalWidth - _cellGap * 6) / 7;
    if (cellWidth <= 0) return;
    final col = (localPosition.dx / (cellWidth + _cellGap)).floor().clamp(0, 6);
    final row = (localPosition.dy / (_cellHeight + _cellGap)).floor();
    if (row < 0 || row >= _rowCount) return;
    final slotIndex = row * 7 + col;
    final dayIdx = slotIndex - widget.data.leadingEmptyCells;
    if (dayIdx < 0 || dayIdx >= widget.data.days.length) return;
    setState(() {
      _filter = null;
      _selectedDayIndex = _selectedDayIndex == dayIdx ? null : dayIdx;
    });
  }

  void _toggleFilter(_MonthHeatFilter filter) {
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
    final gridHeight = _rowCount * _cellHeight + (_rowCount - 1) * _cellGap;

    final busiestDesc = data.busiestDay == null
        ? 'No planned tasks.'
        : 'Busiest day ${weekdayShortName(data.busiestDay!.weekday)} '
              '${data.busiestDay!.date.day} '
              '${monthShortName(data.busiestDay!.date.month)} with '
              '${formatDurationLower(data.busiestDay!.budget.plannedMin)} '
              'planned.';
    final summary =
        'Monthly calendar heatmap for '
        '${monthFullName(data.range.start.month)} ${data.range.start.year}: '
        'average ${formatDurationLower(data.avgPlannedMin)} planned per day. '
        '$busiestDesc';

    final brandHue = theme.isDark ? colors.textBrand : colors.surfaceBrand;
    final emptyCellColor = chartsTrackColor(theme);

    return ChartsCard(
      key: const Key('charts_month_heatmap_card'),
      title: 'Planned hours per day',
      subtitle: 'darker = busier',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Center(
                    child: Text(
                      weekdayInitial((data.firstWeekday - 1 + col) % 7 + 1),
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) =>
                    _handleTap(details.localPosition, constraints.maxWidth),
                child: RepaintBoundary(
                  child: SizedBox(
                    width: double.infinity,
                    height: gridHeight,
                    child: CustomPaint(
                      painter: _MonthHeatmapPainter(
                        leadingEmptyCells: data.leadingEmptyCells,
                        days: data.days,
                        brandHue: brandHue,
                        emptyCellColor: emptyCellColor,
                        todayBorderColor: colors.borderInvert,
                        selectedBorderColor: colors.surfaceBrand,
                        darkText: colors.textDefault,
                        lightText: colors.textOnBrand,
                        isDark: theme.isDark,
                        selectedDayIndex: _selectedDayIndex,
                        filter: _filter,
                        cellHeight: _cellHeight,
                        cellGap: _cellGap,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              ChartsLegendChip(
                key: const Key('charts_month_heat_legend_light'),
                swatchColor: brandHue.withValues(alpha: 0.25),
                label: 'Lighter days',
                selected: _filter == _MonthHeatFilter.light,
                dimmed: _filter == _MonthHeatFilter.busy,
                onTap: () => _toggleFilter(_MonthHeatFilter.light),
              ),
              ChartsLegendChip(
                key: const Key('charts_month_heat_legend_busy'),
                swatchColor: brandHue,
                label: 'Busier days',
                selected: _filter == _MonthHeatFilter.busy,
                dimmed: _filter == _MonthHeatFilter.light,
                onTap: () => _toggleFilter(_MonthHeatFilter.busy),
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
                      '${formatDurationLower(d.budget.plannedMin)} planned '
                      '(${formatDurationLower(d.budget.availableMin)} free)',
                  actionLabel: 'View day',
                  onAction: () => widget.onOpenDay(d.date),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthHeatmapPainter extends CustomPainter {
  const _MonthHeatmapPainter({
    required this.leadingEmptyCells,
    required this.days,
    required this.brandHue,
    required this.emptyCellColor,
    required this.todayBorderColor,
    required this.selectedBorderColor,
    required this.darkText,
    required this.lightText,
    required this.isDark,
    required this.selectedDayIndex,
    required this.filter,
    required this.cellHeight,
    required this.cellGap,
  });

  final int leadingEmptyCells;
  final List<ChartDaySummary> days;
  final Color brandHue;
  final Color emptyCellColor;
  final Color todayBorderColor;
  final Color selectedBorderColor;
  final Color darkText;
  final Color lightText;
  final bool isDark;
  final int? selectedDayIndex;
  final _MonthHeatFilter? filter;
  final double cellHeight;
  final double cellGap;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || size.width <= 0) return;
    final cellWidth = (size.width - cellGap * 6) / 7;
    if (cellWidth <= 0) return;

    const radius = Radius.circular(PlanBPrimitives.border8);
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final todayBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = todayBorderColor;
    final selectedBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = selectedBorderColor;

    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final slot = leadingEmptyCells + i;
      final row = slot ~/ 7;
      final col = slot % 7;

      final left = col * (cellWidth + cellGap);
      final top = row * (cellHeight + cellGap);
      final rect = Rect.fromLTWH(left, top, cellWidth, cellHeight);
      final rrect = RRect.fromRectAndRadius(rect, radius);

      final fraction = day.plannedFraction;
      final isBusy = fraction >= 0.5;
      final dimmed =
          (filter == _MonthHeatFilter.busy && !isBusy) ||
          (filter == _MonthHeatFilter.light && (isBusy || fraction == 0));

      final Color cellColor;
      final Color labelColor;
      if (fraction <= 0) {
        cellColor = emptyCellColor.withValues(alpha: dimmed ? 0.35 : 1.0);
        labelColor = darkText.withValues(alpha: dimmed ? 0.4 : 0.75);
      } else {
        final alpha = (0.14 + fraction * 0.84).clamp(0.14, 0.98);
        cellColor = brandHue.withValues(alpha: dimmed ? alpha * 0.25 : alpha);
        labelColor = (isDark || alpha >= 0.55)
            ? lightText.withValues(alpha: dimmed ? 0.45 : 1.0)
            : darkText.withValues(alpha: dimmed ? 0.45 : 1.0);
      }

      fillPaint.color = cellColor;
      canvas.drawRRect(rrect, fillPaint);

      if (day.isToday) {
        canvas.drawRRect(rrect.deflate(1), todayBorderPaint);
      } else if (selectedDayIndex == i) {
        canvas.drawRRect(rrect.deflate(1), selectedBorderPaint);
      }

      textPainter
        ..text = TextSpan(
          text: '${day.date.day}',
          style: PlanBTypography.captionsSmBold.copyWith(
            fontSize: PlanBPrimitives.size3,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        )
        ..layout(maxWidth: cellWidth);

      textPainter.paint(
        canvas,
        Offset(
          left + (cellWidth - textPainter.width) / 2,
          top + (cellHeight - textPainter.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MonthHeatmapPainter oldDelegate) =>
      oldDelegate.leadingEmptyCells != leadingEmptyCells ||
      oldDelegate.days != days ||
      oldDelegate.brandHue != brandHue ||
      oldDelegate.emptyCellColor != emptyCellColor ||
      oldDelegate.todayBorderColor != todayBorderColor ||
      oldDelegate.selectedBorderColor != selectedBorderColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.selectedDayIndex != selectedDayIndex ||
      oldDelegate.filter != filter;
}
