import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_widgets.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';

/// Outcome returned when the [VoiceDumpSheet] closes.
sealed class VoiceDumpSheetOutcome {
  const VoiceDumpSheetOutcome();
}

/// User approved and saved a transcribed voice dump title.
class VoiceDumpSavedOutcome extends VoiceDumpSheetOutcome {
  const VoiceDumpSavedOutcome(
    this.title, {
    this.hints = DumpCaptureHints.empty,
  });

  final String title;

  /// Optional when + by-when picked in the review step.
  final DumpCaptureHints hints;
}

/// User opted to type a dump task instead (focuses the bottom text input).
class VoiceDumpTypeInsteadOutcome extends VoiceDumpSheetOutcome {
  const VoiceDumpTypeInsteadOutcome();
}

/// Interactive Voice Dump bottom sheet connected to
/// [voiceDumpControllerProvider].
class VoiceDumpSheet extends ConsumerStatefulWidget {
  const VoiceDumpSheet({this.today, super.key});

  /// When set, the review step offers the when + by-when chips.
  final DateTime? today;

  @override
  ConsumerState<VoiceDumpSheet> createState() => _VoiceDumpSheetState();
}

class _VoiceDumpSheetState extends ConsumerState<VoiceDumpSheet> {
  late final TextEditingController _reviewController;
  bool _settingsUnavailableHint = false;
  DumpCaptureHints _hints = DumpCaptureHints.empty;

  @override
  void initState() {
    super.initState();
    _reviewController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(voiceDumpControllerProvider.notifier).openFlow());
      }
    });
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _close([VoiceDumpSheetOutcome? outcome]) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(outcome);
    }
  }

  Future<void> _handleOpenSettings() async {
    final opened = await ref
        .read(voiceDumpControllerProvider.notifier)
        .openSystemSettings();
    if (!mounted) return;
    if (!opened) {
      setState(() {
        _settingsUnavailableHint = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceDumpControllerProvider);
    final controller = ref.read(voiceDumpControllerProvider.notifier);

    ref.listen<VoiceDumpState>(voiceDumpControllerProvider, (prev, next) {
      if (next.phase == VoiceDumpPhase.review &&
          prev?.phase != VoiceDumpPhase.review) {
        _reviewController.value = TextEditingValue(
          text: next.transcript,
          selection: TextSelection.collapsed(offset: next.transcript.length),
        );
      }
      if (next.phase != VoiceDumpPhase.error && _settingsUnavailableHint) {
        setState(() {
          _settingsUnavailableHint = false;
        });
      }
    });

    return VoiceDumpSheetContent(
      state: state,
      reviewController: _reviewController,
      settingsUnavailableHint: _settingsUnavailableHint,
      onAllowMicrophone: () =>
          unawaited(controller.requestPermissionAndListen()),
      onNotNow: () {
        unawaited(controller.cancel());
        _close();
      },
      onCancelListening: () {
        unawaited(controller.cancel());
        _close();
      },
      onStopListening: () => unawaited(controller.stopAndReview()),
      onReviewChanged: controller.updateTranscript,
      onRecordAgain: () => unawaited(controller.recordAgain()),
      onSaveToDump: () {
        final text = _reviewController.text.trim();
        if (text.isEmpty) return;
        _close(VoiceDumpSavedOutcome(text, hints: _hints));
      },
      onTypeInstead: () {
        unawaited(controller.cancel());
        _close(const VoiceDumpTypeInsteadOutcome());
      },
      onTryAgain: () => unawaited(controller.recordAgain()),
      onOpenSettings: () => unawaited(_handleOpenSettings()),
      reviewExtras: widget.today == null
          ? null
          : DumpWhenByWhenPicker(
              hints: _hints,
              today: widget.today!,
              decorated: false,
              onChanged: (next) => setState(() => _hints = next),
            ),
    );
  }
}

/// Pure presentational Voice Dump sheet matching Figma frames:
/// - Permission (`2182:73496`)
/// - Listening (`2182:73599`)
/// - Review (`2182:73739`)
/// - Error (`2182:73971`)
class VoiceDumpSheetContent extends StatelessWidget {
  const VoiceDumpSheetContent({
    required this.state,
    required this.onAllowMicrophone,
    required this.onNotNow,
    required this.onCancelListening,
    required this.onStopListening,
    required this.onReviewChanged,
    required this.onRecordAgain,
    required this.onSaveToDump,
    required this.onTypeInstead,
    required this.onTryAgain,
    required this.onOpenSettings,
    this.reviewController,
    this.settingsUnavailableHint = false,
    this.reviewExtras,
    super.key,
  });

  /// Optional content under the review field (when + by-when chips).
  final Widget? reviewExtras;

  final VoiceDumpState state;
  final TextEditingController? reviewController;
  final bool settingsUnavailableHint;
  final VoidCallback onAllowMicrophone;
  final VoidCallback onNotNow;
  final VoidCallback onCancelListening;
  final VoidCallback onStopListening;
  final ValueChanged<String> onReviewChanged;
  final VoidCallback onRecordAgain;
  final VoidCallback onSaveToDump;
  final VoidCallback onTypeInstead;
  final VoidCallback onTryAgain;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing3,
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: PlanBPrimitives.size13, // 40 px
                  height: PlanBPrimitives.spacing1, // 4 px
                  decoration: BoxDecoration(
                    color: colors.borderTertiaryLight,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.spacing1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              switch (state.phase) {
                VoiceDumpPhase.idle ||
                VoiceDumpPhase.permission => _buildPermissionBody(context),
                VoiceDumpPhase.listening => _buildListeningBody(context),
                VoiceDumpPhase.review => _buildReviewBody(context),
                VoiceDumpPhase.error => _buildErrorBody(context),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionBody(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Column(
      key: const Key('voice_sheet_permission'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: colors.sectionTaskDump.withValues(
                alpha: theme.isDark ? 0.2 : 0.12,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mic_none_rounded,
              size: PlanBPrimitives.size11, // 28 px
              color: colors.sectionTaskDump,
            ),
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Text(
          'Let Plan B use your microphone?',
          textAlign: TextAlign.center,
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          "Speak a task and we'll turn it into text for your Task Dump. "
          'Only the text is saved, never the audio. Recognition uses your '
          "device's speech service.",
          textAlign: TextAlign.center,
          style: PlanBTypography.paragraphSmRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        _VoiceOrangeButton(
          key: const Key('voice_allow_button'),
          label: state.isBusy ? 'Starting…' : 'Allow microphone',
          onPressed: state.isBusy ? null : onAllowMicrophone,
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        _VoiceOutlineButton(
          key: const Key('voice_not_now_button'),
          label: 'Not now',
          onPressed: onNotNow,
        ),
      ],
    );
  }

  Widget _buildListeningBody(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final boxSurface = theme.isDark
        ? colors.surfaceTertiaryDark
        : colors.surfaceTertiaryLight;

    return Column(
      key: const Key('voice_sheet_listening'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: colors.colorsError,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: PlanBPrimitives.spacing2),
            Expanded(
              child: Text(
                'Listening\u2026',
                style: PlanBTypography.displayBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
            ),
            Text(
              state.formattedElapsed,
              key: const Key('voice_elapsed_label'),
              style: PlanBTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        _VoiceWaveformBars(
          soundLevel: state.soundLevel,
          barColor: colors.sectionTaskDump,
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
          decoration: BoxDecoration(
            color: boxSurface,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.taskListBorderRadius,
            ),
          ),
          child: Text(
            state.hasTranscript ? state.transcript : 'Say a task\u2026',
            key: const Key('voice_live_transcript'),
            style: PlanBTypography.displaySemiBold.copyWith(
              color: state.hasTranscript
                  ? colors.textDefault
                  : colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _VoiceCircleIconButton(
              key: const Key('voice_cancel_button'),
              semanticLabel: 'Cancel voice capture',
              icon: Icons.close_rounded,
              size: PlanBPrimitives.size15, // 48 px
              backgroundColor: boxSurface,
              iconColor: colors.textDefault,
              onPressed: onCancelListening,
            ),
            const SizedBox(width: PlanBPrimitives.spacing5),
            _VoiceCircleIconButton(
              key: const Key('voice_stop_button'),
              semanticLabel: 'Stop listening',
              icon: Icons.stop_rounded,
              size: 64,
              iconSize: PlanBPrimitives.size10,
              backgroundColor: colors.sectionTaskDump,
              iconColor: colors.textOnBrand,
              onPressed: onStopListening,
            ),
            const SizedBox(width: PlanBPrimitives.spacing5),
            _VoiceCircleIconButton(
              key: const Key('voice_done_button'),
              semanticLabel: 'Finish listening and review',
              icon: Icons.check_rounded,
              size: PlanBPrimitives.size15, // 48 px
              backgroundColor: boxSurface,
              iconColor: state.hasTranscript
                  ? colors.textDefault
                  : colors.textSecondary,
              onPressed: onStopListening,
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Text(
          "Tap stop when you're done. Only text is kept.",
          textAlign: TextAlign.center,
          style: PlanBTypography.captionsRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewBody(BuildContext context) {
    final colors = context.planBColors;
    final canSave = state.hasTranscript;

    return Column(
      key: const Key('voice_sheet_review'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Review your dump task',
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing4,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.taskListBorderRadius,
            ),
            border: Border.all(color: colors.textDefault, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: reviewController != null
                    ? TextField(
                        key: const Key('voice_review_field'),
                        controller: reviewController,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.done,
                        style: PlanBTypography.displaySemiBold.copyWith(
                          color: colors.textDefault,
                        ),
                        cursorColor: colors.textDefault,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: PlanBPrimitives.spacing2,
                          ),
                        ),
                        onChanged: onReviewChanged,
                        onSubmitted: (_) {
                          if (canSave) onSaveToDump();
                        },
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: PlanBPrimitives.spacing2,
                        ),
                        child: Text(
                          state.transcript,
                          key: const Key('voice_review_field'),
                          style: PlanBTypography.displaySemiBold.copyWith(
                            color: colors.textDefault,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Icon(
                Icons.edit_outlined,
                size: PlanBPrimitives.size9,
                color: colors.textSecondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Edit anything we misheard before saving.',
          style: PlanBTypography.captionsRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        if (reviewExtras != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing3),
          reviewExtras!,
        ],
        const SizedBox(height: PlanBPrimitives.spacing5),
        _AdaptiveButtonPair(
          secondary: _VoiceOutlineButton(
            key: const Key('voice_record_again_button'),
            label: 'Record again',
            leadingIcon: Icons.mic_none_rounded,
            onPressed: onRecordAgain,
          ),
          primary: _VoiceOrangeButton(
            key: const Key('voice_save_button'),
            label: 'Save to Dump',
            onPressed: canSave ? onSaveToDump : null,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBody(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final kind = state.errorKind ?? VoiceDumpErrorKind.noSpeech;
    final circleSurface = theme.isDark
        ? colors.surfaceTertiaryDark
        : colors.surfaceTertiaryLight;

    final (title, body, icon) = switch (kind) {
      VoiceDumpErrorKind.noSpeech => (
        "We didn't catch that",
        'Try again somewhere quieter, or type the task instead.',
        Icons.mic_none_rounded,
      ),
      VoiceDumpErrorKind.permissionDenied => (
        'Microphone access is off',
        'Allow microphone and speech recognition in system settings to use '
            'Voice Dump. Typing still works anytime.',
        Icons.mic_off_outlined,
      ),
      VoiceDumpErrorKind.networkRequired => (
        'Voice needs a connection',
        'Speech recognition on this device needs an internet connection. '
            'Your typed Task Dump still works offline.',
        Icons.wifi_off_rounded,
      ),
      VoiceDumpErrorKind.unavailable => (
        "Voice input isn't available",
        "Speech recognition isn't supported on this device or browser. "
            'You can still type tasks anytime.',
        Icons.mic_off_outlined,
      ),
      VoiceDumpErrorKind.unknown => (
        "Couldn't start voice input",
        'Something interrupted speech recognition. Try again or type the '
            'task instead.',
        Icons.mic_off_outlined,
      ),
    };

    return Column(
      key: const Key('voice_sheet_error'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: circleSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: PlanBPrimitives.size11,
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        Text(
          title,
          textAlign: TextAlign.center,
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          body,
          textAlign: TextAlign.center,
          style: PlanBTypography.paragraphSmRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        if (settingsUnavailableHint &&
            kind == VoiceDumpErrorKind.permissionDenied) ...[
          const SizedBox(height: PlanBPrimitives.spacing3),
          Container(
            padding: const EdgeInsets.all(PlanBPrimitives.spacing3),
            decoration: BoxDecoration(
              color: circleSurface,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
            ),
            child: Text(
              'Allow microphone access from your browser address bar, then '
              'try again.',
              textAlign: TextAlign.center,
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textDefault,
              ),
            ),
          ),
        ],
        const SizedBox(height: PlanBPrimitives.spacing5),
        if (kind == VoiceDumpErrorKind.unavailable)
          _VoiceOrangeButton(
            key: const Key('voice_type_instead_button'),
            label: 'Type instead',
            onPressed: onTypeInstead,
          )
        else if (kind == VoiceDumpErrorKind.permissionDenied)
          _AdaptiveButtonPair(
            secondary: _VoiceOutlineButton(
              key: const Key('voice_type_instead_button'),
              label: 'Type instead',
              onPressed: onTypeInstead,
            ),
            primary: _VoiceOrangeButton(
              key: const Key('voice_open_settings_button'),
              label: 'Open Settings',
              leadingIcon: Icons.settings_outlined,
              onPressed: onOpenSettings,
            ),
          )
        else
          _AdaptiveButtonPair(
            secondary: _VoiceOutlineButton(
              key: const Key('voice_type_instead_button'),
              label: 'Type instead',
              onPressed: onTypeInstead,
            ),
            primary: _VoiceOrangeButton(
              key: const Key('voice_try_again_button'),
              label: 'Try again',
              leadingIcon: Icons.mic_none_rounded,
              onPressed: onTryAgain,
            ),
          ),
      ],
    );
  }
}

/// Renders a balanced 2-button row on normal text scales and stacks cleanly
/// when text scales up to 200% so labels never clip or overflow.
class _AdaptiveButtonPair extends StatelessWidget {
  const _AdaptiveButtonPair({required this.secondary, required this.primary});

  final Widget secondary;
  final Widget primary;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (textScale >= 1.45) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          primary,
          const SizedBox(height: PlanBPrimitives.spacing3),
          secondary,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: secondary),
        const SizedBox(width: PlanBPrimitives.spacing3),
        Expanded(child: primary),
      ],
    );
  }
}

class _VoiceWaveformBars extends StatelessWidget {
  const _VoiceWaveformBars({required this.soundLevel, required this.barColor});

  final double soundLevel;
  final Color barColor;

  static const List<double> _baseProfile = <double>[
    0.22,
    0.45,
    0.85,
    0.62,
    0.34,
    0.28,
    0.40,
    0.24,
    0.32,
    0.58,
    0.78,
    0.95,
    0.55,
    0.68,
    0.92,
    0.76,
    0.35,
    0.26,
    0.36,
    0.28,
    0.30,
    0.48,
    0.82,
    0.66,
    0.32,
  ];

  @override
  Widget build(BuildContext context) {
    final boost = 0.65 + (soundLevel.clamp(0.0, 1.0) * 0.55);
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < _baseProfile.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 4,
                height: (8 + (_baseProfile[i] * 40 * boost)).clamp(8.0, 48.0),
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.spacing1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VoiceCircleIconButton extends StatelessWidget {
  const _VoiceCircleIconButton({
    required this.semanticLabel,
    required this.icon,
    required this.size,
    required this.backgroundColor,
    required this.iconColor,
    required this.onPressed,
    this.iconSize = PlanBPrimitives.size9,
    super.key,
  });

  final String semanticLabel;
  final IconData icon;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: backgroundColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: Icon(icon, size: iconSize, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceOrangeButton extends StatelessWidget {
  const _VoiceOrangeButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final enabled = onPressed != null;
    return Material(
      color: enabled
          ? colors.sectionTaskDump
          : colors.sectionTaskDump.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBPrimitives.size15, // 48 px
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing3,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: PlanBPrimitives.size8,
                    color: colors.textOnBrand,
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: PlanBTypography.buttonDefault.copyWith(
                      color: colors.textOnBrand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceOutlineButton extends StatelessWidget {
  const _VoiceOutlineButton({
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Material(
      color: colors.surfaceDefault,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
        side: BorderSide(color: colors.borderTertiaryLight),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBPrimitives.size15, // 48 px
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing3,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: PlanBPrimitives.size8,
                    color: colors.textDefault,
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: PlanBTypography.buttonDefault.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
