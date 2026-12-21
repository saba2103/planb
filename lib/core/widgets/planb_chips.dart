import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Compact pill chip matching Figma Molecules/Chip-sm (Default & Selected).
class PlanBChipSm extends StatelessWidget {
  const PlanBChipSm({
    required this.label,
    super.key,
    this.selected = false,
    this.onTap,
    this.leadingIcon,
    this.selectedColor,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? leadingIcon;

  /// Fill used when [selected] (white text on top). Defaults to the inverted
  /// surface.
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final selectedFill = selectedColor ?? colors.surfaceInvert;
    final bgColor = selected ? selectedFill : colors.surfaceDefault;
    final fgColor = selected
        ? (selectedColor == null ? colors.textInvert : colors.textOnBrand)
        : colors.textDefault;
    final borderColor = selected ? selectedFill : colors.borderInvert;

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBMetrics.chipSmBorderRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBMetrics.chipSmPaddingX,
                vertical: PlanBMetrics.chipSmPaddingY,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(
                  PlanBMetrics.chipSmBorderRadius,
                ),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: PlanBPrimitives.size6,
                      color: fgColor,
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1),
                  ],
                  Text(
                    label,
                    style: PlanBTypography.captionsMedium.copyWith(
                      color: fgColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual tone variants matching Figma Molecules/Filter Chip.
enum PlanBFilterChipTone { neutral, wip, overdue, brand, inverted }

/// Filter pill chip matching Figma Molecules/Filter Chip.
class PlanBFilterChip extends StatelessWidget {
  const PlanBFilterChip({
    required this.label,
    super.key,
    this.tone = PlanBFilterChipTone.neutral,
    this.selected = false,
    this.onTap,
    this.leadingIcon,
  });

  final String label;
  final PlanBFilterChipTone tone;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final effectiveTone = selected && tone == PlanBFilterChipTone.neutral
        ? PlanBFilterChipTone.inverted
        : tone;

    final (bgColor, fgColor, borderColor) = switch (effectiveTone) {
      PlanBFilterChipTone.neutral => (
        colors.surfaceDefault,
        colors.textDefault,
        colors.borderInvert,
      ),
      PlanBFilterChipTone.wip => (
        colors.surfaceWarning,
        PlanBPrimitives.primaryNeutral1000,
        colors.surfaceWarning,
      ),
      PlanBFilterChipTone.overdue => (
        colors.surfaceError,
        colors.textOnBrand,
        colors.surfaceError,
      ),
      PlanBFilterChipTone.brand => (
        colors.surfaceBrand,
        colors.textOnBrand,
        colors.surfaceBrand,
      ),
      PlanBFilterChipTone.inverted => (
        colors.surfaceInvert,
        colors.textInvert,
        colors.surfaceInvert,
      ),
    };

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBMetrics.chipBorderRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBMetrics.chipPaddingX,
                vertical: PlanBMetrics.chipPaddingY,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(
                  PlanBMetrics.chipBorderRadius,
                ),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: PlanBPrimitives.size6,
                      color: fgColor,
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1),
                  ],
                  Text(
                    label,
                    style: PlanBTypography.captionsMedium.copyWith(
                      color: fgColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
