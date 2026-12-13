import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

/// Warning banner displayed when today's planned tasks exceed 24 hours,
/// matching Figma Home-Over24h (`2180:72619`).
class HomeOverBudgetBanner extends StatelessWidget {
  const HomeOverBudgetBanner({
    required this.snapshot,
    required this.onTaskTap,
    super.key,
  });

  final HomeDaySnapshot snapshot;
  final ValueChanged<DayTask> onTaskTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final overByText = formatDurationLower(snapshot.budget.overByMin);
    final plannedText = formatDurationLower(snapshot.budget.plannedMin);
    final hasFlexible = snapshot.flexibleTasks.isNotEmpty;

    return Container(
      key: const Key('home_over_budget_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.colorsErrorLight,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: PlanBPrimitives.size8,
                color: colors.colorsError,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  'Over by $overByText',
                  style: PlanBTypography.displayBold.copyWith(
                    color: colors.textError,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            hasFlexible
                ? "You've planned $plannedText today. Available shows 0h. "
                      'Move or shorten a Flexible task:'
                : "You've planned $plannedText today. Available shows 0h.",
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textDefault,
            ),
          ),
          if (hasFlexible) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            Wrap(
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                for (final task in snapshot.flexibleTasks)
                  _FlexibleSuggestionChip(
                    task: task,
                    brightness: theme.brightness,
                    onTap: () => onTaskTap(task),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FlexibleSuggestionChip extends StatelessWidget {
  const _FlexibleSuggestionChip({
    required this.task,
    required this.brightness,
    required this.onTap,
  });

  final DayTask task;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final dotColor = LabelColour.resolveOrNoLabel(
      task.label?.colourKey,
      brightness,
    );
    final label = '${task.title} · ${formatDurationLower(task.durationMin)}';

    return Semantics(
      button: true,
      label: 'Edit flexible task $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing2,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceDefault,
                border: Border.all(color: colors.borderDisabled),
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: PlanBPrimitives.size1,
                    height: PlanBPrimitives.size1,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Flexible(
                    child: Text(
                      label,
                      style: PlanBTypography.captionsMedium.copyWith(
                        color: colors.textDefault,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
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
