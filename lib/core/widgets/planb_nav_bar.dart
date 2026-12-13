import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_avatar.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Canonical 5 navigation tabs in the order settled in `docs/decisions.md`.
enum PlanBNavTab {
  home(
    route: '/home',
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  calendar(
    route: '/calendar',
    label: 'Calendar',
    icon: Icons.calendar_today_outlined,
    selectedIcon: Icons.calendar_today_rounded,
  ),
  charts(
    route: '/charts',
    label: 'Charts',
    icon: Icons.bar_chart_rounded,
    selectedIcon: Icons.bar_chart_rounded,
  ),
  todo(
    route: '/todo',
    label: 'Todo',
    icon: Icons.check_box_outlined,
    selectedIcon: Icons.check_box_rounded,
  ),
  taskDump(
    route: '/dump',
    label: 'Task Dump',
    icon: Icons.schedule_outlined,
    selectedIcon: Icons.schedule_rounded,
  );

  PlanBNavTab({
    required this.route,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Phone bottom navigation bar (`< 600 px`) matching Figma Navigation/Navbar:
/// - 5 icon-only tabs with semantic labels for screen readers.
/// - Centre Charts tab is always a filled Brand Blue rounded square (never the
///   flagged full-blue-bar variant).
/// - Selected tab gets a smooth Brand Blue curved bump at the bottom edge.
class PlanBBottomNavBar extends StatelessWidget {
  const PlanBBottomNavBar({
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(top: BorderSide(color: colors.borderDefault)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: PlanBMetrics.layoutBottomNavbarHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBMetrics.navbarPaddingX,
            ),
            child: Row(
              children: [
                for (var i = 0; i < PlanBNavTab.values.length; i++)
                  Expanded(
                    child: _BottomNavItem(
                      tab: PlanBNavTab.values[i],
                      isSelected: i == currentIndex,
                      isCenterCharts:
                          PlanBNavTab.values[i] == PlanBNavTab.charts,
                      onTap: () => onSelect(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.tab,
    required this.isSelected,
    required this.isCenterCharts,
    required this.onTap,
  });

  final PlanBNavTab tab;
  final bool isSelected;
  final bool isCenterCharts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final iconWidget = isCenterCharts
        ? Container(
            width: PlanBPrimitives.size16,
            height: PlanBPrimitives.size16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceBrand,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
            ),
            child: Icon(
              tab.icon,
              size: PlanBPrimitives.size10,
              color: colors.iconOnBrand,
            ),
          )
        : Icon(
            isSelected ? tab.selectedIcon : tab.icon,
            size: PlanBPrimitives.size10,
            color: isSelected ? colors.surfaceBrand : colors.iconDefault,
          );

    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      child: Tooltip(
        message: tab.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          child: SizedBox(
            height: PlanBMetrics.layoutBottomNavbarHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                iconWidget,
                if (isSelected)
                  Positioned(
                    bottom: 0,
                    child: CustomPaint(
                      size: const Size(
                        PlanBPrimitives.size15,
                        PlanBPrimitives.size1,
                      ),
                      painter: _SelectedBumpPainter(color: colors.surfaceBrand),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedBumpPainter extends CustomPainter {
  const _SelectedBumpPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      ..moveTo(0, size.height)
      ..cubicTo(
        size.width * 0.25,
        size.height,
        size.width * 0.34,
        0,
        size.width * 0.5,
        0,
      )
      ..cubicTo(
        size.width * 0.66,
        0,
        size.width * 0.75,
        size.height,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SelectedBumpPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Tablet navigation rail (`600..1024 px`) matching Figma Responsive/Tablet
/// (`2184:75151`).
///
/// PRODUCT-QUESTION: Tablet/Desktop Figma frames show 6 items ordered
/// Home, Calendar, Todo, Task Dump, Charts, Settings, while `docs/decisions.md`
/// sets the 5 shell tabs as Home · Calendar · Charts · Todo · Task Dump.
/// P01 follows `docs/decisions.md` for the 5 tabs; confirm if Tablet/Desktop
/// should reorder Charts after Task Dump and add a Settings item in P09b.
class PlanBNavRail extends StatelessWidget {
  const PlanBNavRail({
    required this.currentIndex,
    required this.onSelect,
    super.key,
    this.onNewTask,
    this.onAvatarTap,
    this.avatarInitials = 'S',
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback? onNewTask;
  final VoidCallback? onAvatarTap;
  final String avatarInitials;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      width: PlanBMetrics.layoutNavRailWidth,
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(right: BorderSide(color: colors.borderDefault)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing6,
          ),
          child: Column(
            children: [
              Text(
                'P/B',
                style: PlanBTypography.h6.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              Semantics(
                button: true,
                label: 'New Task',
                child: Tooltip(
                  message: 'New Task',
                  child: InkWell(
                    onTap: onNewTask,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border10,
                    ),
                    child: Container(
                      width: PlanBPrimitives.size16,
                      height: PlanBPrimitives.size16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.surfaceBrand,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border10,
                        ),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: PlanBPrimitives.size10,
                        color: colors.iconOnBrand,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              Container(
                width: PlanBPrimitives.size14,
                height: PlanBPrimitives.border2,
                color: colors.borderDefault,
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < PlanBNavTab.values.length; i++) ...[
                        _RailNavItem(
                          tab: PlanBNavTab.values[i],
                          isSelected: i == currentIndex,
                          onTap: () => onSelect(i),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing2),
                      ],
                    ],
                  ),
                ),
              ),
              PlanBAvatar(initials: avatarInitials, onTap: onAvatarTap),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailNavItem extends StatelessWidget {
  const _RailNavItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final PlanBNavTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final fgColor = isSelected ? colors.textBrand : colors.textSecondary;
    final iconColor = isSelected ? colors.textBrand : colors.iconDefault;
    final bgColor = isSelected ? colors.surfaceBrandTint : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        child: Container(
          width: PlanBPrimitives.size19,
          constraints: const BoxConstraints(minHeight: PlanBPrimitives.size17),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing1,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? tab.selectedIcon : tab.icon,
                size: PlanBPrimitives.size9,
                color: iconColor,
              ),
              const SizedBox(height: PlanBPrimitives.spacing1),
              Text(
                tab.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    (isSelected
                            ? PlanBTypography.captionsSmBold
                            : PlanBTypography.captionsSmMedium)
                        .copyWith(color: fgColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Desktop side navigation (`> 1024 px`) matching Figma Responsive/Desktop
/// (`2185:75171`).
class PlanBSideNav extends StatelessWidget {
  const PlanBSideNav({
    required this.currentIndex,
    required this.onSelect,
    super.key,
    this.onNewTask,
    this.onProfileTap,
    this.userName = 'Saba',
    this.accountSubtitle = 'Google account',
    this.avatarInitials = 'S',
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback? onNewTask;
  final VoidCallback? onProfileTap;
  final String userName;
  final String accountSubtitle;
  final String avatarInitials;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      width: PlanBMetrics.layoutSideNavWidth,
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(right: BorderSide(color: colors.borderDefault)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing5,
            vertical: PlanBPrimitives.spacing7,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: PlanBPrimitives.spacing2,
                  right: PlanBPrimitives.spacing2,
                  bottom: PlanBPrimitives.spacing5,
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: PlanBPrimitives.spacing2,
                  runSpacing: PlanBPrimitives.spacing1,
                  children: [
                    Text(
                      'Plan B',
                      style: PlanBTypography.h5.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: PlanBPrimitives.spacing2,
                        vertical: PlanBPrimitives.spacing1,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceTertiaryLight,
                        borderRadius: BorderRadius.circular(
                          PlanBMetrics.chipBorderRadius,
                        ),
                      ),
                      child: Text(
                        'Plan backwards',
                        style: PlanBTypography.captionsSmMedium.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              PlanBButton(
                label: 'New Task',
                leadingIcon: Icons.add_rounded,
                expand: true,
                compact: true,
                onPressed: onNewTask,
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < PlanBNavTab.values.length; i++) ...[
                        _SideNavItem(
                          tab: PlanBNavTab.values[i],
                          isSelected: i == currentIndex,
                          onTap: () => onSelect(i),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing1),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              // Static countdown card placeholder (live ticker in P05a).
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                decoration: BoxDecoration(
                  color: PlanBPrimitives.primaryNeutral950,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Hours left today',
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: PlanBPrimitives.primaryNeutral300,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing1),
                    Text(
                      '24.00000',
                      style: PlanBTypography.h5.copyWith(
                        color: PlanBPrimitives.primaryNeutral0,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing1),
                    Text(
                      'Live countdown in Home',
                      style: PlanBTypography.captionsSmRegular.copyWith(
                        color: PlanBPrimitives.primaryNeutral300,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing2,
                    vertical: PlanBPrimitives.spacing2,
                  ),
                  child: Row(
                    children: [
                      PlanBAvatar(
                        initials: avatarInitials,
                        size: PlanBPrimitives.size13,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              userName,
                              style: PlanBTypography.bodyBold.copyWith(
                                color: colors.textDefault,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              accountSubtitle,
                              style: PlanBTypography.captionsSmRegular.copyWith(
                                color: colors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.more_vert_rounded,
                        size: PlanBPrimitives.size8,
                        color: colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final PlanBNavTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final fgColor = isSelected ? colors.textBrand : colors.textDefault;
    final bgColor = isSelected ? colors.surfaceBrandTint : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing3,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? tab.selectedIcon : tab.icon,
                size: PlanBPrimitives.size9,
                color: fgColor,
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (isSelected
                              ? PlanBTypography.bodyBold
                              : PlanBTypography.bodyMedium)
                          .copyWith(color: fgColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
