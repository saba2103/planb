import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';

/// Soft-error banner shown at the top of the Todo list when overdue items
/// exist, matching Figma `PlanB/Todo-Overdue` (`2180:73073`).
///
/// Displays `"<N> overdue · from <oldest date> · Show"` and scrolls to the
/// oldest overdue date group on tap.
class TodoOverdueBanner extends StatelessWidget {
  const TodoOverdueBanner({
    required this.overdueCount,
    required this.oldestOverdueDate,
    required this.today,
    required this.onTapShow,
    super.key,
  });

  final int overdueCount;
  final DateTime oldestOverdueDate;
  final DateTime today;
  final VoidCallback onTapShow;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final oldestLabel = formatTodoShortDate(oldestOverdueDate, today);

    return Semantics(
      button: true,
      label:
          '$overdueCount overdue from $oldestLabel. '
          'Tap to scroll to oldest overdue group.',
      child: Material(
        color: colors.colorsErrorLight,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        child: InkWell(
          key: const Key('todo_overdue_banner'),
          onTap: onTapShow,
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing3,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: PlanBPrimitives.size7,
                    color: colors.textError,
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: PlanBPrimitives.spacing2,
                      runSpacing: PlanBPrimitives.spacing1,
                      children: [
                        Text(
                          '$overdueCount overdue',
                          style: PlanBTypography.bodyBold.copyWith(
                            color: colors.textError,
                          ),
                        ),
                        Text(
                          'from $oldestLabel',
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textDefault,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Text(
                    'Show',
                    style: PlanBTypography.captionsMedium.copyWith(
                      color: colors.textError,
                      fontWeight: FontWeight.w600,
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
