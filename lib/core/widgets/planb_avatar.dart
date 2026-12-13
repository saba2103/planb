import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Circular user avatar used in TitleBar, NavRail, and SideNav.
class PlanBAvatar extends StatelessWidget {
  const PlanBAvatar({
    super.key,
    this.initials = 'P',
    this.size = PlanBPrimitives.size14,
    this.onTap,
    this.semanticLabel = 'Profile and settings',
    this.invertOnColorHeader = false,
  });

  final String initials;
  final double size;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool invertOnColorHeader;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final bgColor = invertOnColorHeader
        ? colors.textOnBrand.withValues(alpha: 0.22)
        : colors.surfaceBrand;
    final fgColor = colors.textOnBrand;

    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
      child: Text(
        initials.isEmpty ? 'P' : initials.characters.first.toUpperCase(),
        style: PlanBTypography.displayBold.copyWith(color: fgColor),
      ),
    );

    if (onTap == null) {
      return Semantics(label: semanticLabel, child: circle);
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: PlanBMetrics.layoutMinTapTarget,
          height: PlanBMetrics.layoutMinTapTarget,
          child: Center(child: circle),
        ),
      ),
    );
  }
}
