import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_fixed_flexible_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_labels_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_name_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_notifications_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_plan_backwards_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_routine_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_sleep_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_summary_step.dart';
import 'package:planb/features/onboarding/presentation/steps/onboarding_todo_dump_step.dart';

/// PlanB's 9-step onboarding flow (R5 revamp, D07) hosted on `/onboarding`.
///
/// Resumes locally where the user left off if the app is killed mid-flow, and
/// atomically commits profile (`display_name`, `time_zone`,
/// `onboarding_done = true`), starter labels, Sleep, and Routine as repeating
/// Fixed tasks on the last step (`"Start Planning"`).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, this.onCompleted});

  /// Optional callback invoked after the last step finishes saving.
  final VoidCallback? onCompleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final summary = state.step == OnboardingStep.summary
        ? ref.watch(onboardingSummaryProvider)
        : null;

    final step = state.step;
    final isWide =
        MediaQuery.sizeOf(context).width >= PlanBMetrics.layoutBreakpointTablet;

    Future<void> handleNext({bool allowNotifications = true}) async {
      final wasSummary = step == OnboardingStep.summary;
      var requestNotifications = allowNotifications;

      if (step == OnboardingStep.notifications &&
          allowNotifications &&
          ref.read(notificationPermissionRequesterProvider)
              is PlanBNotificationPermissionRequester) {
        final snapshot = await ref
            .read(notificationPermissionControllerProvider.notifier)
            .refresh();
        if (!context.mounted) return;
        // Already granted, denied, or unsupported: don't show a duplicate
        // system prompt.
        requestNotifications = snapshot.shouldExplainBeforeRequest;
      }

      final ok = await controller.nextStep(
        requestNotifications: requestNotifications,
      );
      if (ok && wasSummary) {
        onCompleted?.call();
      }
    }

    final primaryLabel = switch (step) {
      OnboardingStep.summary =>
        state.isSaving ? 'Setting up\u2026' : 'Start Planning',
      OnboardingStep.notifications => 'Allow notifications',
      _ => 'Next',
    };

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing4,
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _OnboardingProgressBar(currentStep: step),
              const SizedBox(height: PlanBPrimitives.spacing2),
              _OnboardingHeaderRow(
                step: step,
                onBack: step.canGoBack && !state.isSaving
                    ? controller.goBack
                    : null,
                onSkip: step.showsSkip && !state.isSaving
                    ? () => unawaited(controller.skipIntro())
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: state.isHydrating
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  key: Key('onboarding_step_scroll_${step.name}'),
                  padding: const EdgeInsets.fromLTRB(
                    PlanBPrimitives.spacing5,
                    PlanBPrimitives.spacing2,
                    PlanBPrimitives.spacing5,
                    PlanBPrimitives.spacing6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildStepBody(
                        state: state,
                        controller: controller,
                        summary: summary,
                        onSubmitName: () => unawaited(handleNext()),
                        onNotNow: state.canContinue
                            ? () => unawaited(
                                handleNext(allowNotifications: false),
                              )
                            : null,
                        webNote: step == OnboardingStep.notifications
                            ? ref.watch(notificationWebNoteProvider)
                            : null,
                      ),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: PlanBPrimitives.spacing4),
                        _OnboardingErrorBanner(message: state.errorMessage!),
                      ],
                    ],
                  ),
                ),
        ),
        Container(
          color: colors.surfaceDefault,
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing6,
            PlanBPrimitives.spacing4,
            PlanBPrimitives.spacing6,
            PlanBPrimitives.spacing6,
          ),
          child: PlanBButton(
            key: const Key('onboarding_primary_cta'),
            label: primaryLabel,
            expand: true,
            onPressed: state.canContinue ? () => unawaited(handleNext()) : null,
          ),
        ),
      ],
    );

    if (isWide) {
      content = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: PlanBPrimitives.spacing22 * 2 + PlanBPrimitives.spacing16,
          ),
          child: content,
        ),
      );
    }

    return PopScope(
      canPop: !step.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && step.canGoBack && !state.isSaving) {
          controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: colors.surfaceDefault,
        body: SafeArea(child: content),
      ),
    );
  }

  Widget _buildStepBody({
    required OnboardingUiState state,
    required OnboardingController controller,
    required OnboardingSummary? summary,
    required VoidCallback onSubmitName,
    required VoidCallback? onNotNow,
    required String? webNote,
  }) {
    final draft = state.draft;
    return switch (draft.step) {
      OnboardingStep.name => OnboardingNameStep(
        initialName: draft.displayName,
        onNameChanged: controller.setDisplayName,
        onSubmitted: onSubmitName,
      ),
      OnboardingStep.planBackwards => OnboardingPlanBackwardsStep(
        displayName: draft.normalizedDisplayName,
      ),
      OnboardingStep.fixedFlexible => const OnboardingFixedFlexibleStep(),
      OnboardingStep.todoDump => const OnboardingTodoDumpStep(),
      OnboardingStep.labels => OnboardingLabelsStep(
        labels: draft.labels,
        onAddLabel: controller.addLabel,
        onUpdateLabel: controller.updateLabel,
        onRemoveLabel: controller.removeLabel,
      ),
      OnboardingStep.sleep => OnboardingSleepStep(
        sleep: draft.sleep,
        sleepLabelColourKey: draft
            .labelByKey(OnboardingDraft.sleepLabelKey)
            ?.colourKey,
        onBedtimeChanged: controller.setSleepBedtime,
        onWakeTimeChanged: controller.setSleepWake,
      ),
      OnboardingStep.routine => OnboardingRoutineStep(
        items: draft.routineItems,
        labels: draft.labels,
        onToggleItem: controller.toggleRoutineItem,
        onUpsertItem: controller.upsertRoutineItem,
        onRemoveItem: controller.removeRoutineItem,
      ),
      OnboardingStep.notifications => OnboardingNotificationsStep(
        onNotNow: onNotNow,
        webNote: webNote,
      ),
      OnboardingStep.summary => OnboardingSummaryStep(summary: summary!),
    };
  }
}

class _OnboardingProgressBar extends StatelessWidget {
  const _OnboardingProgressBar({required this.currentStep});

  final OnboardingStep currentStep;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      label:
          'Onboarding progress: step ${currentStep.stepNumber} of '
          '${OnboardingStep.totalSteps}',
      child: Row(
        key: const Key('onboarding_progress_bar'),
        children: [
          for (var i = 0; i < OnboardingStep.totalSteps; i++) ...[
            if (i > 0) const SizedBox(width: PlanBPrimitives.spacing1),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: PlanBPrimitives.spacing1,
                decoration: BoxDecoration(
                  color: i <= currentStep.index
                      ? colors.surfaceBrand
                      : colors.surfaceTertiaryLight3,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OnboardingHeaderRow extends StatelessWidget {
  const _OnboardingHeaderRow({
    required this.step,
    required this.onBack,
    required this.onSkip,
  });

  final OnboardingStep step;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: PlanBMetrics.layoutMinTapTarget,
      ),
      child: Row(
        children: [
          if (onBack != null)
            Semantics(
              button: true,
              label: 'Back',
              child: InkWell(
                key: const Key('onboarding_back_button'),
                onTap: onBack,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                child: SizedBox(
                  width: PlanBMetrics.layoutMinTapTarget,
                  height: PlanBMetrics.layoutMinTapTarget,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: PlanBPrimitives.size9,
                      color: colors.iconDefault,
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Text(
              'Step ${step.stepNumber} of ${OnboardingStep.totalSteps}',
              key: const Key('onboarding_step_label'),
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          if (onSkip != null)
            Semantics(
              button: true,
              label: 'Skip',
              child: InkWell(
                key: const Key('onboarding_skip_button'),
                onTap: onSkip,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: PlanBMetrics.layoutMinTapTarget,
                    minHeight: PlanBMetrics.layoutMinTapTarget,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: PlanBPrimitives.spacing1,
                      ),
                      child: Text(
                        'Skip',
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: colors.textBrand,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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

class _OnboardingErrorBanner extends StatelessWidget {
  const _OnboardingErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('onboarding_error_banner'),
      padding: const EdgeInsets.all(PlanBPrimitives.spacing3),
      decoration: BoxDecoration(
        color: colors.colorsErrorLight,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        border: Border.all(color: colors.borderError),
      ),
      child: Text(
        message,
        style: PlanBTypography.paragraphSmMedium.copyWith(
          color: colors.textError,
        ),
      ),
    );
  }
}
