import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// Confirmation bottom sheet matching Figma `PlanB/Settings-SignOut`
/// (`2177:71227`).
class SignOutConfirmSheet extends StatelessWidget {
  const SignOutConfirmSheet({
    required this.onConfirm,
    super.key,
    this.onCancel,
    this.isSigningOut = false,
  });

  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final bool isSigningOut;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing3,
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: PlanBPrimitives.size14,
                height: PlanBPrimitives.spacing1,
                decoration: BoxDecoration(
                  color: colors.borderDisabled,
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            Center(
              child: Container(
                width: PlanBPrimitives.size17,
                height: PlanBPrimitives.size17,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: settingsIconBadgeSurface(theme, destructive: true),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout_rounded,
                  size: PlanBPrimitives.size11,
                  color: colors.colorsError,
                ),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            Text(
              'Sign out of Plan B?',
              textAlign: TextAlign.center,
              style: PlanBTypography.h6.copyWith(color: colors.textDefault),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Your tasks, todos and dump tasks are saved to your account and '
              'will be here when you sign back in.',
              textAlign: TextAlign.center,
              style: PlanBTypography.paragraphSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            SettingsDestructiveButton(
              key: const Key('sign_out_confirm_button'),
              label: isSigningOut ? 'Signing out…' : 'Sign out',
              onPressed: isSigningOut ? null : onConfirm,
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            PlanBButton(
              key: const Key('sign_out_cancel_button'),
              label: 'Cancel',
              variant: PlanBButtonVariant.outline,
              expand: true,
              onPressed: isSigningOut
                  ? null
                  : (onCancel ?? () => Navigator.of(context).pop(false)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Presents [SignOutConfirmSheet] and returns `true` if the user confirmed.
Future<bool> showSignOutConfirmSheet(BuildContext context) async {
  final colors = context.planBColors;
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: colors.surfaceDefault,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PlanBPrimitives.border12),
      ),
    ),
    builder: (sheetContext) => SignOutConfirmSheet(
      onConfirm: () => Navigator.of(sheetContext).pop(true),
      onCancel: () => Navigator.of(sheetContext).pop(false),
    ),
  );
  return confirmed ?? false;
}
