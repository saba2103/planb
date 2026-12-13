import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/pickers/task_custom_repeat_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Repeat preset picker matching Figma `PlanB/Add-Task-Repeat` (`2179:71450`).
class TaskRepeatPickerSheet extends StatefulWidget {
  const TaskRepeatPickerSheet({
    required this.initialRepeat,
    required this.anchorDate,
    super.key,
  });

  final TaskRepeatConfig initialRepeat;
  final DateTime anchorDate;

  @override
  State<TaskRepeatPickerSheet> createState() => _TaskRepeatPickerSheetState();
}

class _TaskRepeatPickerSheetState extends State<TaskRepeatPickerSheet> {
  late TaskRepeatConfig _draft;
  late Set<RecurrenceWeekday> _chosenDays;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialRepeat;
    _chosenDays = _draft.weekdays.isNotEmpty
        ? Set<RecurrenceWeekday>.from(_draft.weekdays)
        : <RecurrenceWeekday>{
            RecurrenceWeekday.fromDateTimeWeekday(widget.anchorDate.weekday),
          };
  }

  void _selectPreset(TaskRepeatPreset preset) {
    setState(() {
      switch (preset) {
        case TaskRepeatPreset.none:
          _draft = const TaskRepeatConfig.none();
        case TaskRepeatPreset.daily:
          _draft = TaskRepeatConfig.daily();
        case TaskRepeatPreset.weekly:
          _draft = TaskRepeatConfig.weekly(widget.anchorDate);
        case TaskRepeatPreset.weekdays:
          _draft = TaskRepeatConfig.weekdays();
        case TaskRepeatPreset.chosenWeekdays:
          _draft = TaskRepeatConfig.chosenWeekdays(_chosenDays);
        case TaskRepeatPreset.custom:
          break;
      }
    });
  }

  void _toggleWeekday(RecurrenceWeekday day) {
    setState(() {
      final next = Set<RecurrenceWeekday>.from(_chosenDays);
      if (next.contains(day)) {
        if (next.length > 1) {
          next.remove(day);
        }
      } else {
        next.add(day);
      }
      _chosenDays = next;
      _draft = TaskRepeatConfig.chosenWeekdays(_chosenDays);
    });
  }

  Future<void> _openCustomRepeat() async {
    final seed = _draft.preset == TaskRepeatPreset.custom
        ? _draft
        : TaskRepeatConfig.custom(
            frequency: RecurrenceFrequency.weekly,
            weekdays: _chosenDays,
            monthlyDay: widget.anchorDate.day,
          );
    final result = await showPlanBAdaptiveSheet<TaskRepeatConfig>(
      context: context,
      builder: (_) => TaskCustomRepeatSheet(
        initialConfig: seed,
        anchorDate: widget.anchorDate,
      ),
    );
    if (result != null && mounted) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final orderedChosen = _chosenDays.toList()
      ..sort((a, b) => a.dateTimeWeekday.compareTo(b.dateTimeWeekday));
    final chosenSubtitle = formatWeekdayList(orderedChosen);
    final customSubtitle = _draft.preset == TaskRepeatPreset.custom
        ? _draft.summary(widget.anchorDate)
        : 'e.g. every 2 weeks, ends after 10 times';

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
            'Repeat',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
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
                _RepeatOptionRow(
                  title: 'Does not repeat',
                  selected: _draft.preset == TaskRepeatPreset.none,
                  onTap: () => _selectPreset(TaskRepeatPreset.none),
                ),
                _RowDivider(),
                _RepeatOptionRow(
                  title: 'Daily',
                  subtitle: 'Every day',
                  selected: _draft.preset == TaskRepeatPreset.daily,
                  onTap: () => _selectPreset(TaskRepeatPreset.daily),
                ),
                _RowDivider(),
                _RepeatOptionRow(
                  title: 'Weekly',
                  subtitle:
                      'Every ${weekdayFullName(widget.anchorDate.weekday)}',
                  selected: _draft.preset == TaskRepeatPreset.weekly,
                  onTap: () => _selectPreset(TaskRepeatPreset.weekly),
                ),
                _RowDivider(),
                _RepeatOptionRow(
                  title: 'Weekdays',
                  subtitle: 'Mon \u2013 Fri',
                  selected: _draft.preset == TaskRepeatPreset.weekdays,
                  onTap: () => _selectPreset(TaskRepeatPreset.weekdays),
                ),
                _RowDivider(),
                _RepeatOptionRow(
                  title: 'Chosen weekdays',
                  subtitle: chosenSubtitle,
                  selected: _draft.preset == TaskRepeatPreset.chosenWeekdays,
                  onTap: () => _selectPreset(TaskRepeatPreset.chosenWeekdays),
                ),
                _RowDivider(),
                _RepeatOptionRow(
                  title: 'Custom\u2026',
                  subtitle: customSubtitle,
                  selected: _draft.preset == TaskRepeatPreset.custom,
                  onTap: _openCustomRepeat,
                ),
              ],
            ),
          ),
          if (_draft.preset == TaskRepeatPreset.chosenWeekdays) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            WeekdayToggleRow(selected: _chosenDays, onToggle: _toggleWeekday),
          ],
          const SizedBox(height: PlanBPrimitives.spacing4),
          PlanBButton(
            label: 'Done',
            expand: true,
            onPressed: () => Navigator.of(context).pop(_draft),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(
      height: PlanBPrimitives.border2,
      thickness: PlanBPrimitives.border2,
      color: context.planBColors.borderDefault,
    );
  }
}

class _RepeatOptionRow extends StatelessWidget {
  const _RepeatOptionRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: subtitle == null ? title : '$title, $subtitle',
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
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: PlanBTypography.paragraphSmRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                PlanBRadioIndicator(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seven circular weekday toggles (`M T W T F S S`) matching Figma's Repeat
/// and Custom Repeat sheets.
class WeekdayToggleRow extends StatelessWidget {
  const WeekdayToggleRow({
    required this.selected,
    required this.onToggle,
    super.key,
  });

  final Set<RecurrenceWeekday> selected;
  final ValueChanged<RecurrenceWeekday> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      children: [
        for (var i = 0; i < kOrderedWeekdays.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _WeekdayPill(
              day: kOrderedWeekdays[i],
              isSelected: selected.contains(kOrderedWeekdays[i]),
              colors: colors,
              onTap: () => onToggle(kOrderedWeekdays[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _WeekdayPill extends StatelessWidget {
  const _WeekdayPill({
    required this.day,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  final RecurrenceWeekday day;
  final bool isSelected;
  final PlanBColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      label: weekdayFullName(day.dateTimeWeekday),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        child: SizedBox(
          height: PlanBMetrics.layoutMinTapTarget,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              height: PlanBPrimitives.size14,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isSelected ? colors.surfaceBrand : colors.surfaceDefault,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
                border: isSelected
                    ? null
                    : Border.all(color: colors.borderDisabled),
              ),
              alignment: Alignment.center,
              child: Text(
                weekdayInitial(day),
                style: PlanBTypography.bodySemiBold.copyWith(
                  fontSize: 13,
                  color: isSelected ? colors.textOnBrand : colors.textDefault,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
