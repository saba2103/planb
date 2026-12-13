import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Crisp monochrome Google "G" mark used inside the "Continue with Google" CTA
/// (replaces Figma's unswapped Stop Circle placeholder icon).
class GoogleMarkIcon extends StatelessWidget {
  const GoogleMarkIcon({
    required this.color,
    super.key,
    this.size = PlanBPrimitives.size9,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleMarkPainter(color: color),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.16;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Open "G" arc spanning ~300 degrees from top-right counter-clockwise.
    canvas.drawArc(rect, -math.pi * 0.22, -math.pi * 1.66, false, paint);

    // Horizontal bar of the "G".
    final barY = center.dy;
    canvas.drawLine(
      Offset(center.dx, barY),
      Offset(center.dx + radius, barY),
      paint,
    );
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp Apple silhouette icon matching Figma Auth-iOS (`2178:70746`).
class AppleMarkIcon extends StatelessWidget {
  const AppleMarkIcon({
    required this.color,
    super.key,
    this.size = PlanBPrimitives.size9,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _AppleMarkPainter(color: color),
    );
  }
}

class _AppleMarkPainter extends CustomPainter {
  const _AppleMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final sx = size.width / 24;
    final sy = size.height / 24;
    final canvasScaled = canvas
      ..save()
      ..scale(sx, sy);

    // Leaf
    final leaf = Path()
      ..moveTo(15.2, 2.2)
      ..cubicTo(15.4, 3.8, 14.3, 5.4, 12.6, 5.6)
      ..cubicTo(12.3, 4, 13.5, 2.4, 15.2, 2.2)
      ..close();
    canvasScaled.drawPath(leaf, paint);

    // Apple body
    final body = Path()
      ..moveTo(18.6, 12.5)
      ..cubicTo(18.6, 10.3, 20.4, 9.2, 20.5, 9.1)
      ..cubicTo(19.4, 7.5, 17.8, 7.3, 17.2, 7.3)
      ..cubicTo(15.8, 7.1, 14.4, 8.1, 13.7, 8.1)
      ..cubicTo(13, 8.1, 11.9, 7.3, 10.7, 7.3)
      ..cubicTo(9.1, 7.3, 7.7, 8.2, 6.9, 9.6)
      ..cubicTo(5.3, 12.4, 6.5, 16.6, 8, 18.8)
      ..cubicTo(8.8, 19.9, 9.7, 21.1, 10.9, 21.1)
      ..cubicTo(12, 21, 12.5, 20.3, 13.8, 20.3)
      ..cubicTo(15.2, 20.3, 15.6, 21.1, 16.8, 21)
      ..cubicTo(18, 21, 18.8, 19.9, 19.5, 18.8)
      ..cubicTo(20.4, 17.5, 20.8, 16.2, 20.8, 16.1)
      ..cubicTo(20.8, 16.1, 18.6, 15.2, 18.6, 12.5)
      ..close();
    canvasScaled
      ..drawPath(body, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(_AppleMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Visual card for each Auth carousel slide matching Figma's 150x190 rounded
/// placeholder (`2157:50969`) with subtle PlanB 24-hour geometry.
// PRODUCT-QUESTION: Confirm final illustration artwork / app icon assets for
// the three Auth carousel cards (currently placeholder grey boxes in Figma).
class AuthCarouselArtwork extends StatelessWidget {
  const AuthCarouselArtwork({required this.slideIndex, super.key});

  final int slideIndex;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final accent = switch (slideIndex) {
      0 => colors.surfaceBrand,
      1 => colors.semanticFlexible,
      _ => colors.sectionTodo,
    };
    final icon = switch (slideIndex) {
      0 => Icons.timelapse_rounded,
      1 => Icons.swap_horiz_rounded,
      _ => Icons.auto_awesome_mosaic_rounded,
    };

    return Container(
      width: 150,
      height: 190,
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBPrimitives.spacing7),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: PlanBPrimitives.size14, color: accent),
        ),
      ),
    );
  }
}
