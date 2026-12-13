import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Circular user avatar used in TitleBar, NavRail, and SideNav.
///
/// Optionally displays a subtle sync status dot in the bottom-right corner
/// when [syncState] is provided.
// PRODUCT-QUESTION: Confirm exact look and visibility rules for the subtle
// sync status dot on the TitleBar avatar (e.g., always shown when signed in
// vs only shown while syncing/offline/error).
class PlanBAvatar extends StatelessWidget {
  const PlanBAvatar({
    super.key,
    this.initials = 'P',
    this.size = PlanBPrimitives.size14,
    this.onTap,
    this.semanticLabel = 'Profile and settings',
    this.invertOnColorHeader = false,
    this.syncState,
  });

  final String initials;
  final double size;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool invertOnColorHeader;
  final SyncIndicatorState? syncState;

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

    final avatarWithBadge = syncState == null
        ? circle
        : Stack(
            clipBehavior: Clip.none,
            children: [
              circle,
              Positioned(
                right: -1,
                bottom: -1,
                child: _SyncStatusDot(
                  state: syncState!,
                  ringColor: invertOnColorHeader
                      ? colors.textOnBrand
                      : colors.surfaceDefault,
                ),
              ),
            ],
          );

    final resolvedSemanticLabel = syncState == null
        ? semanticLabel
        : '$semanticLabel, sync status: ${_syncLabel(syncState!)}';

    if (onTap == null) {
      return Semantics(label: resolvedSemanticLabel, child: avatarWithBadge);
    }

    return Semantics(
      button: true,
      label: resolvedSemanticLabel,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: PlanBMetrics.layoutMinTapTarget,
          height: PlanBMetrics.layoutMinTapTarget,
          child: Center(child: avatarWithBadge),
        ),
      ),
    );
  }

  static String _syncLabel(SyncIndicatorState state) => switch (state) {
    SyncIndicatorState.connected => 'synced',
    SyncIndicatorState.syncing => 'syncing',
    SyncIndicatorState.offline => 'offline',
    SyncIndicatorState.error => 'sync paused',
  };
}

class _SyncStatusDot extends StatelessWidget {
  const _SyncStatusDot({required this.state, required this.ringColor});

  final SyncIndicatorState state;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final dotColor = switch (state) {
      SyncIndicatorState.connected => colors.sectionTodo,
      SyncIndicatorState.syncing => colors.surfaceBrand,
      SyncIndicatorState.offline => colors.textSecondary,
      SyncIndicatorState.error => colors.surfaceError,
    };

    return Container(
      key: const Key('planb_sync_status_dot'),
      width: PlanBPrimitives.spacing3,
      height: PlanBPrimitives.spacing3,
      decoration: BoxDecoration(
        color: dotColor,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: PlanBPrimitives.border1),
      ),
    );
  }
}
