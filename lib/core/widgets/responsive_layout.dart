import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Responsive window size classes matching `docs/planb-tech-stack.md` §2 and
/// P01's breakpoints in [PlanBMetrics].
enum PlanBWindowClass {
  /// `< 600 px`: single column with bottom tab bar.
  phone,

  /// `600..1024 px`: navigation rail (`96 px`) + responsive tablet layout.
  tablet,

  /// `> 1024 px`: side navigation (`248 px`) + two-pane desktop layout.
  desktop,
}

/// Pure function mapping viewport width to [PlanBWindowClass].
PlanBWindowClass planBWindowClassForWidth(double width) {
  if (width > PlanBMetrics.layoutBreakpointDesktop) {
    return PlanBWindowClass.desktop;
  }
  if (width >= PlanBMetrics.layoutBreakpointTablet) {
    return PlanBWindowClass.tablet;
  }
  return PlanBWindowClass.phone;
}

/// Pure function mapping a GoRouter path to a human-readable browser/OS page
/// title (`<Route> · PlanB`).
String planBRouteTitleForPath(String path) {
  final clean = path.split('?').first;
  if (clean == '/' || clean == '/home') return 'Home \u00B7 PlanB';
  if (clean == '/calendar' || clean.startsWith('/calendar/')) {
    return 'Calendar \u00B7 PlanB';
  }
  if (clean == '/charts') return 'Charts \u00B7 PlanB';
  if (clean == '/todo') return 'Todo \u00B7 PlanB';
  if (clean == '/dump') return 'Task Dump \u00B7 PlanB';
  if (clean == '/dump/review') return 'Review & place \u00B7 PlanB';
  if (clean == '/task/new') return 'New Task \u00B7 PlanB';
  if (clean.startsWith('/task/') && clean.endsWith('/edit')) {
    return 'Edit Task \u00B7 PlanB';
  }
  if (clean.startsWith('/task/')) return 'Task Detail \u00B7 PlanB';
  if (clean == '/settings') return 'Settings \u00B7 PlanB';
  if (clean == '/settings/labels') return 'Labels \u00B7 PlanB';
  if (clean == '/settings/routine') return 'Daily Routine \u00B7 PlanB';
  if (clean == '/settings/appearance') return 'Appearance \u00B7 PlanB';
  if (clean == '/settings/delete-account') return 'Delete Account \u00B7 PlanB';
  if (clean == '/settings/why-planb') return 'Why PlanB works \u00B7 PlanB';
  if (clean == '/auth') return 'Sign in \u00B7 PlanB';
  if (clean == '/onboarding') return 'Welcome \u00B7 PlanB';
  if (clean == '/dev/gallery') return 'Component Gallery \u00B7 PlanB';
  if (clean == '/dev/sync') return 'Sync Inspector \u00B7 PlanB';
  return 'PlanB';
}

/// Convenient responsive helpers on [BuildContext].
extension PlanBResponsiveContext on BuildContext {
  PlanBWindowClass get planBWindowClass =>
      planBWindowClassForWidth(MediaQuery.sizeOf(this).width);

  bool get isPhoneLayout => planBWindowClass == PlanBWindowClass.phone;
  bool get isTabletLayout => planBWindowClass == PlanBWindowClass.tablet;
  bool get isDesktopLayout => planBWindowClass == PlanBWindowClass.desktop;
  bool get isWideLayout => !isPhoneLayout;
}

/// Soft neutral canvas background behind cards on Tablet & Desktop viewports,
/// matching Figma Responsive (`#F7F7F7` light, `#000000` dark).
Color planBResponsiveCanvasColor(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.surfaceDefault
      : theme.colors.surfaceTertiaryLight2;
}

/// Elevated card surface colour on Tablet & Desktop viewports (`#FFFFFF` light,
/// `#1A1A1A` dark).
Color planBResponsiveCardSurface(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.surfaceTertiaryLight
      : theme.colors.surfaceDefault;
}

/// Hairline card border colour on Tablet & Desktop viewports.
Color planBResponsiveCardBorder(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.borderDefault
      : theme.colors.borderTertiaryLight;
}

/// Maximum comfortable content widths so text lines stay readable on wide
/// monitors while multi-pane dashboards breathe nicely.
abstract final class PlanBContentWidth {
  static const double singleColumn = 680;
  static const double tabletContent = 960;
  static const double desktopDashboard = 1240;
}

/// Sets the web document title and OS task-switcher label for a route.
class PlanBRouteTitle extends StatelessWidget {
  const PlanBRouteTitle({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Title(title: title, color: colors.surfaceBrand, child: child);
  }
}

/// Rounded bordered surface card used across Tablet & Desktop panes.
class PlanBResponsiveCard extends StatelessWidget {
  const PlanBResponsiveCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(PlanBPrimitives.spacing5),
    this.backgroundColor,
    this.borderColor,
    this.radius = PlanBPrimitives.border10,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? planBResponsiveCardSurface(theme),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? planBResponsiveCardBorder(theme),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Clean top header bar used on Tablet & Desktop screens, matching Figma
/// `Tablet-*` and `Desktop-*` Top Bars (`title`, `subtitle`, optional primary
/// CTA button, and notification settings bell icon button).
class PlanBPageTopBar extends StatelessWidget {
  const PlanBPageTopBar({
    required this.title,
    super.key,
    this.subtitle,
    this.primaryActionLabel,
    this.primaryActionIcon = Icons.add_rounded,
    this.onPrimaryAction,
    this.onNotificationsTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final String? primaryActionLabel;
  final IconData primaryActionIcon;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onNotificationsTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: PlanBTypography.h5.copyWith(color: colors.textDefault),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: PlanBPrimitives.border4),
                Text(
                  subtitle!,
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: PlanBPrimitives.spacing3),
          trailing!,
        ],
        if (primaryActionLabel != null && onPrimaryAction != null) ...[
          const SizedBox(width: PlanBPrimitives.spacing3),
          PlanBButton(
            label: primaryActionLabel!,
            leadingIcon: primaryActionIcon,
            compact: true,
            onPressed: onPrimaryAction,
          ),
        ],
        if (onNotificationsTap != null) ...[
          const SizedBox(width: PlanBPrimitives.spacing3),
          Semantics(
            button: true,
            label: 'Notification settings',
            child: Tooltip(
              message: 'Settings & Notifications',
              child: Material(
                color: planBResponsiveCardSurface(theme),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                  side: BorderSide(color: planBResponsiveCardBorder(theme)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onNotificationsTap,
                  child: SizedBox(
                    width: PlanBMetrics.layoutMinTapTarget,
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: PlanBPrimitives.size9,
                      color: colors.iconDefault,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
