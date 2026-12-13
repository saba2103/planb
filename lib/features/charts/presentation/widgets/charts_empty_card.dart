import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// Empty state card matching Figma `Charts-Empty` (`2176:70822`):
/// 140×140 neutral donut ring (`0h planned`), `"No tasks planned yet"`,
/// calm subtitle, and `+ New Task` CTA.
class ChartsEmptyCard extends StatelessWidget {
  const ChartsEmptyCard({required this.onCreateTask, super.key});

  final VoidCallback onCreateTask;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final cardSurface = theme.isDark
        ? colors.surfaceTertiaryLight
        : colors.surfaceDefault;
    final cardBorder = theme.isDark
        ? colors.borderDefault
        : colors.borderTertiaryLight;
    final ringColor = chartsAvailableBarColor(theme);

    return Semantics(
      container: true,
      label:
          'No tasks planned yet. 0 hours planned. Add a few tasks and your '
          'charts will start to fill in.',
      child: Container(
        key: const Key('charts_empty_card'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing6,
          vertical: PlanBPrimitives.spacing10,
        ),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: CustomPaint(
                painter: _EmptyRingPainter(
                  ringColor: ringColor,
                  strokeWidth: PlanBPrimitives.size7,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '0h',
                        style: PlanBTypography.h5.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      Text(
                        'planned',
                        style: PlanBTypography.captionsSmMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            Text(
              'No tasks planned yet',
              textAlign: TextAlign.center,
              style: PlanBTypography.displayBold.copyWith(
                color: colors.textDefault,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Add a few tasks and your charts will start to fill in.',
              textAlign: TextAlign.center,
              style: PlanBTypography.paragraphSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PlanBButton(
              key: const Key('charts_empty_new_task_button'),
              label: 'New Task',
              leadingIcon: Icons.add_rounded,
              onPressed: onCreateTask,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRingPainter extends CustomPainter {
  const _EmptyRingPainter({required this.ringColor, required this.strokeWidth});

  final Color ringColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _EmptyRingPainter oldDelegate) =>
      oldDelegate.ringColor != ringColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
