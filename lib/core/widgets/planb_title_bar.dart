import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_avatar.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Background colour tone for [PlanBTitleBar.section].
enum PlanBTitleBarTone { surface, blue, green, orange }

/// Top header bar matching Figma Navigation/Title Bar.
///
/// Use [PlanBTitleBar.brand] on Home/Charts (Plan B logo + New Task CTA +
/// avatar) and [PlanBTitleBar.section] on Calendar (blue), Todo (green),
/// Task Dump (orange), or secondary screens (surface).
class PlanBTitleBar extends ConsumerWidget {
  const PlanBTitleBar.brand({
    super.key,
    this.logoText = 'Plan B',
    this.ctaLabel = 'New Task',
    this.onCtaPressed,
    this.showCta = true,
    this.avatarInitials = 'S',
    this.onAvatarTap,
    this.trailingAction,
    this.syncStateOverride,
  }) : _isBrand = true,
       title = null,
       tone = PlanBTitleBarTone.surface,
       showBackButton = false,
       onBackPressed = null,
       subtitle = null;

  const PlanBTitleBar.section({
    required String this.title,
    super.key,
    this.tone = PlanBTitleBarTone.surface,
    this.showBackButton = true,
    this.onBackPressed,
    this.avatarInitials = 'S',
    this.onAvatarTap,
    this.subtitle,
    this.trailingAction,
    this.syncStateOverride,
  }) : _isBrand = false,
       logoText = null,
       ctaLabel = null,
       onCtaPressed = null,
       showCta = false;

  final bool _isBrand;
  final String? logoText;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final bool showCta;
  final String? title;
  final String? subtitle;
  final PlanBTitleBarTone tone;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final String avatarInitials;
  final VoidCallback? onAvatarTap;
  final Widget? trailingAction;
  final SyncIndicatorState? syncStateOverride;

  bool get _isColoredHeader => tone != PlanBTitleBarTone.surface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final syncState =
        syncStateOverride ?? ref.watch(titleBarSyncIndicatorProvider);
    final bgColor = switch (tone) {
      PlanBTitleBarTone.surface => colors.surfaceDefault,
      PlanBTitleBarTone.blue => colors.sectionCalendar,
      PlanBTitleBarTone.green => colors.sectionTodo,
      PlanBTitleBarTone.orange => colors.sectionTaskDump,
    };
    final fgColor = _isColoredHeader ? colors.textOnBrand : colors.textDefault;

    return ColoredBox(
      color: bgColor,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBMetrics.headerPaddingX,
            vertical: PlanBMetrics.headerPaddingY,
          ),
          child: _isBrand
              ? _buildBrandRow(fgColor, syncState)
              : _buildSectionContent(fgColor, syncState),
        ),
      ),
    );
  }

  Widget _buildBrandRow(Color fgColor, SyncIndicatorState? syncState) {
    return Row(
      children: [
        Expanded(
          child: Text(
            logoText ?? 'Plan B',
            style: PlanBTypography.h5.copyWith(color: fgColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (showCta) ...[
          const SizedBox(width: PlanBPrimitives.spacing3),
          PlanBButton(
            label: ctaLabel ?? 'New Task',
            leadingIcon: Icons.add_box_outlined,
            compact: true,
            onPressed: onCtaPressed,
          ),
        ],
        if (trailingAction != null) ...[
          const SizedBox(width: PlanBPrimitives.spacing2),
          trailingAction!,
        ],
        const SizedBox(width: PlanBPrimitives.spacing3),
        PlanBAvatar(
          initials: avatarInitials,
          onTap: onAvatarTap,
          syncState: syncState,
        ),
      ],
    );
  }

  Widget _buildSectionContent(Color fgColor, SyncIndicatorState? syncState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (showBackButton) ...[
              Semantics(
                button: true,
                label: 'Back',
                child: InkWell(
                  onTap: onBackPressed,
                  borderRadius: BorderRadius.circular(
                    PlanBMetrics.buttonBorderRadius,
                  ),
                  child: SizedBox(
                    width: PlanBMetrics.layoutMinTapTarget,
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: PlanBPrimitives.size10,
                        color: fgColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            Expanded(
              child: Text(
                title ?? '',
                style: PlanBTypography.h6.copyWith(color: fgColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailingAction != null) ...[
              const SizedBox(width: PlanBPrimitives.spacing2),
              trailingAction!,
            ],
            const SizedBox(width: PlanBPrimitives.spacing2),
            PlanBAvatar(
              initials: avatarInitials,
              onTap: onAvatarTap,
              invertOnColorHeader: _isColoredHeader,
              syncState: syncState,
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            subtitle!,
            style: PlanBTypography.bodyRegular.copyWith(
              color: _isColoredHeader
                  ? fgColor.withValues(alpha: 0.9)
                  : fgColor,
            ),
          ),
        ],
      ],
    );
  }
}
