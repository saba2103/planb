import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_options_menu.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_widgets.dart';

enum _DumpRowAction { addToCalendar, edit, setDuration, clearDuration, delete }

/// A single active Task Dump row matching Figma `Dump Item` (`2157:49366` /
/// `2157:49384` / `2182:73846`).
///
/// Features:
/// - Leading 48px calendar-add tap target (one-tap "Add to Calendar"; shows an
///   orange mic glyph when highlighted right after a Voice Dump capture).
/// - Title + `"Added on 12 Mar"` (or `"Added just now · by voice"`) metadata.
/// - Trailing `⋮` options menu (`Add to Calendar`, `Edit`, `Set duration` /
///   `Change duration`, `Clear duration` when set, `Delete`).
/// - Inline edit mode with Enter/Save and Escape/Cancel.
class DumpItemRow extends StatefulWidget {
  const DumpItemRow({
    required this.item,
    required this.addedSubtitle,
    required this.isEditing,
    required this.onAddToCalendar,
    required this.onStartEdit,
    required this.onCommitEdit,
    required this.onCancelEdit,
    required this.onDelete,
    this.onSetDuration,
    this.onClearDuration,
    this.isHighlighted = false,
    this.today,
    super.key,
  });

  final DumpTaskModel item;

  /// When set, rows with a by-when date show a [DumpByWhenTag].
  final DateTime? today;
  final String addedSubtitle;
  final bool isEditing;
  final bool isHighlighted;
  final VoidCallback onAddToCalendar;
  final VoidCallback onStartEdit;
  final ValueChanged<String> onCommitEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onDelete;

  /// Opens the duration picker (Q38). Hidden from the menu when `null`.
  final VoidCallback? onSetDuration;

  /// Clears the optional duration. Shown only when one is set.
  final VoidCallback? onClearDuration;

  @override
  State<DumpItemRow> createState() => _DumpItemRowState();
}

class _DumpItemRowState extends State<DumpItemRow> {
  TextEditingController? _editController;
  FocusNode? _editFocusNode;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _initEditor();
    }
  }

  @override
  void didUpdateWidget(covariant DumpItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEditing && !oldWidget.isEditing) {
      _initEditor();
    } else if (!widget.isEditing && oldWidget.isEditing) {
      _disposeEditor();
    }
  }

  void _initEditor() {
    _editController?.dispose();
    _editFocusNode?.dispose();
    _editController = TextEditingController(text: widget.item.title);
    _editFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _editFocusNode?.requestFocus();
      }
    });
  }

  void _disposeEditor() {
    _editController?.dispose();
    _editController = null;
    _editFocusNode?.dispose();
    _editFocusNode = null;
  }

  @override
  void dispose() {
    _disposeEditor();
    super.dispose();
  }

  void _submitEdit() {
    final next = _editController?.text.trim() ?? '';
    if (next.isEmpty) {
      widget.onCancelEdit();
      return;
    }
    widget.onCommitEdit(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final isVoiceHighlight =
        widget.isHighlighted && widget.item.source == DumpTaskSource.voice;

    final rowContent = widget.isEditing
        ? _buildEditingRow(colors)
        : _buildDisplayRow(colors, isVoiceHighlight: isVoiceHighlight);

    if (isVoiceHighlight) {
      return AnimatedContainer(
        key: Key('dump_row_${widget.item.id}'),
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing2,
          vertical: PlanBPrimitives.spacing2,
        ),
        decoration: BoxDecoration(
          color: colors.sectionTaskDump.withValues(
            alpha: theme.isDark ? 0.14 : 0.08,
          ),
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
          border: Border.all(color: colors.sectionTaskDump),
        ),
        child: rowContent,
      );
    }

    return Padding(
      key: Key('dump_row_${widget.item.id}'),
      padding: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing2),
      child: rowContent,
    );
  }

  Widget _buildDisplayRow(
    PlanBColorTokens colors, {
    required bool isVoiceHighlight,
  }) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Add ${widget.item.title} to calendar',
          child: InkWell(
            key: Key('dump_calendar_action_${widget.item.id}'),
            onTap: widget.onAddToCalendar,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.buttonBorderRadius,
            ),
            child: SizedBox(
              width: PlanBPrimitives.size15, // 48 px
              height: PlanBPrimitives.size15,
              child: Center(
                child: Icon(
                  isVoiceHighlight
                      ? Icons.mic_none_rounded
                      : Icons.edit_calendar_outlined,
                  size: PlanBPrimitives.size9, // 20 px
                  color: isVoiceHighlight
                      ? colors.sectionTaskDump
                      : colors.iconDefault,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.item.title,
                style: PlanBTypography.bodyMedium.copyWith(
                  color: colors.textDefault,
                  fontWeight: isVoiceHighlight
                      ? FontWeight.w600
                      : FontWeight.w500,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing1),
              Text(
                dumpRowSubtitle(widget.addedSubtitle, widget.item),
                style: PlanBTypography.paragraphSmRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (widget.today != null && widget.item.dueDate != null) ...[
                const SizedBox(height: PlanBPrimitives.spacing1),
                DumpByWhenTag(item: widget.item, today: widget.today!),
              ],
            ],
          ),
        ),
        PlanBOptionsMenu<_DumpRowAction>(
          key: Key('dump_menu_${widget.item.id}'),
          semanticLabel: 'More options for ${widget.item.title}',
          items: [
            const PlanBOptionsMenuItem<_DumpRowAction>(
              value: _DumpRowAction.addToCalendar,
              label: 'Add to Calendar',
              icon: Icons.edit_calendar_outlined,
            ),
            const PlanBOptionsMenuItem<_DumpRowAction>(
              value: _DumpRowAction.edit,
              label: 'Edit',
              icon: Icons.edit_outlined,
            ),
            if (widget.onSetDuration != null)
              PlanBOptionsMenuItem<_DumpRowAction>(
                value: _DumpRowAction.setDuration,
                label: widget.item.durationMin == null
                    ? 'Set duration'
                    : 'Change duration',
                icon: Icons.timer_outlined,
              ),
            if (widget.onClearDuration != null &&
                widget.item.durationMin != null)
              const PlanBOptionsMenuItem<_DumpRowAction>(
                value: _DumpRowAction.clearDuration,
                label: 'Clear duration',
                icon: Icons.timer_off_outlined,
              ),
            const PlanBOptionsMenuItem<_DumpRowAction>(
              value: _DumpRowAction.delete,
              label: 'Delete',
              icon: Icons.delete_outline_rounded,
              isDestructive: true,
            ),
          ],
          onSelected: (action) {
            switch (action) {
              case _DumpRowAction.addToCalendar:
                widget.onAddToCalendar();
              case _DumpRowAction.edit:
                widget.onStartEdit();
              case _DumpRowAction.setDuration:
                widget.onSetDuration?.call();
              case _DumpRowAction.clearDuration:
                widget.onClearDuration?.call();
              case _DumpRowAction.delete:
                widget.onDelete();
            }
          },
        ),
      ],
    );
  }

  Widget _buildEditingRow(PlanBColorTokens colors) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): widget.onCancelEdit,
      },
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: Key('dump_edit_field_${widget.item.id}'),
              controller: _editController,
              focusNode: _editFocusNode,
              textInputAction: TextInputAction.done,
              style: PlanBTypography.bodyMedium.copyWith(
                color: colors.textDefault,
              ),
              cursorColor: colors.textDefault,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing3,
                  vertical: PlanBPrimitives.spacing3,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    PlanBMetrics.buttonBorderRadius,
                  ),
                  borderSide: BorderSide(color: colors.borderDefault),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    PlanBMetrics.buttonBorderRadius,
                  ),
                  borderSide: BorderSide(
                    color: colors.sectionTaskDump,
                    width: 1.5,
                  ),
                ),
              ),
              onSubmitted: (_) => _submitEdit(),
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Semantics(
            button: true,
            label: 'Save dump task title',
            child: InkWell(
              key: Key('dump_edit_save_${widget.item.id}'),
              onTap: _submitEdit,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: SizedBox(
                width: PlanBMetrics.layoutMinTapTarget,
                height: PlanBMetrics.layoutMinTapTarget,
                child: Center(
                  child: Icon(
                    Icons.check_rounded,
                    size: PlanBPrimitives.size9,
                    color: colors.sectionTaskDump,
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Cancel editing dump task',
            child: InkWell(
              key: Key('dump_edit_cancel_${widget.item.id}'),
              onTap: widget.onCancelEdit,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: SizedBox(
                width: PlanBMetrics.layoutMinTapTarget,
                height: PlanBMetrics.layoutMinTapTarget,
                child: Center(
                  child: Icon(
                    Icons.close_rounded,
                    size: PlanBPrimitives.size9,
                    color: colors.textSecondary,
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
