import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_toggle.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// R7 "Countdown & nudges" (Figma `2198:78710`): countdown format picker and
/// the four nudge toggles, wired to the P11 `profiles` fields.
class CountdownNudgesSection extends ConsumerWidget {
  const CountdownNudgesSection({super.key, this.showTitle = true});

  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final settings = ref.watch(currentNudgeSettingsProvider);
    final actions = ref.read(settingsActionsControllerProvider.notifier);

    Widget toggleRow({
      required String id,
      required String title,
      required String subtitle,
      required bool value,
      required Future<String?> Function(bool) onChanged,
    }) {
      return SettingsRowTile(
        key: Key('settings_row_$id'),
        title: title,
        subtitle: subtitle,
        trailing: PlanBToggle(
          key: Key('settings_toggle_$id'),
          value: value,
          semanticLabel: title,
          onChanged: (enabled) => unawaited(onChanged(enabled)),
        ),
      );
    }

    return Column(
      key: const Key('settings_countdown_nudges'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsSectionGroup(
          title: showTitle ? 'Countdown & nudges' : null,
          children: [
            Padding(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Countdown format',
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  _CountdownFormatControl(
                    selected: settings.countdownFormat,
                    onSelected: (format) =>
                        unawaited(actions.updateCountdownFormat(format)),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Text(
                    'Decimal keeps the pressure on. Either way it goes quiet '
                    'after your last Fixed task.',
                    style: PlanBTypography.captionsRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        SettingsSectionGroup(
          children: [
            toggleRow(
              id: 'evening_dump',
              title: 'Evening brain dump',
              subtitle:
                  '30 min before your Sleep task: “Anything on your '
                  'mind for tomorrow?”',
              value: settings.eveningDumpEnabled,
              onChanged: actions.updateEveningDumpEnabled,
            ),
            toggleRow(
              id: 'new_week',
              title: 'New-week planning',
              subtitle: '${settings.weekStart.label}s and the 1st of the month',
              value: settings.newWeekPromptEnabled,
              onChanged: actions.updateNewWeekPromptEnabled,
            ),
            toggleRow(
              id: 'checkin',
              title: 'How did it go?',
              subtitle: 'Optional check-in on past Flexible tasks',
              value: settings.checkinEnabled,
              onChanged: actions.updateCheckinEnabled,
            ),
            toggleRow(
              id: 'slack_note',
              title: 'Slack note',
              subtitle: 'When less than 1h is left unplanned',
              value: settings.slackNoteEnabled,
              onChanged: actions.updateSlackNoteEnabled,
            ),
          ],
        ),
      ],
    );
  }
}

class _CountdownFormatControl extends StatelessWidget {
  const _CountdownFormatControl({
    required this.selected,
    required this.onSelected,
  });

  final CountdownFormat selected;
  final ValueChanged<CountdownFormat> onSelected;

  // Sample values from Figma `2198:78714`; a preview, not the live clock.
  static String _sample(CountdownFormat format) => switch (format) {
    CountdownFormat.decimal => '16.78631',
    CountdownFormat.hm => '16h 47m',
    CountdownFormat.off => '—',
  };

  static String _caption(CountdownFormat format) => switch (format) {
    CountdownFormat.decimal => 'Decimal · default',
    CountdownFormat.hm => 'Hours & min',
    CountdownFormat.off => 'Off',
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final trackBg = theme.isDark
        ? colors.surfaceDefault
        : colors.surfaceTertiaryLight;
    final selectedBg = theme.isDark
        ? colors.surfaceTertiaryLight
        : colors.surfaceDefault;

    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(PlanBPrimitives.size2),
      ),
      child: Row(
        children: [
          for (final format in CountdownFormat.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: format == selected,
                label: 'Countdown format ${format.label}',
                excludeSemantics: true,
                child: InkWell(
                  key: Key('settings_countdown_format_${format.key}'),
                  onTap: () => onSelected(format),
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    constraints: const BoxConstraints(
                      minHeight: PlanBMetrics.layoutMinTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing1,
                      vertical: PlanBPrimitives.spacing2,
                    ),
                    decoration: BoxDecoration(
                      color: format == selected
                          ? selectedBg
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border8,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _sample(format),
                          textAlign: TextAlign.center,
                          style: PlanBTypography.bodySemiBold.copyWith(
                            color: format == selected
                                ? colors.textDefault
                                : colors.textSecondary,
                          ),
                        ),
                        Text(
                          _caption(format),
                          textAlign: TextAlign.center,
                          style: PlanBTypography.captionsRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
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
