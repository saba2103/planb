import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_brand_icons.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';

/// Slide copy from Figma Auth carousel frames (`2157:50965`, `2157:50981`,
/// `2157:50997`).
const _authCarouselSlides = <String>[
  'Plan Backwards,\nBeginning with the end in mind',
  'Built for Unpredictable Days,\nNot Perfect Schedules',
  'A System That Thinks the Way\nHumans Actually Do',
];

/// PlanB sign-in screen adapted from Figma `Auth-iOS` (`2178:70704`),
/// `Auth-Android` (`2178:70752`), and the 3-slide carousel frames.
///
/// Shows "Continue with Apple" on iOS, web, and Android, and "Continue with
/// Google" everywhere, plus a calm inline error banner on failure (never on
/// cancel) and Terms / Privacy Policy links.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late final PageController _pageController;
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;
  int _currentSlide = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalPlaceholder('Terms of Service');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalPlaceholder('Privacy Policy');
  }

  @override
  void dispose() {
    _pageController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _goToSlide(int index) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  // PRODUCT-QUESTION: Confirm final hosted Terms of Service and Privacy Policy
  // URLs so tapping these links opens the live legal documents.
  void _showLegalPlaceholder(String title) {
    final colors = context.planBColors;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surfaceDefault,
          title: Text(
            title,
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          content: Text(
            'PlanB $title will be linked here before launch. '
            'PlanB stores only your schedule data and never stores audio '
            'recordings or sells personal information.',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          actions: [
            PlanBButton(
              label: 'Close',
              variant: PlanBButtonVariant.secondary,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final actionState = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBMetrics.navbarPaddingX,
                      vertical: PlanBPrimitives.spacing6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: PlanBPrimitives.spacing4),
                        _buildCarouselSection(colors),
                        const SizedBox(height: PlanBPrimitives.spacing6),
                        _buildCtaSection(
                          colors: colors,
                          actionState: actionState,
                          controller: controller,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarouselSection(PlanBColorTokens colors) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final carouselHeight = 360 * textScale.clamp(1.0, 1.55);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: carouselHeight,
          child: PageView.builder(
            key: const Key('auth_carousel_page_view'),
            controller: _pageController,
            itemCount: _authCarouselSlides.length,
            onPageChanged: (index) {
              setState(() => _currentSlide = index);
            },
            itemBuilder: (context, index) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AuthCarouselArtwork(slideIndex: index),
                  const SizedBox(height: PlanBPrimitives.spacing6),
                  Text(
                    'Plan B',
                    style: PlanBTypography.h4.copyWith(
                      color: colors.textDefault,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing6),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing2,
                    ),
                    child: Text(
                      _authCarouselSlides[index],
                      style: PlanBTypography.displayMedium.copyWith(
                        color: colors.textDefault,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _authCarouselSlides.length; i++) ...[
              Semantics(
                button: true,
                selected: i == _currentSlide,
                label: 'Slide ${i + 1} of ${_authCarouselSlides.length}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _goToSlide(i),
                  child: SizedBox(
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing1,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: i == _currentSlide ? 20 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: i == _currentSlide
                                ? colors.surfaceBrand
                                : colors.borderDisabled,
                            borderRadius: BorderRadius.circular(
                              PlanBPrimitives.border8,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCtaSection({
    required PlanBColorTokens colors,
    required AuthActionState actionState,
    required AuthController controller,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (actionState.errorMessage != null) ...[
          _CalmAuthErrorBanner(
            message: actionState.errorMessage!,
            onDismiss: controller.clearError,
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
        ],
        _AuthProviderButton(
          key: const Key('auth_apple_button'),
          label: 'Continue with Apple',
          backgroundColor: colors.surfaceInvert,
          foregroundColor: colors.textInvert,
          isLoading: actionState.activeProvider == AuthSignInProvider.apple,
          enabled: !actionState.isBusy,
          leadingIcon: AppleMarkIcon(color: colors.textInvert),
          onPressed: controller.signInWithApple,
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        _AuthProviderButton(
          key: const Key('auth_google_button'),
          label: 'Continue with Google',
          backgroundColor: colors.surfaceBrand,
          foregroundColor: colors.textOnBrand,
          isLoading: actionState.activeProvider == AuthSignInProvider.google,
          enabled: !actionState.isBusy,
          leadingIcon: GoogleMarkIcon(color: colors.textOnBrand),
          onPressed: controller.signInWithGoogle,
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Text.rich(
          TextSpan(
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
            children: [
              const TextSpan(text: 'By continuing, you agree to our\n'),
              TextSpan(
                text: 'Terms',
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.textDefault,
                ),
                recognizer: _termsRecognizer,
              ),
              const TextSpan(text: ' and '),
              TextSpan(
                text: 'Privacy Policy',
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.textDefault,
                ),
                recognizer: _privacyRecognizer,
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AuthProviderButton extends StatelessWidget {
  const _AuthProviderButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.leadingIcon,
    required this.isLoading,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Widget leadingIcon;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled || isLoading ? 1 : 0.55,
        child: Material(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBMetrics.buttonPaddingX,
                  vertical: PlanBPrimitives.spacing3,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isLoading)
                      SizedBox(
                        width: PlanBPrimitives.size8,
                        height: PlanBPrimitives.size8,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: foregroundColor,
                        ),
                      )
                    else
                      leadingIcon,
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Flexible(
                      child: Text(
                        label,
                        style: PlanBTypography.buttonDefault.copyWith(
                          color: foregroundColor,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmAuthErrorBanner extends StatelessWidget {
  const _CalmAuthErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('auth_error_banner'),
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing4,
          vertical: PlanBPrimitives.spacing3,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceError.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
          border: Border.all(color: colors.borderError.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: PlanBPrimitives.size9,
              color: colors.surfaceError,
            ),
            const SizedBox(width: PlanBPrimitives.spacing3),
            Expanded(
              child: Text(
                message,
                style: PlanBTypography.paragraphSmRegular.copyWith(
                  color: colors.textDefault,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Dismiss message',
              child: InkWell(
                key: const Key('auth_error_dismiss_button'),
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                child: SizedBox(
                  width: PlanBMetrics.layoutMinTapTarget,
                  height: PlanBMetrics.layoutMinTapTarget,
                  child: Icon(
                    Icons.close_rounded,
                    size: PlanBPrimitives.size8,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
