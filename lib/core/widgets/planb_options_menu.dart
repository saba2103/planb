import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Descriptor for a single action inside [PlanBOptionsMenu].
class PlanBOptionsMenuItem<T> {
  const PlanBOptionsMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.isDestructive = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool isDestructive;
}

/// Three-dot (`⋮`) options trigger + themed menu supporting normal and
/// destructive/error items matching Figma Atoms/Options Item.
class PlanBOptionsMenu<T> extends StatelessWidget {
  const PlanBOptionsMenu({
    required this.items,
    required this.onSelected,
    super.key,
    this.semanticLabel = 'More options',
    this.iconColor,
  });

  final List<PlanBOptionsMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final String semanticLabel;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: PopupMenuButton<T>(
        tooltip: semanticLabel,
        onSelected: onSelected,
        color: colors.surfaceDefault,
        surfaceTintColor: Colors.transparent,
        elevation: PlanBPrimitives.spacing1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBMetrics.optionsBorderRadius),
          side: BorderSide(color: colors.borderDefault),
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: PlanBPrimitives.size22),
        itemBuilder: (context) => [
          for (final item in items)
            PopupMenuItem<T>(
              value: item.value,
              height: PlanBMetrics.layoutMinTapTarget,
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBMetrics.optionsItemPaddingX,
                vertical: PlanBMetrics.optionsItemPaddingY,
              ),
              child: PlanBOptionsItemRow(
                label: item.label,
                icon: item.icon,
                isDestructive: item.isDestructive,
              ),
            ),
        ],
        child: SizedBox(
          width: PlanBMetrics.layoutMinTapTarget,
          height: PlanBMetrics.layoutMinTapTarget,
          child: Center(
            child: Icon(
              Icons.more_vert_rounded,
              size: PlanBPrimitives.size9,
              color: iconColor ?? colors.iconDefault,
            ),
          ),
        ),
      ),
    );
  }
}

/// Standalone styled row for [PlanBOptionsMenu] (also reusable in galleries
/// and bottom sheets).
class PlanBOptionsItemRow extends StatelessWidget {
  const PlanBOptionsItemRow({
    required this.label,
    super.key,
    this.icon,
    this.isDestructive = false,
    this.highlighted = false,
  });

  final String label;
  final IconData? icon;
  final bool isDestructive;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final fgColor = isDestructive ? colors.textError : colors.textDefault;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBMetrics.optionsItemPaddingX,
        vertical: PlanBMetrics.optionsItemPaddingY,
      ),
      decoration: BoxDecoration(
        color: highlighted ? colors.surfaceTertiaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(
          PlanBMetrics.optionsItemBorderRadius,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: PlanBPrimitives.size8, color: fgColor),
            const SizedBox(width: PlanBPrimitives.spacing2),
          ],
          Flexible(
            child: Text(
              label,
              style: PlanBTypography.bodyMedium.copyWith(color: fgColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
