import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';

/// Simple system-style notification permission explainer dialog.
///
/// Onboarding now uses the R5 Notifications step (`2209:78716`, P14a); this
/// dialog is kept for asking outside onboarding.
///
/// Explains PlanB's three local offline reminder types before triggering the
/// native OS / browser permission prompt.
class NotificationPermissionExplainerDialog extends StatelessWidget {
  const NotificationPermissionExplainerDialog({
    super.key,
    this.isWeb = false,
    this.onAllow,
    this.onNotNow,
  });

  final bool isWeb;
  final VoidCallback? onAllow;
  final VoidCallback? onNotNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final allowCallback = onAllow ?? () => Navigator.of(context).pop(true);
    final notNowCallback = onNotNow ?? () => Navigator.of(context).pop(false);

    return Dialog(
      key: const Key('notification_permission_explainer_dialog'),
      backgroundColor: colors.surfaceDefault,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing5,
        vertical: PlanBPrimitives.spacing6,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlanBPrimitives.border11),
        side: BorderSide(color: colors.borderDefault),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: PlanBPrimitives.size15,
                  height: PlanBPrimitives.size15,
                  decoration: BoxDecoration(
                    color: colors.surfaceBrandTint,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border10,
                    ),
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: PlanBPrimitives.size10,
                    color: colors.textBrand,
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              Text(
                'Stay gently on track',
                style: PlanBTypography.h5.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              Text(
                'PlanB schedules quiet local reminders on your device so they '
                'work offline too. You can turn any of them off in Settings.',
                style: PlanBTypography.paragraphSmRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              const _ExplainerBullet(
                icon: Icons.schedule_rounded,
                title: 'Before timed Fixed tasks',
                subtitle: 'Default 10 min before start (off for Flexible).',
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              const _ExplainerBullet(
                icon: Icons.wb_sunny_outlined,
                title: 'Morning plan',
                subtitle: 'Your Fixed, Flexible and Available split for today.',
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              const _ExplainerBullet(
                icon: Icons.check_circle_outline_rounded,
                title: 'Evening todo nudge',
                subtitle: 'Only when today\u2019s todos are still open.',
              ),
              if (isWeb) ...[
                const SizedBox(height: PlanBPrimitives.spacing4),
                Container(
                  key: const Key('notification_explainer_web_note'),
                  padding: const EdgeInsets.all(PlanBPrimitives.spacing3),
                  decoration: BoxDecoration(
                    color: colors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border9,
                    ),
                    border: Border.all(color: colors.borderDefault),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: PlanBPrimitives.size7,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Expanded(
                        child: Text(
                          kWebNotificationLimitationNote,
                          style: PlanBTypography.captionsRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: PlanBPrimitives.spacing6),
              PlanBButton(
                key: const Key('notification_explainer_allow_button'),
                label: 'Allow notifications',
                expand: true,
                onPressed: allowCallback,
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              PlanBButton(
                key: const Key('notification_explainer_not_now_button'),
                label: 'Not now',
                variant: PlanBButtonVariant.ghost,
                expand: true,
                onPressed: notNowCallback,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExplainerBullet extends StatelessWidget {
  const _ExplainerBullet({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: PlanBPrimitives.border4),
          child: Icon(
            icon,
            size: PlanBPrimitives.size8,
            color: colors.textBrand,
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  color: colors.textDefault,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.border4),
              Text(
                subtitle,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Presents [NotificationPermissionExplainerDialog] and returns `true` when
/// the user chooses `"Allow notifications"`, or `false` when dismissed /
/// `"Not now"`.
Future<bool> showNotificationPermissionExplainerDialog(
  BuildContext context, {
  required bool isWeb,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => NotificationPermissionExplainerDialog(isWeb: isWeb),
  );
  return result ?? false;
}

/// Shared permission helper for Onboarding (P08a) and Settings (P09b):
/// explains first, then asks the OS/browser (or opens system settings if
/// already denied).
Future<NotificationPermissionSnapshot> explainAndRequestNotificationPermission({
  required BuildContext context,
  required WidgetRef ref,
  bool openSettingsIfDenied = false,
}) async {
  final controller = ref.read(
    notificationPermissionControllerProvider.notifier,
  );
  final current = await controller.refresh();

  if (current.isGranted || current.isUnsupported) {
    if (current.isGranted) {
      await ref.read(notificationCoordinatorProvider.notifier).rescheduleNow();
    }
    return current;
  }

  if (current.isDenied && openSettingsIfDenied) {
    await controller.openSystemSettings();
    return await controller.refresh();
  }

  if (!context.mounted) return current;
  final allow = await showNotificationPermissionExplainerDialog(
    context,
    isWeb: current.isWeb,
  );
  if (!allow) return current;

  return await controller.requestPermission();
}
