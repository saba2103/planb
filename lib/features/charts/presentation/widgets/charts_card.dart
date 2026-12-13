import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Shared card container used by every PlanB chart card, matching Figma's
/// 16 px rounded bordered surface in Light and Dark modes and exposing a
/// screen-reader summary via [semanticsSummary].
class ChartsCard extends StatelessWidget {
  const ChartsCard({
    required this.title,
    required this.child,
    super.key,
    this.subtitle,
    this.semanticsSummary,
  });

  final String title;
  final String? subtitle;
  final String? semanticsSummary;
  final Widget child;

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

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackHeader =
        textScale >= 1.5 && subtitle != null && subtitle!.isNotEmpty;

    return Semantics(
      container: true,
      label: semanticsSummary,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (stackHeader) ...[
              Text(
                title,
                style: PlanBTypography.displayBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: PlanBTypography.displayBold.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.end,
                      style: PlanBTypography.captionsMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            child,
          ],
        ),
      ),
    );
  }
}

/// Accessible tappable legend entry with a >= 44 px vertical tap target.
///
/// Used across all Charts cards so every chart has an interactive legend that
/// highlights or inspects its series.
class ChartsLegendChip extends StatelessWidget {
  const ChartsLegendChip({
    required this.swatchColor,
    required this.label,
    required this.onTap,
    super.key,
    this.valueText,
    this.selected = false,
    this.dimmed = false,
    this.swatchBorderColor,
  });

  final Color swatchColor;
  final String? valueText;
  final String label;
  final bool selected;
  final bool dimmed;
  final Color? swatchBorderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final semanticText = valueText == null ? label : '$valueText $label';

    return Semantics(
      button: true,
      selected: selected,
      label: semanticText,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              opacity: dimmed ? 0.45 : 1.0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing1,
                  vertical: PlanBPrimitives.spacing1,
                ),
                decoration: BoxDecoration(
                  color: selected ? colors.surfaceBrandTint : null,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: PlanBPrimitives.size2,
                      height: PlanBPrimitives.size2,
                      decoration: BoxDecoration(
                        color: swatchColor,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border4,
                        ),
                        border: swatchBorderColor == null
                            ? null
                            : Border.all(color: swatchBorderColor!),
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1 + 2),
                    if (valueText != null) ...[
                      Text(
                        valueText!,
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: colors.textDefault,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing1),
                    ],
                    Text(
                      label,
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: selected
                            ? colors.textDefault
                            : colors.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Subtle inline selection detail banner shown when a user taps a chart bar,
/// slice, heatmap cell, or legend item.
class ChartsSelectionReadout extends StatelessWidget {
  const ChartsSelectionReadout({
    required this.text,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing3,
        vertical: PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceBrandTint,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PlanBPrimitives.spacing2,
        runSpacing: PlanBPrimitives.spacing1,
        children: [
          Text(
            text,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
          if (actionLabel != null && onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border7),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing2,
                  vertical: PlanBPrimitives.spacing1,
                ),
                child: Text(
                  actionLabel!,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: colors.textBrand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Helper for chart bar / track neutral surfaces that stay crisp on both Light
/// white cards and Dark `#1A1A1A` cards.
Color chartsAvailableBarColor(PlanBTheme theme) {
  return theme.isDark ? theme.colors.surfaceDefault : theme.colors.colorsLight;
}

/// Helper for inner progress tracks / empty rings on chart cards.
Color chartsTrackColor(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.surfaceDefault
      : theme.colors.surfaceTertiaryLight;
}
