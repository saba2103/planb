import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/planb_task_type_icon.dart';

/// Compact horizontal strip above the Calendar hour grid displaying untimed
/// ("Anytime") tasks for the selected day.
class CalendarAnytimeStrip extends StatelessWidget {
  const CalendarAnytimeStrip({
    required this.tasks,
    required this.untimedTotalMin,
    required this.onTaskTap,
    super.key,
  });

  final List<DayTask> tasks;
  final int untimedTotalMin;
  final ValueChanged<DayTask> onTaskTap;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final theme = context.planB;
    final colors = theme.colors;

    return Container(
      key: const Key('calendar_anytime_strip'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing2),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight2,
        border: Border.symmetric(
          horizontal: BorderSide(color: colors.borderDefault),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing5,
            ),
            child: Row(
              children: [
                Text(
                  'ANYTIME',
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
                Text(
                  '${formatDurationLower(untimedTotalMin)} unplaced',
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: colors.textBrand,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing5,
            ),
            child: Row(
              children: [
                for (var i = 0; i < tasks.length; i++) ...[
                  if (i > 0) const SizedBox(width: PlanBPrimitives.spacing2),
                  _AnytimeTaskChip(
                    task: tasks[i],
                    onTap: () => onTaskTap(tasks[i]),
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

class _AnytimeTaskChip extends StatelessWidget {
  const _AnytimeTaskChip({required this.task, required this.onTap});

  final DayTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final dotColor = LabelColour.resolveOrNoLabel(
      task.label?.colourKey,
      theme.brightness,
    );
    final durationText = formatDurationUpper(task.durationMin);

    return Semantics(
      button: true,
      label: '${task.title}, $durationText, Anytime, ${task.kind.label}',
      child: InkWell(
        key: Key('calendar_anytime_task_${task.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
            border: Border.all(color: colors.borderTertiaryLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: PlanBPrimitives.size2,
                height: PlanBPrimitives.size2,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  task.title,
                  style: PlanBTypography.bodySemiBold.copyWith(
                    color: colors.textDefault,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              PlanBTaskTypeIcon(kind: task.kind, size: PlanBPrimitives.size7),
              const SizedBox(width: PlanBPrimitives.spacing1),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing2,
                  vertical: PlanBPrimitives.spacing1 / 2,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceSecondary,
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
                child: Text(
                  durationText,
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
