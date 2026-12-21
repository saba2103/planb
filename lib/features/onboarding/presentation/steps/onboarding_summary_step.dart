import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/domain/research_note.dart';
import 'package:planb/features/onboarding/presentation/widgets/why_this_works.dart';

/// Step 9 of 9 — head start: the routine just entered shown as time already
/// planned, backed by P04's `DayBudget`, matching the R5 frame
/// `Revamp/Onboarding-Headstart` (`2195:78876`).
class OnboardingSummaryStep extends StatelessWidget {
  const OnboardingSummaryStep({required this.summary, super.key});

  final OnboardingSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final weekday = summary.weekdayBudget;
    final copy = headStartCopy(summary);

    final fixedText = formatDurationLower(weekday.fixedMin);
    final flexibleText = formatDurationLower(weekday.flexibleMin);
    final availableText = formatDurationLower(weekday.availableMin);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.title,
          key: const Key('onboarding_head_start_title'),
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          copy.subtitle,
          key: const Key('onboarding_head_start_subtitle'),
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: colors.borderTertiaryLight),
          ),
          child: Column(
            children: [
              Semantics(
                label: weekday.isOverBudget
                    ? 'Routine exceeds 24 hours by '
                          '${formatDurationLower(weekday.overByMin)}'
                    : '$availableText available after routine',
                child: SizedBox(
                  width: PlanBPrimitives.spacing22,
                  height: PlanBPrimitives.spacing22,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        key: const Key('onboarding_summary_donut'),
                        size: const Size(
                          PlanBPrimitives.spacing22,
                          PlanBPrimitives.spacing22,
                        ),
                        painter: _OnboardingSummaryDonutPainter(
                          segments: summary.weekdaySegments,
                          availableMin: weekday.availableMin,
                          brightness: theme.brightness,
                          availableColor: colors.semanticAvailableHatch,
                          gapColor: colors.surfaceDefault,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(PlanBPrimitives.spacing7),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              weekday.isOverBudget ? 'Over by' : 'Available',
                              style: PlanBTypography.captionsMedium.copyWith(
                                color: weekday.isOverBudget
                                    ? colors.textError
                                    : colors.colorsGreen,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing1),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                weekday.isOverBudget
                                    ? formatDurationLower(weekday.overByMin)
                                    : availableText,
                                key: const Key(
                                  'onboarding_summary_center_duration',
                                ),
                                style: PlanBTypography.h5.copyWith(
                                  color: colors.textDefault,
                                ),
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing1),
                            Text(
                              'after routine',
                              style: PlanBTypography.captionsSmMedium.copyWith(
                                color: colors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              _BreakdownRow(
                swatchColor: colors.semanticFixed,
                label: 'Fixed routine',
                value: fixedText,
                valueKey: const Key('onboarding_summary_fixed_value'),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              _BreakdownRow(
                swatchColor: colors.semanticFlexible,
                label: 'Flexible',
                value: flexibleText,
                valueKey: const Key('onboarding_summary_flexible_value'),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              _BreakdownRow(
                swatchColor: colors.textSecondary,
                label: 'Available',
                value: availableText,
                valueKey: const Key('onboarding_summary_available_value'),
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Text(
          copy.weekendLine,
          key: const Key('onboarding_summary_weekend_caption'),
          style: PlanBTypography.paragraphSmMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        const WhyThisWorksLink(
          note: ResearchNote.headStart,
          label: 'Why we show this',
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.swatchColor,
    required this.label,
    required this.value,
    this.valueKey,
  });

  final Color swatchColor;
  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      children: [
        Container(
          width: PlanBPrimitives.size2,
          height: PlanBPrimitives.size2,
          decoration: BoxDecoration(
            color: swatchColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Expanded(
          child: Text(
            label,
            style: PlanBTypography.bodyMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ),
        Text(
          value,
          key: valueKey,
          style: PlanBTypography.bodyBold.copyWith(color: colors.textDefault),
        ),
      ],
    );
  }
}

class _OnboardingSummaryDonutPainter extends CustomPainter {
  const _OnboardingSummaryDonutPainter({
    required this.segments,
    required this.availableMin,
    required this.brightness,
    required this.availableColor,
    required this.gapColor,
  });

  final List<OnboardingDonutSegment> segments;
  final int availableMin;
  final Brightness brightness;
  final Color availableColor;
  final Color gapColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = PlanBPrimitives.size9;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.shortestSide - strokeWidth) / 2,
    );

    final slices = <({int minutes, Color color})>[
      for (final segment in segments)
        if (segment.durationMin > 0)
          (
            minutes: segment.durationMin,
            color: LabelColour.resolveOrNoLabel(segment.colourKey, brightness),
          ),
      if (availableMin > 0) (minutes: availableMin, color: availableColor),
    ];

    final totalMinutes = slices.fold<int>(0, (sum, s) => sum + s.minutes);
    final denominator = math.max(minutesPerDay, totalMinutes);
    if (slices.isEmpty || denominator <= 0) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = availableColor;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, paint);
      return;
    }

    const gapRadians = 0.03;
    var cursor = -math.pi / 2;
    for (final slice in slices) {
      final rawSweep = (slice.minutes / denominator) * math.pi * 2;
      final effectiveGap = slices.length > 1 ? gapRadians : 0.0;
      final sweep = math.max(0.01, rawSweep - effectiveGap);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = slice.color;
      canvas.drawArc(rect, cursor + effectiveGap / 2, sweep, false, paint);
      cursor += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _OnboardingSummaryDonutPainter oldDelegate) {
    return oldDelegate.availableMin != availableMin ||
        oldDelegate.brightness != brightness ||
        oldDelegate.availableColor != availableColor ||
        oldDelegate.gapColor != gapColor ||
        oldDelegate.segments.length != segments.length;
  }
}
