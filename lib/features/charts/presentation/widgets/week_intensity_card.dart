import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// R6 `"Week intensity"` heatmap (Figma `2199:78768`): rows are 3-hour blocks
/// with midnight at the top, columns are days, and one layer (Fixed, Flexible
/// or Free) shows at a time.
class WeekIntensityCard extends StatefulWidget {
  const WeekIntensityCard({required this.data, super.key});

  final WeekIntensityData data;

  @override
  State<WeekIntensityCard> createState() => _WeekIntensityCardState();
}

class _WeekIntensityCardState extends State<WeekIntensityCard> {
  IntensityLayer _layer = IntensityLayer.flexible;
  (int, int)? _cell;

  static const double _cellHeight = 16;
  static const double _rowGap = 4;
  static const double _colGap = 6;

  static String _layerName(IntensityLayer l) => switch (l) {
    IntensityLayer.fixed => 'Fixed',
    IntensityLayer.flexible => 'Flexible',
    IntensityLayer.free => 'Free',
  };

  String _dayTotalText(WeekIntensityData data, int col) {
    final day = weekdayShortName(data.dates[col].weekday);
    return '$day ${formatDurationLower(data.dayTotal(_layer, col))}';
  }

  String _cellText(WeekIntensityData data, (int, int) cell) {
    const block = WeekIntensityData.blockMin;
    final (row, col) = cell;
    final minutes = (data.value(_layer, row, col) * block).round();
    return '${weekdayShortName(data.dates[col].weekday)} · '
        '${formatTimeRange(row * block, (row + 1) * block)} · '
        '${formatDurationLower(minutes)} ${_layerName(_layer)}';
  }

  void _onTap(Offset pos, double width) {
    final cols = widget.data.dates.length;
    final cellWidth = (width - _colGap * (cols - 1)) / cols;
    final col = (pos.dx / (cellWidth + _colGap)).floor();
    final row = (pos.dy / (_cellHeight + _rowGap)).floor();
    const rows = WeekIntensityData.rowCount;
    if (col < 0 || col >= cols || row < 0 || row >= rows) return;
    setState(() => _cell = _cell == (row, col) ? null : (row, col));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;
    final layerColor = switch (_layer) {
      IntensityLayer.fixed => colors.semanticFixed,
      IntensityLayer.flexible => colors.semanticFlexible,
      IntensityLayer.free => colors.colorsGreen,
    };
    final insight = data.insightFor(_layer);
    final dayParts = [
      for (var c = 0; c < data.dates.length; c++) _dayTotalText(data, c),
    ].join(', ');
    final summary =
        'Week intensity, ${_layerName(_layer)} layer. $dayParts. $insight';

    const gridHeight =
        _cellHeight * WeekIntensityData.rowCount +
        _rowGap * (WeekIntensityData.rowCount - 1);

    final cell = _cell;
    return ChartsCard(
      key: const Key('charts_week_intensity_card'),
      title: 'Week intensity',
      subtitle: 'one layer at a time',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing1,
            children: [
              for (final l in IntensityLayer.values)
                PlanBChipSm(
                  key: Key('charts_intensity_${l.name}'),
                  label: _layerName(l),
                  selected: _layer == l,
                  onTap: () => setState(() {
                    _layer = l;
                    _cell = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                key: const Key('charts_week_intensity_grid'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _onTap(d.localPosition, width),
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size(width, gridHeight),
                    painter: _IntensityPainter(
                      data: data,
                      layer: _layer,
                      layerColor: layerColor,
                      emptyColor: chartsTrackColor(theme),
                      selected: cell,
                      selectedBorder: colors.textDefault,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var c = 0; c < data.dates.length; c++) ...[
                  if (c > 0) const SizedBox(width: _colGap),
                  Expanded(
                    child: Text(
                      weekdayInitial(data.dates[c].weekday),
                      textAlign: TextAlign.center,
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (cell != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(
              key: const Key('charts_week_intensity_readout'),
              text: _cellText(data, cell),
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing3),
          Text(
            'Rows are 3-hour blocks, midnight at the top. $insight',
            key: const Key('charts_week_intensity_insight'),
            style: PlanBTypography.captionsSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _IntensityPainter extends CustomPainter {
  _IntensityPainter({
    required this.data,
    required this.layer,
    required this.layerColor,
    required this.emptyColor,
    required this.selected,
    required this.selectedBorder,
  });

  final WeekIntensityData data;
  final IntensityLayer layer;
  final Color layerColor;
  final Color emptyColor;
  final (int, int)? selected;
  final Color selectedBorder;

  @override
  void paint(Canvas canvas, Size size) {
    const rowGap = _WeekIntensityCardState._rowGap;
    const colGap = _WeekIntensityCardState._colGap;
    const cellHeight = _WeekIntensityCardState._cellHeight;
    final cols = data.dates.length;
    final cellWidth = (size.width - colGap * (cols - 1)) / cols;
    final paint = Paint();
    for (var row = 0; row < WeekIntensityData.rowCount; row++) {
      for (var col = 0; col < cols; col++) {
        final v = data.value(layer, row, col);
        paint.color = v <= 0
            ? emptyColor
            : layerColor.withValues(alpha: 0.25 + 0.75 * v.clamp(0.0, 1.0));
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            col * (cellWidth + colGap),
            row * (cellHeight + rowGap),
            cellWidth,
            cellHeight,
          ),
          const Radius.circular(PlanBPrimitives.border6),
        );
        canvas.drawRRect(rect, paint);
        if (selected == (row, col)) {
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = selectedBorder,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_IntensityPainter old) =>
      !identical(old.data, data) ||
      old.layer != layer ||
      old.layerColor != layerColor ||
      old.emptyColor != emptyColor ||
      old.selected != selected;
}
