import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// R6 Day `"Your 24 hours"` radial (Figma `2199:78701`): one ring of task
/// slices coloured by label with midnight at the top, an inner ring for time
/// passed today, and "still ahead" in the centre. Tap a slice for details.
class DayRadialCard extends StatefulWidget {
  const DayRadialCard({required this.data, super.key});

  final DayRadialData data;

  @override
  State<DayRadialCard> createState() => _DayRadialCardState();
}

class _DayRadialCardState extends State<DayRadialCard> {
  RadialSlice? _selected;

  static const double _maxDiameter = 260;

  @override
  void didUpdateWidget(DayRadialCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data)) _selected = null;
  }

  void _onTap(Offset local, double size) {
    final centre = Offset(size / 2, size / 2);
    final d = local - centre;
    final radius = d.distance;
    final geometry = _RadialGeometry(size);
    if (radius < geometry.innerRadius - geometry.innerStroke ||
        radius > geometry.outerRadius + geometry.outerStroke) {
      setState(() => _selected = null);
      return;
    }
    var angle = math.atan2(d.dy, d.dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    final minute = (angle / (2 * math.pi) * minutesPerDay).floor();
    final hit = widget.data.sliceAt(minute);
    setState(() => _selected = identical(hit, _selected) ? null : hit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final data = widget.data;

    final legend = <String, Color>{};
    for (final s in data.slices) {
      final name = s.task.label?.name ?? 'No label';
      legend.putIfAbsent(
        name,
        () => LabelColour.resolveOrNoLabel(
          s.task.label?.colourKey,
          theme.brightness,
        ),
      );
    }

    final centreValue = formatDecimalHours(data.centreMin);
    final centreCaption = data.isToday ? 'still ahead' : 'planned';
    final sliceSummary = data.slices
        .take(8)
        .map((s) => '${s.task.title} ${s.timeRangeLabel}')
        .join(', ');
    final summary =
        'Your 24 hours. $centreValue $centreCaption. '
        '${data.slices.isEmpty ? 'No timed tasks.' : '$sliceSummary.'} '
        '${formatDurationLower(data.freeMin)} free on the clock.';

    final selected = _selected;
    return ChartsCard(
      key: const Key('charts_day_radial_card'),
      title: 'Your 24 hours',
      subtitle: data.slices.isEmpty ? null : 'tap a slice',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final size = math.min(constraints.maxWidth, _maxDiameter);
              return Center(
                child: GestureDetector(
                  key: const Key('charts_day_radial'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _onTap(details.localPosition, size),
                  child: RepaintBoundary(
                    child: SizedBox.square(
                      dimension: size,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: Size.square(size),
                            painter: _RadialPainter(
                              data: data,
                              selected: selected,
                              brightness: theme.brightness,
                              trackColor: chartsTrackColor(theme),
                              passedColor: colors.surfaceBrand,
                              labelStyle: PlanBTypography.captionsSmMedium
                                  .copyWith(color: colors.textSecondary),
                            ),
                          ),
                          ExcludeSemantics(
                            child: FittedBox(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    centreValue,
                                    style: PlanBTypography.h5.copyWith(
                                      color: colors.textDefault,
                                    ),
                                  ),
                                  Text(
                                    centreCaption,
                                    style: PlanBTypography.captionsSmRegular
                                        .copyWith(color: colors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (selected != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            ChartsSelectionReadout(
              key: const Key('charts_day_radial_readout'),
              text:
                  '${selected.task.title} · ${selected.timeRangeLabel} · '
                  '${selected.task.label?.name ?? 'No label'}'
                  '${selected.countsTomorrow ? ' · counts tomorrow' : ''}',
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing3,
            runSpacing: PlanBPrimitives.spacing1,
            children: [
              for (final entry in legend.entries)
                _LegendDot(color: entry.value, label: entry.key),
              _LegendDot(color: chartsTrackColor(theme), label: 'Free'),
            ],
          ),
          if (data.isToday) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Blue inner ring = time passed today '
              '(${formatMinuteOfDay(data.nowMinute!)}).',
              style: PlanBTypography.captionsSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          if (data.untimedCount > 0) ...[
            const SizedBox(height: PlanBPrimitives.spacing1),
            Text(
              '+ ${data.untimedCount} Anytime '
              '${data.untimedCount == 1 ? 'task' : 'tasks'} '
              '(${formatDurationLower(data.untimedMin)}) not on the clock.',
              style: PlanBTypography.captionsSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: PlanBPrimitives.size1,
          height: PlanBPrimitives.size1,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing1),
        Text(
          label,
          style: PlanBTypography.captionsSmMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RadialGeometry {
  _RadialGeometry(double size)
    : outerStroke = size * 0.085,
      innerStroke = size * 0.03,
      outerRadius = size / 2 - size * 0.12,
      innerRadius = size / 2 - size * 0.12 - size * 0.12;

  final double outerStroke;
  final double innerStroke;
  final double outerRadius;
  final double innerRadius;
}

class _RadialPainter extends CustomPainter {
  _RadialPainter({
    required this.data,
    required this.selected,
    required this.brightness,
    required this.trackColor,
    required this.passedColor,
    required this.labelStyle,
  });

  final DayRadialData data;
  final RadialSlice? selected;
  final Brightness brightness;
  final Color trackColor;
  final Color passedColor;
  final TextStyle labelStyle;

  static double _angle(int minute) =>
      -math.pi / 2 + minute / minutesPerDay * 2 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final g = _RadialGeometry(size.width);
    final centre = size.center(Offset.zero);
    final outerRect = Rect.fromCircle(center: centre, radius: g.outerRadius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = g.outerStroke
      ..color = trackColor;
    canvas.drawCircle(centre, g.outerRadius, track);

    // Small visual gap between neighbouring slices.
    const gap = 0.012;
    for (final s in data.slices) {
      final start = _angle(s.startMinute);
      final sweep = _angle(s.endMinute) - start;
      final isSelected = identical(s, selected);
      final base = LabelColour.resolveOrNoLabel(
        s.task.label?.colourKey,
        brightness,
      );
      final dim = selected != null && !isSelected;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? g.outerStroke * 1.35 : g.outerStroke
        ..color = base.withValues(
          alpha: s.countsTomorrow ? 0.45 : (dim ? 0.4 : 1.0),
        );
      final drawSweep = sweep > gap * 2 ? sweep - gap : sweep;
      canvas.drawArc(outerRect, start + gap / 2, drawSweep, false, paint);
    }

    if (data.isToday) {
      final innerRect = Rect.fromCircle(center: centre, radius: g.innerRadius);
      canvas
        ..drawCircle(
          centre,
          g.innerRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.innerStroke
            ..color = trackColor,
        )
        ..drawArc(
          innerRect,
          -math.pi / 2,
          data.nowMinute! / minutesPerDay * 2 * math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.innerStroke
            ..strokeCap = StrokeCap.round
            ..color = passedColor,
        );
    }

    // Hour labels at 12a / 6a / 12p / 6p.
    const labels = <(String, int)>[
      ('12a', 0),
      ('6a', 360),
      ('12p', 720),
      ('6p', 1080),
    ];
    final labelRadius = g.outerRadius + g.outerStroke / 2 + size.width * 0.05;
    for (final (text, minute) in labels) {
      final a = _angle(minute);
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos =
          centre +
          Offset(math.cos(a), math.sin(a)) * labelRadius -
          Offset(tp.width / 2, tp.height / 2);
      tp.paint(canvas, pos);
    }
  }

  @override
  bool shouldRepaint(_RadialPainter old) =>
      !identical(old.data, data) ||
      !identical(old.selected, selected) ||
      old.brightness != brightness ||
      old.trackColor != trackColor;
}
