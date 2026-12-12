import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Animated on/off pill toggle matching Figma Atoms/Toggle with a ≥ 44 px
/// accessible tap target.
class PlanBToggle extends StatelessWidget {
  const PlanBToggle({
    required this.value,
    required this.onChanged,
    super.key,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final isDisabled = onChanged == null;

    final trackColor = value
        ? colors.surfaceBrand
        : colors.surfaceTertiaryLight3;
    const thumbColor = PlanBPrimitives.primaryNeutral0;

    return Semantics(
      toggled: value,
      enabled: !isDisabled,
      label: semanticLabel ?? 'Toggle',
      child: MouseRegion(
        cursor: isDisabled
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isDisabled ? null : () => onChanged!(!value),
          child: SizedBox(
            width: PlanBMetrics.layoutMinTapTarget,
            height: PlanBMetrics.layoutMinTapTarget,
            child: Center(
              child: Opacity(
                opacity: isDisabled ? 0.45 : 1,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  width: PlanBPrimitives.size13,
                  height: PlanBPrimitives.size9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBMetrics.togglePaddingX,
                    vertical: PlanBMetrics.togglePaddingY,
                  ),
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.toggleBorderRadius,
                    ),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    alignment: value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: PlanBPrimitives.size7,
                      height: PlanBPrimitives.size7,
                      decoration: const BoxDecoration(
                        color: thumbColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
