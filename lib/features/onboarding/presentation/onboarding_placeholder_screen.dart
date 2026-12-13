import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/profile_repository.dart';

/// Placeholder screen for `/onboarding` (real onboarding arrives in P08a).
///
/// Shown when a signed-in user has `profiles.onboarding_done == false`.
class OnboardingPlaceholderScreen extends ConsumerStatefulWidget {
  const OnboardingPlaceholderScreen({super.key});

  @override
  ConsumerState<OnboardingPlaceholderScreen> createState() =>
      _OnboardingPlaceholderScreenState();
}

class _OnboardingPlaceholderScreenState
    extends ConsumerState<OnboardingPlaceholderScreen> {
  bool _isSaving = false;

  Future<void> _completeOnboarding() async {
    final user = ref.read(authUserStreamProvider).asData?.value;
    if (user == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .setOnboardingDone(
            userId: user.id,
            done: true,
            displayName: user.displayName,
          );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final user = ref.watch(authUserStreamProvider).asData?.value;
    final authController = ref.read(authControllerProvider.notifier);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Welcome to Plan B',
                    style: PlanBTypography.h4.copyWith(
                      color: colors.textDefault,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  Text(
                    user?.displayName != null
                        ? 'Hi ${user!.displayName}! Onboarding setup will '
                              'arrive in a later phase.'
                        : 'Onboarding setup will arrive in a later phase.',
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing6),
                  PlanBButton(
                    label: _isSaving ? 'Saving...' : 'Continue to Home',
                    expand: true,
                    onPressed: _isSaving ? null : _completeOnboarding,
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: PlanBPrimitives.spacing3),
                    PlanBButton(
                      label: 'Open Sync Debug (/dev/sync)',
                      variant: PlanBButtonVariant.outline,
                      expand: true,
                      onPressed: () => context.push('/dev/sync'),
                    ),
                  ],
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  PlanBButton(
                    label: 'Sign out',
                    variant: PlanBButtonVariant.ghost,
                    expand: true,
                    onPressed: authController.signOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
