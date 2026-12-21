import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/presentation/pickers/task_duration_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Optional "How did it go?" check-in inside Task Detail (R2, Figma
/// `2196:78774`). Leaving it empty means the task counts as completed.
class TaskDetailCheckinBlock extends StatelessWidget {
  const TaskDetailCheckinBlock({
    required this.checkin,
    required this.plannedDurationMin,
    required this.onRecord,
    required this.onClear,
    super.key,
  });

  /// Current answer, or `null` when there is no check-in.
  final TaskCheckinModel? checkin;
  final int plannedDurationMin;
  final void Function(CheckinOutcome outcome, {int? actualDurationMin})
  onRecord;
  final VoidCallback onClear;

  Future<void> _pickRanOver(BuildContext context) async {
    final initial =
        checkin?.actualDurationMin ??
        (plannedDurationMin + 15).clamp(1, kMaxTaskDurationMin);
    final picked = await showPlanBAdaptiveSheet<int>(
      context: context,
      builder: (_) => TaskDurationPickerSheet(initialDurationMin: initial),
    );
    if (picked == null || picked <= 0) return;
    onRecord(CheckinOutcome.ranOver, actualDurationMin: picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final answer = checkin == null || checkin!.isDeleted
        ? null
        : checkin!.outcome;
    final ranOverLabel =
        answer == CheckinOutcome.ranOver && checkin!.actualDurationMin != null
        ? 'Ran over · ${formatDurationLower(checkin!.actualDurationMin!)}'
        : 'Ran over…';

    return Container(
      key: const Key('task_detail_checkin_block'),
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'How did it go?',
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              Text(
                'Optional',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            'Leave it and it counts as completed. A tap here makes your '
            'Charts and duration hints more accurate.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PlanBChipSm(
                key: const Key('task_detail_checkin_as_planned'),
                label: 'As planned',
                leadingIcon: Icons.check_rounded,
                selected: answer == CheckinOutcome.asPlanned,
                onTap: () => onRecord(CheckinOutcome.asPlanned),
              ),
              PlanBChipSm(
                key: const Key('task_detail_checkin_skipped'),
                label: 'Skipped',
                selected: answer == CheckinOutcome.skipped,
                onTap: () => onRecord(CheckinOutcome.skipped),
              ),
              PlanBChipSm(
                key: const Key('task_detail_checkin_ran_over'),
                label: ranOverLabel,
                selected: answer == CheckinOutcome.ranOver,
                onTap: () => _pickRanOver(context),
              ),
              if (answer != null)
                Semantics(
                  button: true,
                  label: 'Clear answer',
                  excludeSemantics: true,
                  child: InkWell(
                    key: const Key('task_detail_checkin_clear'),
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border100,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PlanBMetrics.layoutMinTapTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing2,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            'Clear answer',
                            style: PlanBTypography.captionsMedium.copyWith(
                              color: colors.textBrand,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
