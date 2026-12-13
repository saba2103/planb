import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Surface colour for Settings grouped cards in Light (`#FFFFFF`) and Dark
/// (`#1A1A1A`) matching Figma `PlanB/Settings` (`2177:70406`) and
/// `PlanB/Dark-Settings` (`2183:75370`).
Color settingsCardSurface(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.surfaceTertiaryLight
      : theme.colors.surfaceDefault;
}

/// Border colour for Settings grouped cards in Light and Dark mode.
Color settingsCardBorder(PlanBTheme theme) {
  return theme.isDark
      ? theme.colors.borderDefault
      : theme.colors.borderTertiaryLight;
}

/// Icon badge fill colour inside Settings rows.
Color settingsIconBadgeSurface(PlanBTheme theme, {bool destructive = false}) {
  if (destructive) {
    return theme.isDark
        ? theme.colors.surfaceDefault
        : theme.colors.colorsErrorLight;
  }
  return theme.isDark
      ? theme.colors.surfaceDefault
      : theme.colors.surfaceTertiaryLight;
}

/// Uppercase section header + rounded 16px bordered card wrapping [children].
class SettingsSectionGroup extends StatelessWidget {
  const SettingsSectionGroup({required this.children, super.key, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null) ...[
          Text(
            title!.toUpperCase(),
            style: PlanBTypography.captionsSmBold.copyWith(
              color: colors.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
        ],
        Container(
          decoration: BoxDecoration(
            color: settingsCardSurface(theme),
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: settingsCardBorder(theme)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ],
    );
  }
}

/// Thin horizontal divider separating rows inside a [SettingsSectionGroup].
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    return Divider(
      height: PlanBPrimitives.border2,
      thickness: PlanBPrimitives.border2,
      color: theme.isDark
          ? theme.colors.surfaceDefault
          : theme.colors.borderDefault,
    );
  }
}

/// 34x34 rounded icon badge matching Figma Settings rows.
class SettingsIconBadge extends StatelessWidget {
  const SettingsIconBadge({
    required this.icon,
    super.key,
    this.destructive = false,
  });

  final IconData icon;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Container(
      width: PlanBPrimitives.size13,
      height: PlanBPrimitives.size13,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: settingsIconBadgeSurface(theme, destructive: destructive),
        borderRadius: BorderRadius.circular(PlanBPrimitives.size2),
      ),
      child: Icon(
        icon,
        size: PlanBPrimitives.size8,
        color: destructive ? colors.colorsError : colors.iconDefault,
      ),
    );
  }
}

/// Interactive or informational row inside a [SettingsSectionGroup] with a
/// guaranteed `>= 44 px` minimum tap target.
class SettingsRowTile extends StatelessWidget {
  const SettingsRowTile({
    required this.title,
    super.key,
    this.leading,
    this.subtitle,
    this.trailingValue,
    this.trailing,
    this.showChevron = false,
    this.destructive = false,
    this.onTap,
    this.semanticLabel,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? trailingValue;
  final Widget? trailing;
  final bool showChevron;
  final bool destructive;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final titleColor = destructive ? colors.colorsError : colors.textDefault;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: PlanBMetrics.layoutMinTapTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing4,
          vertical: PlanBPrimitives.spacing3,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: PlanBPrimitives.spacing3),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      subtitle!,
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingValue != null && trailingValue!.isNotEmpty) ...[
              const SizedBox(width: PlanBPrimitives.spacing2),
              Flexible(
                flex: 0,
                child: Text(
                  trailingValue!,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: PlanBPrimitives.spacing2),
              trailing!,
            ],
            if (showChevron) ...[
              const SizedBox(width: PlanBPrimitives.spacing1),
              Icon(
                Icons.chevron_right_rounded,
                size: PlanBPrimitives.size9,
                color: colors.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) {
      return Semantics(label: semanticLabel ?? title, child: content);
    }

    return Semantics(
      button: true,
      label: semanticLabel ?? title,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// Full-width destructive action button using semantic `colorsError` /
/// `textOnBrand` tokens (for Sign Out confirmation and Delete Account).
class SettingsDestructiveButton extends StatelessWidget {
  const SettingsDestructiveButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final disabled = onPressed == null;
    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: Opacity(
        opacity: disabled ? 0.45 : 1,
        child: Material(
          color: colors.surfaceError,
          borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.buttonBorderRadius,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing5,
                  vertical: PlanBPrimitives.spacing3,
                ),
                child: Center(
                  child: Text(
                    label,
                    style: PlanBTypography.buttonDefault.copyWith(
                      color: colors.textOnBrand,
                    ),
                    textAlign: TextAlign.center,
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

/// Responsive centered scroll body used across Settings screens so mobile is
/// full-width and tablet/desktop stays comfortably readable (`<= 640 px`).
class SettingsScrollBody extends StatelessWidget {
  const SettingsScrollBody({required this.children, super.key, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding:
              padding ??
              const EdgeInsets.fromLTRB(
                PlanBPrimitives.spacing5,
                PlanBPrimitives.spacing5,
                PlanBPrimitives.spacing5,
                PlanBPrimitives.spacing8,
              ),
          children: children,
        ),
      ),
    );
  }
}
