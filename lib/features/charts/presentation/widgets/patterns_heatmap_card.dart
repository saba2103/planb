import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

enum _PatternsFilter { busy, light }

/// Patterns `"When your day is planned"` (`hour × weekday`) 6×7 heatmap +
/// `"Insights"` card matching Figma `Charts-Patterns` (`2176:70608`).
class PatternsSection extends StatefulWidget {
  const PatternsSection({required this.patterns, super.key});

  final PatternsData patterns;

  @override
  State<PatternsSection> createState() => _PatternsSectionState();
}

class _PatternsSectionState extends State<PatternsSection> {
  static const double _rowHeight = 26;
  static const double _cellGap = 4;
  static const double _labelWidth = 28;

  (int, int)? _selectedCell; // (rowIndex, colIndex)
  _PatternsFilter? _filter;

  void _handleTap(Offset localPosition, double totalWidth) {
    final gridWidth = totalWidth - _labelWidth - _cellGap;
    if (gridWidth <= 0) return;
    final dx = localPosition.dx - _labelWidth - _cellGap;
    if (dx < 0) return;
    final cellWidth = (gridWidth - _cellGap * 6) / 7;
    if (cellWidth <= 0) return;

    final col = (dx / (cellWidth + _cellGap)).floor().clamp(0, 6);
    final row = (localPosition.dy / (_rowHeight + _cellGap)).floor();
    if (row < 0 || row >= widget.patterns.rows.length) return;

    final next = (row, col);
    setState(() {
      _filter = null;
      _selectedCell = _selectedCell == next ? null : next;
    });
  }

  void _toggleFilter(_PatternsFilter filter) {
    setState(() {
      _selectedCell = null;
      _filter = _filter == filter ? null : filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final patterns = widget.patterns;
    final brandHue = theme.isDark ? colors.textBrand : colors.surfaceBrand;
    final emptyColor = chartsTrackColor(theme);

    const rowCount = 6;
    const gridHeight = rowCount * _rowHeight + (rowCount - 1) * _cellGap;

    final insightSummary = patterns.insights
        .map((i) => '${i.title}. ${i.subtitle}')
        .join(' ');
    final columnWeekdays = <int>[
      for (final cell in patterns.rows.first) cell.weekday,
    ];
    final heatmapSummary =
        'When your day is planned by hour and weekday across '
        '${weekdayFullName(columnWeekdays.first)} through '
        '${weekdayFullName(columnWeekdays.last)} from 6 AM to midnight. '
        '$insightSummary';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ChartsCard(
          key: const Key('charts_patterns_heatmap_card'),
          title: 'When your day is planned',
          subtitle: 'hour \u00D7 weekday',
          semanticsSummary: heatmapSummary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: _labelWidth + _cellGap),
                  for (final weekday in columnWeekdays)
                    Expanded(
                      child: Center(
                        child: Text(
                          weekdayInitial(weekday),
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
                          painter: _PatternsHeatmapPainter(
                            rows: patterns.rows,
                            brandHue: brandHue,
                            emptyColor: emptyColor,
                            labelColor: colors.textSecondary,
                            selectedBorderColor: colors.borderInvert,
                            selectedCell: _selectedCell,
                            filter: _filter,
                            rowHeight: _rowHeight,
                            cellGap: _cellGap,
                            labelWidth: _labelWidth,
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
                    key: const Key('charts_patterns_legend_light'),
                    swatchColor: brandHue.withValues(alpha: 0.25),
                    label: 'More open',
                    selected: _filter == _PatternsFilter.light,
                    dimmed: _filter == _PatternsFilter.busy,
                    onTap: () => _toggleFilter(_PatternsFilter.light),
                  ),
                  ChartsLegendChip(
                    key: const Key('charts_patterns_legend_busy'),
                    swatchColor: brandHue,
                    label: 'Heavier planned',
                    selected: _filter == _PatternsFilter.busy,
                    dimmed: _filter == _PatternsFilter.light,
                    onTap: () => _toggleFilter(_PatternsFilter.busy),
                  ),
                ],
              ),
              if (_selectedCell != null) ...[
                const SizedBox(height: PlanBPrimitives.spacing2),
                Builder(
                  builder: (context) {
                    final cell =
                        patterns.rows[_selectedCell!.$1][_selectedCell!.$2];
                    final window =
                        PatternTimeWindow.standard[_selectedCell!.$1];
                    return ChartsSelectionReadout(
                      text:
                          '${weekdayShortName(cell.weekday)} '
                          '${window.rangeLabel}: '
                          '${cell.busyPercent}% planned on average',
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        ChartsInsightsCard(
          key: const Key('charts_patterns_insights_card'),
          insights: patterns.insights,
        ),
      ],
    );
  }
}

/// Shared `"Insights"` card listing calm, calculated [PatternInsight]s.
class ChartsInsightsCard extends StatelessWidget {
  const ChartsInsightsCard({required this.insights, super.key});

  final List<PatternInsight> insights;

  @override
  Widget build(BuildContext context) {
    final summary = insights.map((i) => '${i.title}. ${i.subtitle}').join(' ');
    return ChartsCard(
      title: 'Insights',
      semanticsSummary: 'Time-use insights. $summary',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < insights.length; i++) ...[
            _InsightRow(insight: insights[i]),
            if (i < insights.length - 1)
              const SizedBox(height: PlanBPrimitives.spacing3),
          ],
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.insight});

  final PatternInsight insight;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final iconData = switch (insight.kind) {
      PatternInsightKind.flexibleRhythm => Icons.auto_awesome_rounded,
      PatternInsightKind.freeWindow => Icons.schedule_rounded,
      PatternInsightKind.dumpCleared => Icons.check_rounded,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing2),
          decoration: BoxDecoration(
            color: colors.surfaceBrandTint,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8 + 2),
          ),
          child: Icon(
            iconData,
            size: PlanBPrimitives.size8,
            color: colors.textBrand,
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                insight.title,
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textDefault,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                insight.subtitle,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PatternsHeatmapPainter extends CustomPainter {
  const _PatternsHeatmapPainter({
    required this.rows,
    required this.brandHue,
    required this.emptyColor,
    required this.labelColor,
    required this.selectedBorderColor,
    required this.selectedCell,
    required this.filter,
    required this.rowHeight,
    required this.cellGap,
    required this.labelWidth,
  });

  final List<List<PatternCell>> rows;
  final Color brandHue;
  final Color emptyColor;
  final Color labelColor;
  final Color selectedBorderColor;
  final (int, int)? selectedCell;
  final _PatternsFilter? filter;
  final double rowHeight;
  final double cellGap;
  final double labelWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty || size.width <= 0) return;
    final gridLeft = labelWidth + cellGap;
    final gridWidth = size.width - gridLeft;
    if (gridWidth <= 0) return;
    final cellWidth = (gridWidth - cellGap * 6) / 7;
    if (cellWidth <= 0) return;

    const radius = Radius.circular(PlanBPrimitives.border6 + 1);
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = selectedBorderColor;

    final textPainter = TextPainter(
      textAlign: TextAlign.left,
      textDirection: TextDirection.ltr,
    );

    for (var r = 0; r < rows.length; r++) {
      final top = r * (rowHeight + cellGap);
      final window = PatternTimeWindow.standard[r];

      textPainter
        ..text = TextSpan(
          text: window.shortLabel,
          style: PlanBTypography.captionsSmMedium.copyWith(color: labelColor),
        )
        ..layout(maxWidth: labelWidth);
      textPainter.paint(
        canvas,
        Offset(0, top + (rowHeight - textPainter.height) / 2),
      );

      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final cell = row[c];
        final left = gridLeft + c * (cellWidth + cellGap);
        final rect = Rect.fromLTWH(left, top, cellWidth, rowHeight);
        final rrect = RRect.fromRectAndRadius(rect, radius);

        final f = cell.averageBusyFraction;
        final isHeavy = f >= 0.5;
        final dimmed =
            (filter == _PatternsFilter.busy && !isHeavy) ||
            (filter == _PatternsFilter.light && isHeavy);

        if (f <= 0) {
          fillPaint.color = emptyColor.withValues(alpha: dimmed ? 0.35 : 1.0);
        } else {
          final alpha = (0.14 + f * 0.86).clamp(0.14, 1.0);
          fillPaint.color = brandHue.withValues(
            alpha: dimmed ? alpha * 0.25 : alpha,
          );
        }
        canvas.drawRRect(rrect, fillPaint);

        if (selectedCell != null &&
            selectedCell!.$1 == r &&
            selectedCell!.$2 == c) {
          canvas.drawRRect(rrect.deflate(1), borderPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternsHeatmapPainter oldDelegate) =>
      oldDelegate.rows != rows ||
      oldDelegate.brandHue != brandHue ||
      oldDelegate.emptyColor != emptyColor ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.selectedBorderColor != selectedBorderColor ||
      oldDelegate.selectedCell != selectedCell ||
      oldDelegate.filter != filter;
}
