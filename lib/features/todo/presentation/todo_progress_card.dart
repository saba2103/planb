import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/todo/domain/todo_progress.dart';

/// Today's todo progress card (Figma R3 Progress `2197:78701`):
/// "2 of 4 done · 2 to go today", a progress bar and a calm stage line.
class TodoProgressCard extends StatelessWidget {
  const TodoProgressCard({required this.progress, super.key});

  final TodoProgress progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('todo_progress_card'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing4,
        vertical: PlanBPrimitives.spacing3,
      ),
      decoration: BoxDecoration(
        color: colors.sectionTodo.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PlanBPrimitives.spacing2,
            children: [
              Text(
                progress.headline,
                key: const Key('todo_progress_headline'),
                style: PlanBTypography.displayBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              Text(
                progress.toGoLabel,
                key: const Key('todo_progress_to_go'),
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          ClipRRect(
            borderRadius: BorderRadius.circular(PlanBPrimitives.spacing1),
            child: SizedBox(
              height: PlanBPrimitives.spacing2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: colors.surfaceSecondary),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.fraction,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.sectionTodo,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.spacing1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            progress.message,
            key: const Key('todo_progress_message'),
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
