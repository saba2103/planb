import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

/// Thin 24-hour mini timeline bar coloured by each timed task's label colour,
/// with faded `countsTomorrow` blocks and a vertical "now" marker, matching
/// Figma Molecules/Day Strip.
class HomeMiniTimeline extends StatelessWidget {
  const HomeMiniTimeline({
    required this.segments,
    this.nowMinuteOfDay,
    super.key,
  });

  final List<HomeTimelineSegment> segments;
  final int? nowMinuteOfDay;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Semantics(
      label: '24-hour mini timeline',
      child: RepaintBoundary(
        child: SizedBox(
          key: const Key('home_mini_timeline'),
          width: double.infinity,
          height: PlanBPrimitives.size7,
          child: CustomPaint(
            painter: _HomeMiniTimelinePainter(
              segments: segments,
              nowMinuteOfDay: nowMinuteOfDay,
              brightness: theme.brightness,
              trackColor: colors.borderTertiaryLight,
              nowMarkerColor: colors.textDefault,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeMiniTimelinePainter extends CustomPainter {
  const _HomeMiniTimelinePainter({
    required this.segments,
    required this.nowMinuteOfDay,
    required this.brightness,
    required this.trackColor,
    required this.nowMarkerColor,
  });

  final List<HomeTimelineSegment> segments;
  final int? nowMinuteOfDay;
  final Brightness brightness;
  final Color trackColor;
  final Color nowMarkerColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    const barHeight = PlanBPrimitives.size1;
    const cornerRadius = Radius.circular(PlanBPrimitives.border4);
    final barTop = (size.height - barHeight) / 2;

    final trackRect = Rect.fromLTWH(0, barTop, size.width, barHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, cornerRadius),
      Paint()..color = trackColor,
    );

    final segmentPaint = Paint()..style = PaintingStyle.fill;
    for (final segment in segments) {
      final left = (segment.startMinute / minutesPerDay) * size.width;
      final right = (segment.endMinute / minutesPerDay) * size.width;
      final width = (right - left).clamp(PlanBPrimitives.border4, size.width);
      final baseColor = LabelColour.resolveOrNoLabel(
        segment.labelColourKey,
        brightness,
      );
      segmentPaint.color = segment.isCountsTomorrow
          ? baseColor.withValues(alpha: 0.35)
          : baseColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, barTop, width, barHeight),
          cornerRadius,
        ),
        segmentPaint,
      );
    }

    final nowMin = nowMinuteOfDay;
    if (nowMin == null) return;

    const markerWidth = PlanBPrimitives.border4;
    final clampedX = ((nowMin / minutesPerDay) * size.width).clamp(
      markerWidth / 2,
      size.width - markerWidth / 2,
    );
    final markerRect = Rect.fromCenter(
      center: Offset(clampedX, size.height / 2),
      width: markerWidth,
      height: size.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        markerRect,
        const Radius.circular(PlanBPrimitives.border100),
      ),
      Paint()..color = nowMarkerColor,
    );
  }

  @override
  bool shouldRepaint(covariant _HomeMiniTimelinePainter oldDelegate) {
    return oldDelegate.nowMinuteOfDay != nowMinuteOfDay ||
        oldDelegate.brightness != brightness ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.nowMarkerColor != nowMarkerColor ||
        !_sameSegments(oldDelegate.segments, segments);
  }

  bool _sameSegments(List<HomeTimelineSegment> a, List<HomeTimelineSegment> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
