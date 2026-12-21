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
/// Keeps PlanB's canonical 5-tab order from `docs/decisions.md`
/// (`Home · Calendar · Charts · Todo · Task Dump`), followed by a `Settings`
/// navigation item matching the Figma Responsive rail.
class PlanBNavRail extends StatelessWidget {
  const PlanBNavRail({
    required this.currentIndex,
    required this.onSelect,
    super.key,
    this.isSettingsSelected = false,
    this.onSettingsTap,
    this.onNewTask,
    this.onAvatarTap,
    this.avatarInitials = 'S',
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool isSettingsSelected;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onNewTask;
  final VoidCallback? onAvatarTap;
  final String avatarInitials;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final isShort = viewportHeight < 520;

    return Container(
      width: PlanBMetrics.layoutNavRailWidth,
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(right: BorderSide(color: colors.borderDefault)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: isShort
                ? PlanBPrimitives.spacing2
                : PlanBPrimitives.spacing6,
          ),
          child: Column(
            children: [
              Text(
                'P/B',
                style: PlanBTypography.h6.copyWith(color: colors.textDefault),
              ),
              SizedBox(
                height: isShort
                    ? PlanBPrimitives.spacing2
                    : PlanBPrimitives.spacing3,
              ),
              Semantics(
                button: true,
                label: 'New Task',
                child: Tooltip(
                  message: 'New Task (N)',
                  child: Material(
                    color: colors.surfaceBrand,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border10,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onNewTask,
                      child: SizedBox(
                        width: isShort
                            ? PlanBPrimitives.size15
                            : PlanBPrimitives.size16,
                        height: isShort
                            ? PlanBPrimitives.size15
                            : PlanBPrimitives.size16,
                        child: Icon(
                          Icons.add_rounded,
                          size: PlanBPrimitives.size10,
                          color: colors.iconOnBrand,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: isShort
                    ? PlanBPrimitives.spacing2
                    : PlanBPrimitives.spacing3,
              ),
              Container(
                width: PlanBPrimitives.size14,
                height: PlanBPrimitives.border2,
                color: colors.borderDefault,
              ),
              SizedBox(
                height: isShort
                    ? PlanBPrimitives.spacing2
                    : PlanBPrimitives.spacing3,
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (var i = 0; i < PlanBNavTab.values.length; i++) ...[
                        _RailNavItem(
                          label: PlanBNavTab.values[i].label,
                          icon: PlanBNavTab.values[i].icon,
                          selectedIcon: PlanBNavTab.values[i].selectedIcon,
                          isSelected: !isSettingsSelected && i == currentIndex,
                          onTap: () => onSelect(i),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing2),
                      ],
                      if (onSettingsTap != null)
                        _RailNavItem(
                          key: const Key('nav_rail_settings'),
                          label: 'Settings',
                          icon: Icons.person_outline_rounded,
                          selectedIcon: Icons.person_rounded,
                          isSelected: isSettingsSelected,
                          onTap: onSettingsTap!,
                        ),
                    ],
                  ),
                ),
              ),
              if (!isShort) ...[
                const SizedBox(height: PlanBPrimitives.spacing2),
                PlanBAvatar(initials: avatarInitials, onTap: onAvatarTap),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RailNavItem extends StatelessWidget {
  const _RailNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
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
      label: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          child: Container(
            width: PlanBPrimitives.size19,
            constraints: const BoxConstraints(
              minHeight: PlanBPrimitives.size17,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing1,
              vertical: PlanBPrimitives.spacing2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isSelected ? selectedIcon : icon,
                  size: PlanBPrimitives.size9,
                  color: iconColor,
                ),
                const SizedBox(height: PlanBPrimitives.spacing1),
                Text(
                  label,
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
    this.isSettingsSelected = false,
    this.onSettingsTap,
    this.onNewTask,
    this.onProfileTap,
    this.userName = 'Saba',
    this.accountSubtitle = 'Google account',
    this.avatarInitials = 'S',
    this.todoOverdueCount = 0,
    this.dumpActiveCount = 0,
    this.countdownWidget,
    this.showCountdown = true,
    this.countdownHeaderLabel = 'Hours left today',
    this.countdownFooterLabel = 'Ticks down every second',
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool isSettingsSelected;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onNewTask;
  final VoidCallback? onProfileTap;
  final String userName;
  final String accountSubtitle;
  final String avatarInitials;
  final int todoOverdueCount;
  final int dumpActiveCount;
  final Widget? countdownWidget;
  final bool showCountdown;
  final String countdownHeaderLabel;
  final String countdownFooterLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final showCountdownCard = showCountdown && viewportHeight >= 660;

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
            vertical: PlanBPrimitives.spacing6,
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
                          label: PlanBNavTab.values[i].label,
                          icon: PlanBNavTab.values[i].icon,
                          selectedIcon: PlanBNavTab.values[i].selectedIcon,
                          isSelected: !isSettingsSelected && i == currentIndex,
                          badge: _badgeForTab(context, PlanBNavTab.values[i]),
                          onTap: () => onSelect(i),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing1),
                      ],
                      if (onSettingsTap != null) ...[
                        _SideNavItem(
                          key: const Key('side_nav_settings'),
                          label: 'Settings',
                          icon: Icons.person_outline_rounded,
                          selectedIcon: Icons.person_rounded,
                          isSelected: isSettingsSelected,
                          onTap: onSettingsTap!,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showCountdownCard) ...[
                const SizedBox(height: PlanBPrimitives.spacing4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                  decoration: BoxDecoration(
                    color: PlanBPrimitives.primaryNeutral950,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border9,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        countdownHeaderLabel,
                        style: PlanBTypography.captionsSmMedium.copyWith(
                          color: PlanBPrimitives.primaryNeutral300,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      countdownWidget ??
                          Text(
                            '24.00000',
                            style: PlanBTypography.h5.copyWith(
                              color: PlanBPrimitives.primaryNeutral0,
                            ),
                          ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      Text(
                        countdownFooterLabel,
                        style: PlanBTypography.captionsSmRegular.copyWith(
                          color: PlanBPrimitives.primaryNeutral300,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: PlanBPrimitives.spacing3),
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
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
                                style: PlanBTypography.captionsSmRegular
                                    .copyWith(color: colors.textSecondary),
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _badgeForTab(BuildContext context, PlanBNavTab tab) {
    final colors = context.planBColors;
    if (tab == PlanBNavTab.todo && todoOverdueCount > 0) {
      return Container(
        key: const Key('side_nav_todo_overdue_badge'),
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing2,
          vertical: PlanBPrimitives.border4,
        ),
        decoration: BoxDecoration(
          color: colors.colorsErrorLight,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        ),
        child: Text(
          '$todoOverdueCount overdue',
          style: PlanBTypography.captionsSmBold.copyWith(
            color: colors.colorsError,
          ),
        ),
      );
    }
    if (tab == PlanBNavTab.taskDump && dumpActiveCount > 0) {
      return Container(
        key: const Key('side_nav_dump_count_badge'),
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing2,
          vertical: PlanBPrimitives.border4,
        ),
        decoration: BoxDecoration(
          color: colors.sectionTaskDump.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        ),
        child: Text(
          '$dumpActiveCount',
          style: PlanBTypography.captionsSmBold.copyWith(
            color: colors.sectionTaskDump,
          ),
        ),
      );
    }
    return null;
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.isSelected,
    required this.onTap,
    this.badge,
    super.key,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final fgColor = isSelected ? colors.textBrand : colors.textDefault;
    final bgColor = isSelected ? colors.surfaceBrandTint : Colors.transparent;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        clipBehavior: Clip.antiAlias,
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
            child: Row(
              children: [
                Icon(
                  isSelected ? selectedIcon : icon,
                  size: PlanBPrimitives.size9,
                  color: fgColor,
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (isSelected
                                ? PlanBTypography.bodyBold
                                : PlanBTypography.bodyMedium)
                            .copyWith(color: fgColor),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  badge!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
