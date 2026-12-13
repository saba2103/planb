import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

/// 24-hour mini timeline bar inside Task Detail matching Figma `2157:50561`:
/// all timed tasks of the day appear as colour-outlined segments while the
/// currently focused task is solid-filled.
class TaskDetailMiniTimeline extends StatelessWidget {
  const TaskDetailMiniTimeline({
    required this.segments,
    required this.selectedTaskId,
    this.onSegmentTap,
    super.key,
  });

  final List<HomeTimelineSegment> segments;
  final String selectedTaskId;
  final ValueChanged<DayTask>? onSegmentTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final ownSegments = segments
        .where((s) => !s.isCountsTomorrow)
        .toList(growable: false);

    return Semantics(
      label: 'Day timeline position',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onSegmentTap == null || width <= 0
                ? null
                : (details) {
                    final minute =
                        (details.localPosition.dx / width) * minutesPerDay;
                    for (var i = ownSegments.length - 1; i >= 0; i--) {
                      final seg = ownSegments[i];
                      if (minute >= seg.startMinute &&
                          minute <= seg.endMinute) {
                        onSegmentTap!(seg.task);
                        return;
                      }
                    }
                  },
            child: SizedBox(
              key: const Key('task_detail_mini_timeline'),
              width: double.infinity,
              height: PlanBPrimitives.size7,
              child: CustomPaint(
                painter: _TaskDetailMiniTimelinePainter(
                  segments: ownSegments,
                  selectedTaskId: selectedTaskId,
                  brightness: theme.brightness,
                  trackColor: colors.borderDefault,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TaskDetailMiniTimelinePainter extends CustomPainter {
  const _TaskDetailMiniTimelinePainter({
    required this.segments,
    required this.selectedTaskId,
    required this.brightness,
    required this.trackColor,
  });

  final List<HomeTimelineSegment> segments;
  final String selectedTaskId;
  final Brightness brightness;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    const barHeight = PlanBPrimitives.size1;
    const cornerRadius = Radius.circular(PlanBPrimitives.border4);
    final barTop = (size.height - barHeight) / 2;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, barTop, size.width, barHeight),
        cornerRadius,
      ),
      Paint()..color = trackColor.withValues(alpha: 0.45),
    );

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlanBPrimitives.border2;

    HomeTimelineSegment? selectedSegment;

    for (final segment in segments) {
      if (segment.task.id == selectedTaskId) {
        selectedSegment = segment;
        continue;
      }
      final left = (segment.startMinute / minutesPerDay) * size.width;
      final right = (segment.endMinute / minutesPerDay) * size.width;
      final width = (right - left).clamp(PlanBPrimitives.border6, size.width);
      final rect = Rect.fromLTWH(left, barTop, width, barHeight).deflate(0.5);
      strokePaint.color = LabelColour.resolveOrNoLabel(
        segment.labelColourKey,
        brightness,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, cornerRadius),
        strokePaint,
      );
    }

    if (selectedSegment != null) {
      final left = (selectedSegment.startMinute / minutesPerDay) * size.width;
      final right = (selectedSegment.endMinute / minutesPerDay) * size.width;
      final width = (right - left).clamp(PlanBPrimitives.border6, size.width);
      fillPaint.color = LabelColour.resolveOrNoLabel(
        selectedSegment.labelColourKey,
        brightness,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, barTop, width, barHeight),
          cornerRadius,
        ),
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TaskDetailMiniTimelinePainter oldDelegate) {
    return oldDelegate.selectedTaskId != selectedTaskId ||
        oldDelegate.brightness != brightness ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.segments.length != segments.length;
  }
}
