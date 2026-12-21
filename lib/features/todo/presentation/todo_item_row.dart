import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_options_menu.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_when_chips.dart';

enum _TodoRowMenuAction { edit, delete }

/// Single checklist row matching Figma Molecules/Todo Task Item.
///
/// Supports:
/// - Checkbox tap to toggle `done_at` (with overdue red border when unticked
///   and before today).
/// - Inline title and when edit triggered from the `⋮` menu (`Edit`).
/// - Small when tag next to the title when the todo has a when slot.
/// - Soft delete triggered from the `⋮` menu (`Delete`).
/// - Long-press drag (`LongPressDraggable<TodoModel>`) onto another date group.
class TodoItemRow extends StatefulWidget {
  const TodoItemRow({
    required this.todo,
    required this.isOverdue,
    required this.isEditing,
    required this.onToggleDone,
    required this.onStartEdit,
    required this.onCommitEdit,
    required this.onCancelEdit,
    required this.onDelete,
    this.onDragStarted,
    this.onDragEnded,
    super.key,
  });

  final TodoModel todo;
  final bool isOverdue;
  final bool isEditing;
  final VoidCallback onToggleDone;
  final VoidCallback onStartEdit;
  final void Function(String title, TodoWhenSlot? whenSlot) onCommitEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onDelete;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnded;

  @override
  State<TodoItemRow> createState() => _TodoItemRowState();
}

class _TodoItemRowState extends State<TodoItemRow> {
  TextEditingController? _editController;
  FocusNode? _editFocusNode;
  TodoWhenSlot? _editWhen;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _initEditControllers();
    }
  }

  @override
  void didUpdateWidget(covariant TodoItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEditing && !oldWidget.isEditing) {
      _initEditControllers();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _editFocusNode?.requestFocus();
        }
      });
    } else if (!widget.isEditing && oldWidget.isEditing) {
      _disposeEditControllers();
    }
  }

  void _initEditControllers() {
    _editController?.dispose();
    _editFocusNode?.dispose();
    _editController = TextEditingController(text: widget.todo.title);
    _editController!.selection = TextSelection.collapsed(
      offset: widget.todo.title.length,
    );
    _editFocusNode = FocusNode();
    _editWhen = widget.todo.whenSlot;
  }

  void _disposeEditControllers() {
    _editController?.dispose();
    _editController = null;
    _editFocusNode?.dispose();
    _editFocusNode = null;
  }

  @override
  void dispose() {
    _disposeEditControllers();
    super.dispose();
  }

  void _submitEdit() {
    final text = _editController?.text.trim() ?? '';
    if (text.isEmpty) {
      widget.onCancelEdit();
      return;
    }
    widget.onCommitEdit(text, _editWhen);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEditing) {
      return _buildInlineEditor(context);
    }

    final row = _buildRowContent(context);
    return LongPressDraggable<TodoModel>(
      key: Key('todo_draggable_${widget.todo.id}'),
      data: widget.todo,
      onDragStarted: widget.onDragStarted,
      onDragEnd: (_) => widget.onDragEnded?.call(),
      onDraggableCanceled: (_, _) => widget.onDragEnded?.call(),
      feedback: Material(
        color: Colors.transparent,
        child: _TodoDragFeedback(
          title: widget.todo.title,
          isOverdue: widget.isOverdue,
          isDone: widget.todo.isDone,
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: row),
      child: row,
    );
  }

  Widget _buildRowContent(BuildContext context) {
    final colors = context.planBColors;
    final todo = widget.todo;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: PlanBPrimitives.size16),
      child: Row(
        children: [
          Semantics(
            checked: todo.isDone,
            button: true,
            label: todo.isDone
                ? 'Mark ${todo.title} not done'
                : widget.isOverdue
                ? 'Mark overdue todo ${todo.title} done'
                : 'Mark ${todo.title} done',
            child: InkWell(
              key: Key('todo_checkbox_${todo.id}'),
              onTap: widget.onToggleDone,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: SizedBox(
                width: PlanBPrimitives.size16,
                height: PlanBPrimitives.size16,
                child: Center(
                  child: _TodoCheckboxGlyph(
                    isDone: todo.isDone,
                    isOverdue: widget.isOverdue,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: PlanBPrimitives.spacing2,
                    runSpacing: PlanBPrimitives.spacing1,
                    children: [
                      Text(
                        todo.title,
                        style: PlanBTypography.bodyRegular.copyWith(
                          color: todo.isDone
                              ? colors.textSecondary
                              : colors.textDefault,
                          decoration: todo.isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: colors.textSecondary,
                        ),
                      ),
                      if (todo.whenSlot != null)
                        TodoWhenTag(
                          key: Key('todo_when_tag_${todo.id}'),
                          slot: todo.whenSlot!,
                        ),
                    ],
                  ),
                  if (widget.isOverdue && !todo.isDone) ...[
                    const SizedBox(height: PlanBPrimitives.spacing1),
                    Text(
                      'Overdue',
                      key: Key('todo_overdue_indicator_${todo.id}'),
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: colors.textError,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          PlanBOptionsMenu<_TodoRowMenuAction>(
            key: Key('todo_menu_${todo.id}'),
            semanticLabel: 'More options for ${todo.title}',
            items: const [
              PlanBOptionsMenuItem<_TodoRowMenuAction>(
                value: _TodoRowMenuAction.edit,
                label: 'Edit',
                icon: Icons.edit_outlined,
              ),
              PlanBOptionsMenuItem<_TodoRowMenuAction>(
                value: _TodoRowMenuAction.delete,
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                isDestructive: true,
              ),
            ],
            onSelected: (action) {
              switch (action) {
                case _TodoRowMenuAction.edit:
                  widget.onStartEdit();
                case _TodoRowMenuAction.delete:
                  widget.onDelete();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInlineEditor(BuildContext context) {
    final colors = context.planBColors;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): widget.onCancelEdit,
      },
      child: Container(
        key: Key('todo_inline_editor_${widget.todo.id}'),
        margin: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing1),
        padding: const EdgeInsets.only(left: PlanBPrimitives.spacing3),
        decoration: BoxDecoration(
          color: colors.surfaceTertiaryLight,
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
          border: Border.all(color: colors.sectionTodo),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: Key('todo_edit_field_${widget.todo.id}'),
                    controller: _editController,
                    focusNode: _editFocusNode,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: colors.textDefault,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Todo title',
                      hintStyle: PlanBTypography.bodyRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: PlanBPrimitives.spacing3,
                      ),
                    ),
                    onSubmitted: (_) => _submitEdit(),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Save todo edit',
                  child: InkWell(
                    key: Key('todo_edit_save_${widget.todo.id}'),
                    onTap: _submitEdit,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.buttonBorderRadius,
                    ),
                    child: SizedBox(
                      width: PlanBMetrics.layoutMinTapTarget,
                      height: PlanBMetrics.layoutMinTapTarget,
                      child: Icon(
                        Icons.check_rounded,
                        size: PlanBPrimitives.size9,
                        color: colors.sectionTodo,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Cancel todo edit',
                  child: InkWell(
                    key: Key('todo_edit_cancel_${widget.todo.id}'),
                    onTap: widget.onCancelEdit,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.buttonBorderRadius,
                    ),
                    child: SizedBox(
                      width: PlanBMetrics.layoutMinTapTarget,
                      height: PlanBMetrics.layoutMinTapTarget,
                      child: Icon(
                        Icons.close_rounded,
                        size: PlanBPrimitives.size9,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(
                right: PlanBPrimitives.spacing3,
                bottom: PlanBPrimitives.spacing1,
              ),
              child: TodoWhenChips(
                key: Key('todo_edit_when_${widget.todo.id}'),
                showPrompt: false,
                selected: _editWhen,
                onChanged: (next) => setState(() => _editWhen = next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoCheckboxGlyph extends StatelessWidget {
  const _TodoCheckboxGlyph({required this.isDone, required this.isOverdue});

  final bool isDone;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final borderColor = isDone
        ? colors.iconDefault
        : isOverdue
        ? colors.textError
        : colors.iconDefault;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: PlanBPrimitives.size9,
      height: PlanBPrimitives.size9,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border7),
        border: Border.all(color: borderColor, width: PlanBPrimitives.border3),
      ),
      child: isDone
          ? Center(
              child: Icon(
                Icons.check_rounded,
                size: PlanBPrimitives.size6,
                color: colors.iconDefault,
              ),
            )
          : null,
    );
  }
}

class _TodoDragFeedback extends StatelessWidget {
  const _TodoDragFeedback({
    required this.title,
    required this.isOverdue,
    required this.isDone,
  });

  final String title;
  final bool isOverdue;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceDefault,
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
          border: Border.all(color: colors.sectionTodo, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: PlanBPrimitives.primaryNeutral1000.withValues(alpha: 0.16),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TodoCheckboxGlyph(isDone: isDone, isOverdue: isOverdue),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlanBTypography.bodyMedium.copyWith(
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
