import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

/// Google Calendar–style scope sheet shown when deleting a repeating task,
/// matching Figma `PlanB/Task-Delete-Scope` (`2179:72598`).
class TaskDeleteScopeSheet extends StatefulWidget {
  const TaskDeleteScopeSheet({
    required this.taskTitle,
    required this.repeatSummary,
    required this.occurrenceDate,
    super.key,
    this.initialScope = SeriesEditScope.thisTask,
  });

  final String taskTitle;
  final String repeatSummary;
  final DateTime occurrenceDate;
  final SeriesEditScope initialScope;

  @override
  State<TaskDeleteScopeSheet> createState() => _TaskDeleteScopeSheetState();
}

class _TaskDeleteScopeSheetState extends State<TaskDeleteScopeSheet> {
  late SeriesEditScope _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialScope;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final formattedDate = formatWeekdayDayMonth(widget.occurrenceDate);
    final displayTitle = widget.taskTitle.trim().isEmpty
        ? 'Task'
        : widget.taskTitle.trim();

    return SingleChildScrollView(
      key: const Key('task_delete_scope_sheet'),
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
            'Delete repeating task',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            '\u201c$displayTitle\u201d repeats ${widget.repeatSummary}.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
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
                _DeleteScopeOptionRow(
                  key: const Key('delete_scope_this_task'),
                  title: 'This task',
                  subtitle: 'Only $formattedDate',
                  selected: _selected == SeriesEditScope.thisTask,
                  onTap: () =>
                      setState(() => _selected = SeriesEditScope.thisTask),
                ),
                Divider(
                  height: PlanBPrimitives.border2,
                  thickness: PlanBPrimitives.border2,
                  color: colors.borderDefault,
                ),
                _DeleteScopeOptionRow(
                  key: const Key('delete_scope_this_and_following'),
                  title: 'This and following tasks',
                  subtitle: 'From $formattedDate onwards',
                  selected: _selected == SeriesEditScope.thisAndFollowing,
                  onTap: () => setState(
                    () => _selected = SeriesEditScope.thisAndFollowing,
                  ),
                ),
                Divider(
                  height: PlanBPrimitives.border2,
                  thickness: PlanBPrimitives.border2,
                  color: colors.borderDefault,
                ),
                _DeleteScopeOptionRow(
                  key: const Key('delete_scope_all_tasks'),
                  title: 'All tasks',
                  subtitle: 'Every $displayTitle task in this series',
                  selected: _selected == SeriesEditScope.allTasks,
                  onTap: () =>
                      setState(() => _selected = SeriesEditScope.allTasks),
                ),
              ],
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Row(
            children: [
              Expanded(
                child: PlanBButton(
                  key: const Key('delete_scope_cancel'),
                  label: 'Cancel',
                  variant: PlanBButtonVariant.outline,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: _DestructiveDeleteButton(
                  key: const Key('delete_scope_confirm'),
                  onPressed: () => Navigator.of(context).pop(_selected),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DestructiveDeleteButton extends StatelessWidget {
  const _DestructiveDeleteButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: 'Delete',
      child: Material(
        color: colors.colorsError,
        borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBMetrics.buttonPaddingX,
              vertical: PlanBMetrics.buttonPaddingY,
            ),
            alignment: Alignment.center,
            child: Text(
              'Delete',
              style: PlanBTypography.buttonDefault.copyWith(
                color: colors.textOnBrand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteScopeOptionRow extends StatelessWidget {
  const _DeleteScopeOptionRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: PlanBTypography.bodySemiBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.border4),
                      Text(
                        subtitle,
                        style: PlanBTypography.paragraphSmRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                _DeleteScopeRadio(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeleteScopeRadio extends StatelessWidget {
  const _DeleteScopeRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: PlanBPrimitives.size9 + PlanBPrimitives.border4,
      height: PlanBPrimitives.size9 + PlanBPrimitives.border4,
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
                width: PlanBPrimitives.size2,
                height: PlanBPrimitives.size2,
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
