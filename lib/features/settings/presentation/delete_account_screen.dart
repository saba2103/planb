import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_text_input.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// Two-step confirmation Delete Account screen (`/settings/delete-account`)
/// adapted from Figma `PlanB/Settings-DeleteAccount` (`2177:71397`).
///
/// Step 1: User types `DELETE` to unlock `"Delete my account"`.
/// Step 2: Final confirmation dialog before calling the Supabase delete-account
/// Edge Function / RPC, canceling notifications, clearing PowerSync SQLite, and
/// returning to `/auth`.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key, this.initialConfirmationText = ''});

  final String initialConfirmationText;

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  late final TextEditingController _confirmController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _confirmController = TextEditingController(
      text: widget.initialConfirmationText,
    );
  }

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  bool get _isConfirmedText => _confirmController.text.trim() == 'DELETE';

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _confirmAndDelete() async {
    if (!_isConfirmedText) return;
    final colors = context.planBColors;
    final finalConfirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('delete_account_final_dialog'),
        backgroundColor: colors.surfaceDefault,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          side: BorderSide(color: colors.borderDefault),
        ),
        title: Text(
          'Delete account permanently?',
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        content: Text(
          'Your Plan B account and all synced tasks, todos, dump tasks, and '
          'labels will be permanently erased.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SettingsDestructiveButton(
                key: const Key('delete_account_final_confirm_button'),
                label: 'Yes, delete everything',
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              PlanBButton(
                label: 'Cancel',
                variant: PlanBButtonVariant.outline,
                expand: true,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ],
          ),
        ],
      ),
    );
    if (finalConfirm != true || !mounted) return;

    setState(() => _errorMessage = null);
    final error = await ref
        .read(authControllerProvider.notifier)
        .deleteAccount();
    if (!mounted) return;
    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }
    context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final initial = ref.watch(currentAvatarInitialProvider);
    final authAction = ref.watch(authControllerProvider);
    final isBusy = authAction.isDeletingAccount;
    final canSubmit = _isConfirmedText && !isBusy;

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Delete Account',
            avatarInitials: initial,
            onBackPressed: isBusy ? null : () => _navigateBack(context),
          ),
          Expanded(
            child: SettingsScrollBody(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: PlanBPrimitives.size17,
                    height: PlanBPrimitives.size17,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: settingsIconBadgeSurface(theme, destructive: true),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: PlanBPrimitives.size11,
                      color: colors.colorsError,
                    ),
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing5),
                Text(
                  'This can\u2019t be undone',
                  style: PlanBTypography.h5.copyWith(color: colors.textDefault),
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Text(
                  'Deleting your account permanently removes:',
                  style: PlanBTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                const _RemovalBullet(
                  text: 'All your tasks and repeating routines',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                const _RemovalBullet(text: 'Your todos and Task Dump'),
                const SizedBox(height: PlanBPrimitives.spacing3),
                const _RemovalBullet(text: 'Your labels and chart history'),
                const SizedBox(height: PlanBPrimitives.spacing6),
                PlanBTextInput(
                  key: const Key('delete_account_confirm_input'),
                  title: 'Type DELETE to confirm',
                  placeholder: 'DELETE',
                  controller: _confirmController,
                  enabled: !isBusy,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() => _errorMessage = null),
                  onSubmitted: (_) {
                    if (canSubmit) {
                      unawaited(_confirmAndDelete());
                    }
                  },
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  Container(
                    key: const Key('delete_account_error_banner'),
                    padding: const EdgeInsets.all(PlanBPrimitives.spacing3),
                    decoration: BoxDecoration(
                      color: colors.colorsErrorLight,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border8,
                      ),
                      border: Border.all(color: colors.borderError),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: PlanBTypography.paragraphSmMedium.copyWith(
                        color: colors.textError,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing3,
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing5,
                  ),
                  child: SettingsDestructiveButton(
                    key: const Key('delete_account_submit_button'),
                    label: isBusy ? 'Deleting account…' : 'Delete my account',
                    onPressed: canSubmit ? _confirmAndDelete : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemovalBullet extends StatelessWidget {
  const _RemovalBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: PlanBPrimitives.border4),
          child: Icon(
            Icons.close_rounded,
            size: PlanBPrimitives.size7,
            color: colors.colorsError,
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing3),
        Expanded(
          child: Text(
            text,
            style: PlanBTypography.bodyMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ),
      ],
    );
  }
}
