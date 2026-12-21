import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/todo_rules.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_item_row.dart';

/// Collapsible date group for todos matching Figma Molecules/Todo Date Header
/// + Todo Task Item list.
///
/// Acts as a [DragTarget<TodoModel>] so dragging any todo from another date
/// group onto this section updates that todo's date.
class TodoDateSection extends StatelessWidget {
  const TodoDateSection({
    required this.group,
    required this.today,
    required this.isCollapsed,
    required this.editingTodoId,
    required this.onToggleCollapse,
    required this.onToggleTodoDone,
    required this.onStartEditTodo,
    required this.onCommitEditTodo,
    required this.onCancelEditTodo,
    required this.onDeleteTodo,
    required this.onDropTodo,
    this.onDragStarted,
    this.onDragEnded,
    super.key,
  });

  final TodoDateGroup group;
  final DateTime today;
  final bool isCollapsed;
  final String? editingTodoId;
  final VoidCallback onToggleCollapse;
  final ValueChanged<TodoModel> onToggleTodoDone;
  final ValueChanged<TodoModel> onStartEditTodo;
  final void Function(TodoModel todo, String nextTitle, TodoWhenSlot? whenSlot)
  onCommitEditTodo;
  final VoidCallback onCancelEditTodo;
  final ValueChanged<TodoModel> onDeleteTodo;
  final ValueChanged<TodoModel> onDropTodo;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnded;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final heading = group.headingFor(today);

    return DragTarget<TodoModel>(
      key: Key('todo_date_drop_${group.dateKey}'),
      onWillAcceptWithDetails: (details) =>
          !isSameCalendarDate(details.data.date, group.date),
      onAcceptWithDetails: (details) => onDropTodo(details.data),
      builder: (context, candidateData, rejectedData) {
        final isDropHover = candidateData.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: isDropHover
                ? colors.sectionTodo.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.taskListBorderRadius,
            ),
            border: isDropHover
                ? Border.all(
                    color: colors.sectionTodo,
                    width: PlanBPrimitives.border3,
                  )
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: isCollapsed ? 'Expand $heading' : 'Collapse $heading',
                child: InkWell(
                  key: Key('todo_date_header_${group.dateKey}'),
                  onTap: onToggleCollapse,
                  borderRadius: BorderRadius.circular(
                    PlanBMetrics.buttonBorderRadius,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: PlanBPrimitives.size16,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: PlanBPrimitives.spacing1,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              heading,
                              style: PlanBTypography.displayMedium.copyWith(
                                color: group.isOverdue
                                    ? colors.textError
                                    : colors.textDefault,
                              ),
                            ),
                          ),
                          if (isCollapsed) ...[
                            const SizedBox(width: PlanBPrimitives.spacing2),
                            Text(
                              '${group.todos.length}',
                              style: PlanBTypography.captionsMedium.copyWith(
                                color: group.isOverdue
                                    ? colors.textError
                                    : colors.textSecondary,
                              ),
                            ),
                          ],
                          SizedBox(
                            width: PlanBPrimitives.size16,
                            height: PlanBPrimitives.size16,
                            child: Center(
                              child: Icon(
                                isCollapsed
                                    ? Icons.keyboard_arrow_down_rounded
                                    : Icons.keyboard_arrow_up_rounded,
                                size: PlanBPrimitives.size10,
                                color: colors.iconDefault,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (!isCollapsed)
                for (final todo in group.todos)
                  TodoItemRow(
                    key: ValueKey<String>(todo.id),
                    todo: todo,
                    isOverdue: isTodoOverdue(todo, today),
                    isEditing: editingTodoId == todo.id,
                    onToggleDone: () => onToggleTodoDone(todo),
                    onStartEdit: () => onStartEditTodo(todo),
                    onCommitEdit: (nextTitle, whenSlot) =>
                        onCommitEditTodo(todo, nextTitle, whenSlot),
                    onCancelEdit: onCancelEditTodo,
                    onDelete: () => onDeleteTodo(todo),
                    onDragStarted: onDragStarted,
                    onDragEnded: onDragEnded,
                  ),
            ],
          ),
        );
      },
    );
  }
}
