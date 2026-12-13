import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/core/widgets/hatched_fill.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';

/// Interactive "TODAY" 24-hour donut chart matching Figma Molecules/Pie Chart
/// and Pie-Data (`2157:48267`, `2157:48296`).
class HomeDonutChart extends StatelessWidget {
  const HomeDonutChart({
    required this.snapshot,
    required this.selection,
    required this.nowMinuteOfDay,
    required this.onCenterTap,
    required this.onTaskArcTap,
    required this.onFreeArcTap,
    super.key,
    this.onDumpCountTap,
  });

  /// Outer ring diameter matching Figma's 240x240 Home-Pie.
  static const double ringDiameter = PlanBPrimitives.size22 * 2;
  static const double ringThickness = PlanBPrimitives.size10;
  static const double outerRadius = ringDiameter / 2;
  static const double innerRadius = outerRadius - ringThickness;
  static const double canvasWidth = ringDiameter + PlanBPrimitives.spacing17;
  static const double canvasHeight = ringDiameter + PlanBPrimitives.spacing13;

  final HomeDaySnapshot snapshot;
  final HomeDonutSelection selection;
  final int nowMinuteOfDay;
  final VoidCallback onCenterTap;
  final ValueChanged<DayTask> onTaskArcTap;
  final ValueChanged<FreeSlot> onFreeArcTap;
  final VoidCallback? onDumpCountTap;

  void _handleTapUp(TapUpDetails details) {
    const center = Offset(canvasWidth / 2, canvasHeight / 2);
    final dx = details.localPosition.dx - center.dx;
    final dy = details.localPosition.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);

    if (dist < innerRadius) {
      onCenterTap();
      return;
    }

    if (dist <= outerRadius + PlanBPrimitives.spacing4) {
      var theta = math.atan2(dy, dx) + math.pi / 2;
      if (theta < 0) theta += 2 * math.pi;
      final minute = (theta / (2 * math.pi)) * minutesPerDay;
      final hit = snapshot.hitTestRingMinute(minute);
      switch (hit) {
        case HomeDonutTaskSelection(:final task):
          onTaskArcTap(task);
        case HomeDonutFreeSlotSelection(:final slot):
          onFreeArcTap(slot);
        case HomeDonutSummarySelection() || null:
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final activeSelection = snapshot.normalizeSelection(selection);
    final centerData = snapshot.donutCenterData(activeSelection);

    final nowAngle =
        -math.pi / 2 + (nowMinuteOfDay / minutesPerDay) * 2 * math.pi;
    final chipLabel = _formatClockChip(nowMinuteOfDay);

    // Position the time pill cleanly outside the needle tip, clamped inside
    // the canvas so it never clips at any time of day.
    const chipWidthEstimate = 66.0;
    const chipHeightEstimate = 24.0;
    final cosA = math.cos(nowAngle);
    final sinA = math.sin(nowAngle);
    final radialClearance =
        outerRadius +
        PlanBPrimitives.spacing3 +
        (chipWidthEstimate / 2) * cosA.abs() * 0.72 +
        (chipHeightEstimate / 2) * sinA.abs() * 0.72;
    final rawChipX = canvasWidth / 2 + cosA * radialClearance;
    final rawChipY = canvasHeight / 2 + sinA * radialClearance;
    final chipLeft = (rawChipX - chipWidthEstimate / 2).clamp(
      0.0,
      canvasWidth - chipWidthEstimate,
    );
    final chipTop = (rawChipY - chipHeightEstimate / 2).clamp(
      0.0,
      canvasHeight - chipHeightEstimate,
    );

    final titleColor = _resolveAccentColor(centerData, theme);

    final unplacedSuffix = centerData.unplacedLabel != null
        ? ' ${centerData.unplacedLabel}.'
        : '';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TodaySectionDivider(colors: colors),
        const SizedBox(height: PlanBPrimitives.spacing6),
        Semantics(
          button: true,
          label:
              'Today donut: ${centerData.title}, '
              '${formatDurationLower(centerData.durationMin)}, '
              '${centerData.subtitle}.$unplacedSuffix '
              'Tap centre to switch summary view.',
          child: GestureDetector(
            key: const Key('home_donut_gesture'),
            behavior: HitTestBehavior.opaque,
            onTapUp: _handleTapUp,
            child: SizedBox(
              width: canvasWidth,
              height: canvasHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      key: const Key('home_donut_painter'),
                      size: const Size(canvasWidth, canvasHeight),
                      painter: _HomeDonutPainter(
                        snapshot: snapshot,
                        selection: activeSelection,
                        nowAngle: nowAngle,
                        brightness: theme.brightness,
                        availableBase: colors.semanticAvailableBase,
                        availableHatch: colors.semanticAvailableHatch,
                        needleColor: colors.textDefault,
                        freeSlotHighlightColor: colors.colorsGreen,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: innerRadius * 2 - PlanBPrimitives.spacing8,
                    child: _DonutCenterReadout(
                      centerData: centerData,
                      titleColor: titleColor,
                      onDumpCountTap: onDumpCountTap,
                    ),
                  ),
                  Positioned(
                    left: chipLeft,
                    top: chipTop,
                    child: IgnorePointer(
                      child: Container(
                        key: const Key('home_donut_time_chip'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing2,
                          vertical: PlanBPrimitives.spacing1,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceInvert,
                          borderRadius: BorderRadius.circular(
                            PlanBPrimitives.border11,
                          ),
                        ),
                        child: Text(
                          chipLabel,
                          style: PlanBTypography.captionsSmMedium.copyWith(
                            color: colors.textInvert,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _resolveAccentColor(HomeDonutCenterData data, PlanBTheme theme) {
    final colors = theme.colors;
    return switch (data.accent) {
      HomeDonutAccent.planned => colors.colorsBlue,
      HomeDonutAccent.available => colors.colorsGreen,
      HomeDonutAccent.fixed => colors.semanticFixed,
      HomeDonutAccent.flexible => colors.semanticFlexible,
      HomeDonutAccent.label => () {
        final key = data.labelColourKey;
        if (key == null || key == LabelColour.light.key) {
          return colors.textDefault;
        }
        return LabelColour.resolveOrNoLabel(key, theme.brightness);
      }(),
    };
  }

  static String _formatClockChip(int minuteOfDay) {
    final normalized = minuteOfDay % minutesPerDay;
    final hour24 = normalized ~/ minutesPerHour;
    final mins = normalized % minutesPerHour;
    final period = hour24 < 12 ? 'AM' : 'PM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final paddedMins = mins.toString().padLeft(2, '0');
    return '$hour12:$paddedMins $period';
  }
}

class _TodaySectionDivider extends StatelessWidget {
  const _TodaySectionDivider({required this.colors});

  final PlanBColorTokens colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: PlanBPrimitives.border2,
            color: colors.borderTertiaryLight,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing4,
          ),
          child: Text(
            'TODAY',
            style: PlanBTypography.displayMedium.copyWith(
              color: colors.textDefault,
              letterSpacing: PlanBPrimitives.spacing2,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: PlanBPrimitives.border2,
            color: colors.borderTertiaryLight,
          ),
        ),
      ],
    );
  }
}

class _DonutCenterReadout extends StatelessWidget {
  const _DonutCenterReadout({
    required this.centerData,
    required this.titleColor,
    this.onDumpCountTap,
  });

  final HomeDonutCenterData centerData;
  final Color titleColor;
  final VoidCallback? onDumpCountTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final hours = centerData.durationMin ~/ minutesPerHour;
    final mins = centerData.durationMin % minutesPerHour;

    final durationSpans = <InlineSpan>[];
    if (centerData.durationMin <= 0) {
      durationSpans.addAll([
        TextSpan(
          text: '0',
          style: PlanBTypography.h3.copyWith(color: colors.textDefault),
        ),
        TextSpan(
          text: 'h',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]);
    } else {
      if (hours > 0) {
        durationSpans.addAll([
          TextSpan(
            text: '$hours',
            style: PlanBTypography.h3.copyWith(color: colors.textDefault),
          ),
          TextSpan(
            text: mins > 0 ? 'h ' : 'h',
            style: PlanBTypography.h5.copyWith(
              color: colors.textDefault,
              fontWeight: FontWeight.w600,
            ),
          ),
        ]);
      }
      if (mins > 0) {
        durationSpans.addAll([
          TextSpan(
            text: '$mins',
            style: PlanBTypography.h3.copyWith(color: colors.textDefault),
          ),
          TextSpan(
            text: 'm',
            style: PlanBTypography.h5.copyWith(
              color: colors.textDefault,
              fontWeight: FontWeight.w600,
            ),
          ),
        ]);
      }
    }

    final subtitleStyle = centerData.isSubtitleEmphasized
        ? PlanBTypography.bodySemiBold.copyWith(color: colors.colorsBlue)
        : PlanBTypography.bodyMedium.copyWith(color: colors.textDefault);

    final subtitleWidget = Text(
      centerData.subtitle,
      key: const Key('home_donut_subtitle'),
      style: subtitleStyle,
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            centerData.title,
            key: const Key('home_donut_title'),
            style: PlanBTypography.displayBold.copyWith(color: titleColor),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(children: durationSpans),
            key: const Key('home_donut_duration'),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: centerData.isSubtitleEmphasized && onDumpCountTap != null
              ? GestureDetector(onTap: onDumpCountTap, child: subtitleWidget)
              : subtitleWidget,
        ),
        if (centerData.unplacedLabel != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              centerData.unplacedLabel!,
              key: const Key('home_donut_unplaced'),
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textBrand,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
        ],
      ],
    );
  }
}

class _HomeDonutPainter extends CustomPainter {
  const _HomeDonutPainter({
    required this.snapshot,
    required this.selection,
    required this.nowAngle,
    required this.brightness,
    required this.availableBase,
    required this.availableHatch,
    required this.needleColor,
    required this.freeSlotHighlightColor,
  });

  final HomeDaySnapshot snapshot;
  final HomeDonutSelection selection;
  final double nowAngle;
  final Brightness brightness;
  final Color availableBase;
  final Color availableHatch;
  final Color needleColor;
  final Color freeSlotHighlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const outerR = HomeDonutChart.outerRadius;
    const innerR = HomeDonutChart.innerRadius;

    final outerRect = Rect.fromCircle(center: center, radius: outerR);
    final innerRect = Rect.fromCircle(center: center, radius: innerR);

    final ringPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(outerRect)
      ..addOval(innerRect);

    // 1. Hatched Available background across the full 24h ring.
    HatchedFillPainter.paintHatchedPath(
      canvas: canvas,
      path: ringPath,
      bounds: outerRect,
      baseColor: availableBase,
      hatchColor: availableHatch,
    );

    // 2. Task arcs clipped cleanly to the ring.
    canvas
      ..save()
      ..clipPath(ringPath);

    final arcPaint = Paint()..style = PaintingStyle.fill;
    for (final segment in snapshot.timelineSegments) {
      final startAngle =
          -math.pi / 2 + (segment.startMinute / minutesPerDay) * 2 * math.pi;
      final sweepAngle = (segment.spanMinutes / minutesPerDay) * 2 * math.pi;

      final baseColor = LabelColour.resolveOrNoLabel(
        segment.labelColourKey,
        brightness,
      );
      if (segment.isCountsTomorrow) {
        arcPaint.color = baseColor.withValues(alpha: 0.32);
      } else if (snapshot.isSegmentHighlighted(segment, selection)) {
        arcPaint.color = baseColor;
      } else {
        arcPaint.color = baseColor.withValues(alpha: 0.30);
      }

      if (segment.spanMinutes >= minutesPerDay) {
        canvas.drawCircle(center, outerR, arcPaint);
      } else {
        final wedge = Path()
          ..moveTo(center.dx, center.dy)
          ..arcTo(outerRect, startAngle, sweepAngle, false)
          ..close();
        canvas.drawPath(wedge, arcPaint);
      }
    }

    // 3. Highlight tapped free arc when inspecting a free slot.
    if (selection case HomeDonutFreeSlotSelection(:final slot)) {
      final startAngle =
          -math.pi / 2 + (slot.startMinute / minutesPerDay) * 2 * math.pi;
      final sweepAngle = (slot.durationMin / minutesPerDay) * 2 * math.pi;
      const midRadius = (outerR + innerR) / 2;
      final highlightPaint = Paint()
        ..color = freeSlotHighlightColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerR - innerR;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: midRadius),
        startAngle,
        sweepAngle,
        false,
        highlightPaint,
      );
    }

    canvas.restore();

    // 4. Current-time needle crossing the ring.
    final needleStart = Offset(
      center.dx + math.cos(nowAngle) * (innerR - PlanBPrimitives.spacing2),
      center.dy + math.sin(nowAngle) * (innerR - PlanBPrimitives.spacing2),
    );
    final needleEnd = Offset(
      center.dx + math.cos(nowAngle) * (outerR + PlanBPrimitives.spacing2),
      center.dy + math.sin(nowAngle) * (outerR + PlanBPrimitives.spacing2),
    );
    canvas.drawLine(
      needleStart,
      needleEnd,
      Paint()
        ..color = needleColor
        ..strokeWidth = PlanBPrimitives.border4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HomeDonutPainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.selection != selection ||
        oldDelegate.nowAngle != nowAngle ||
        oldDelegate.brightness != brightness ||
        oldDelegate.availableBase != availableBase ||
        oldDelegate.availableHatch != availableHatch ||
        oldDelegate.needleColor != needleColor ||
        oldDelegate.freeSlotHighlightColor != freeSlotHighlightColor;
  }
}
