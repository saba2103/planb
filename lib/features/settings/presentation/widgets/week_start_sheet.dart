import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';

/// Bottom sheet to choose the first day of the planning week. Returns the
/// chosen [WeekStart], or `null` when dismissed.
Future<WeekStart?> showWeekStartSheet(
  BuildContext context, {
  required WeekStart selected,
}) {
  final colors = context.planBColors;
  return showModalBottomSheet<WeekStart>(
    context: context,
    backgroundColor: colors.surfaceDefault,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PlanBPrimitives.border12),
      ),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(PlanBPrimitives.spacing5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Week starts on',
              style: PlanBTypography.h6.copyWith(color: colors.textDefault),
            ),
            const SizedBox(height: PlanBPrimitives.spacing1),
            Text(
              'Used for week charts, the weekly review and new-week planning.',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            SettingsSectionGroup(
              children: [
                for (final option in WeekStart.values) ...[
                  if (option != WeekStart.values.first) const SettingsDivider(),
                  SettingsRowTile(
                    key: Key('week_start_option_${option.key}'),
                    title: option.label,
                    trailing: PlanBRadioIndicator(selected: option == selected),
                    onTap: () => Navigator.of(sheetContext).pop(option),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
