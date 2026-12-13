import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';

/// Step 6 of 8 — Sleep bedtime & wake-up schedule matching Figma
/// `PlanB/Onboarding-Sleep` (`2178:71294`).
class OnboardingSleepStep extends StatelessWidget {
  const OnboardingSleepStep({
    required this.sleep,
    required this.sleepLabelColourKey,
    required this.onBedtimeChanged,
    required this.onWakeTimeChanged,
    super.key,
  });

  final OnboardingSleepDraft sleep;
  final String? sleepLabelColourKey;
  final ValueChanged<int> onBedtimeChanged;
  final ValueChanged<int> onWakeTimeChanged;

  Future<void> _pickTime(
    BuildContext context, {
    required int currentMinute,
    required ValueChanged<int> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinute ~/ 60,
        minute: currentMinute % 60,
      ),
    );
    if (picked != null) {
      onPicked(picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final swatchColour = LabelColour.resolveOrNoLabel(
      sleepLabelColourKey ?? LabelColour.green.key,
      theme.brightness,
    );
    final previewSurface = theme.isDark
        ? colors.colorsSuccessLight
        : colors.colorsSuccessLight;
    final durationShort = formatDurationLower(sleep.durationMin);
    final durationLong = formatDurationLong(sleep.durationMin);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'When do you usually sleep?',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'We\u2019ll add it as a repeating Fixed task. You can change it '
          'later.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Row(
          children: [
            Expanded(
              child: _SleepTimeCard(
                key: const Key('onboarding_sleep_bedtime_card'),
                icon: Icons.nightlight_outlined,
                label: 'Bedtime',
                timeText: sleep.formattedBedtime,
                onTap: () => _pickTime(
                  context,
                  currentMinute: sleep.bedtimeMinute,
                  onPicked: onBedtimeChanged,
                ),
              ),
            ),
            const SizedBox(width: PlanBPrimitives.spacing3),
            Expanded(
              child: _SleepTimeCard(
                key: const Key('onboarding_sleep_wake_card'),
                icon: Icons.wb_sunny_outlined,
                label: 'Wake up',
                timeText: sleep.formattedWakeTime,
                onTap: () => _pickTime(
                  context,
                  currentMinute: sleep.wakeMinute,
                  onPicked: onWakeTimeChanged,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        if (!sleep.isValid)
          Container(
            padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
            decoration: BoxDecoration(
              color: colors.colorsErrorLight,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
              border: Border.all(color: colors.borderError),
            ),
            child: Text(
              'Bedtime and wake up can\u2019t be the same time.',
              style: PlanBTypography.paragraphSmMedium.copyWith(
                color: colors.textError,
              ),
            ),
          )
        else
          Container(
            key: const Key('onboarding_sleep_preview_card'),
            padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
            decoration: BoxDecoration(
              color: previewSurface,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
              border: Border.all(
                color: theme.isDark
                    ? colors.borderDefault
                    : colors.colorsSuccessLight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: PlanBPrimitives.size4,
                      height: PlanBPrimitives.size4,
                      decoration: BoxDecoration(
                        color: swatchColour,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border5,
                        ),
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Expanded(
                      child: Text(
                        'Sleep \u00B7 $durationShort \u00B7 Fixed \u00B7 Daily',
                        style: PlanBTypography.bodyBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Text(
                  sleep.crossesMidnight
                      ? 'Sleep crosses midnight, so all $durationLong count on '
                            'the day you wake up.'
                      : 'Counts on the same day, from '
                            '${formatMinuteOfDay(sleep.bedtimeMinute)} to '
                            '${formatMinuteOfDay(sleep.wakeMinute)}.',
                  style: PlanBTypography.paragraphSmRegular.copyWith(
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

class _SleepTimeCard extends StatelessWidget {
  const _SleepTimeCard({
    required this.icon,
    required this.label,
    required this.timeText,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String timeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: '$label: $timeText. Tap to change.',
      child: Material(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
              border: Border.all(color: colors.borderTertiaryLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: PlanBPrimitives.size10,
                  color: colors.iconDefault,
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Text(
                  label,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    timeText,
                    style: PlanBTypography.h6.copyWith(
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
