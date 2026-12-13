import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Paints PlanB's diagonal hatched fill representing "Available" time.
///
/// Reused by duration strips, donut arcs, and timeline blocks. Callers with
/// custom canvas shapes (such as donut arcs) can use [paintHatchedPath]
/// directly.
class HatchedFillPainter extends CustomPainter {
  const HatchedFillPainter({
    required this.baseColor,
    required this.hatchColor,
    this.borderRadius = BorderRadius.zero,
    this.stripeSpacing = PlanBPrimitives.spacing2,
    this.stripeWidth = PlanBPrimitives.border2,
    this.angleRadians = -math.pi / 4,
  });

  final Color baseColor;
  final Color hatchColor;
  final BorderRadius borderRadius;
  final double stripeSpacing;
  final double stripeWidth;
  final double angleRadians;

  /// Paints the diagonal hatched fill clipped to [path] inside [bounds].
  static void paintHatchedPath({
    required Canvas canvas,
    required Path path,
    required Rect bounds,
    required Color baseColor,
    required Color hatchColor,
    double stripeSpacing = PlanBPrimitives.spacing2,
    double stripeWidth = PlanBPrimitives.border2,
    double angleRadians = -math.pi / 4,
  }) {
    if (bounds.isEmpty || stripeSpacing <= 0) return;

    canvas
      ..save()
      ..clipPath(path);

    final fillPaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.fill;
    canvas.drawRect(bounds, fillPaint);

    final linePaint = Paint()
      ..color = hatchColor
      ..strokeWidth = stripeWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    final diagonal = math.sqrt(
      bounds.width * bounds.width + bounds.height * bounds.height,
    );
    final center = bounds.center;

    canvas
      ..translate(center.dx, center.dy)
      ..rotate(angleRadians);

    final half = diagonal / 2 + stripeSpacing;
    for (var x = -half; x <= half; x += stripeSpacing) {
      canvas.drawLine(Offset(x, -half), Offset(x, half), linePaint);
    }

    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final path = Path()..addRRect(borderRadius.toRRect(rect));
    paintHatchedPath(
      canvas: canvas,
      path: path,
      bounds: rect,
      baseColor: baseColor,
      hatchColor: hatchColor,
      stripeSpacing: stripeSpacing,
      stripeWidth: stripeWidth,
      angleRadians: angleRadians,
    );
  }

  @override
  bool shouldRepaint(covariant HatchedFillPainter oldDelegate) {
    return oldDelegate.baseColor != baseColor ||
        oldDelegate.hatchColor != hatchColor ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.stripeSpacing != stripeSpacing ||
        oldDelegate.stripeWidth != stripeWidth ||
        oldDelegate.angleRadians != angleRadians;
  }
}

/// Convenience widget rendering a themed hatched "Available" time surface.
class HatchedFill extends StatelessWidget {
  const HatchedFill({
    super.key,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.stripeSpacing = PlanBPrimitives.spacing2,
    this.stripeWidth = PlanBPrimitives.border2,
    this.child,
  });

  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final double stripeSpacing;
  final double stripeWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        size: Size(width ?? double.infinity, height ?? double.infinity),
        painter: HatchedFillPainter(
          baseColor: colors.semanticAvailableBase,
          hatchColor: colors.semanticAvailableHatch,
          borderRadius: borderRadius,
          stripeSpacing: stripeSpacing,
          stripeWidth: stripeWidth,
        ),
        child: child,
      ),
    );
  }
}
