import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';

/// Sheet for selecting a per-task reminder offset (`Off`, `At start`, `5`,
/// `10`, `15`, `30`, `60` min before).
///
/// Sentinel wrapper [TaskReminderSelection] distinguishes dismissing the sheet
/// (`null`) from choosing "Off" (`TaskReminderSelection(null)`).
@immutable
class TaskReminderSelection {
  const TaskReminderSelection(this.offsetMin);

  final int? offsetMin;
}

class TaskReminderPickerSheet extends StatelessWidget {
  const TaskReminderPickerSheet({required this.selectedOffsetMin, super.key});

  final int? selectedOffsetMin;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return SingleChildScrollView(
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
              width: PlanBPrimitives.size14,
              height: PlanBPrimitives.spacing1,
              decoration: BoxDecoration(
                color: colors.borderDisabled,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
              ),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Text(
            'Remind me',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            'Local reminder before this task starts.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceDefault,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
              border: Border.all(color: colors.borderTertiaryLight),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < kTaskReminderOptions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: PlanBPrimitives.border2,
                      thickness: PlanBPrimitives.border2,
                      color: colors.borderDefault,
                    ),
                  _ReminderRow(
                    label: formatReminderOptionLabel(kTaskReminderOptions[i]),
                    selected: selectedOffsetMin == kTaskReminderOptions[i],
                    onTap: () => Navigator.of(context)
                        .pop(TaskReminderSelection(kTaskReminderOptions[i])),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing4,
              vertical: PlanBPrimitives.spacing3,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
                PlanBRadioIndicator(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Brand-blue circular radio indicator matching Figma's Label, Repeat, and
/// Edit Scope sheets.
class PlanBRadioIndicator extends StatelessWidget {
  const PlanBRadioIndicator({required this.selected, super.key});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? colors.surfaceBrand : colors.borderDisabled,
          width: PlanBPrimitives.border4,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.surfaceBrand,
                ),
              ),
            )
          : null,
    );
  }
}
