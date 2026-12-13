import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_repeat_picker_sheet.dart';

/// Custom Repeat editor matching Figma `PlanB/Add-Task-CustomRepeat`
/// (`2179:71654`): interval, Day/Week/Month, weekdays or day-of-month,
/// Ends (Never / On a date / After N times), and live summary.
class TaskCustomRepeatSheet extends StatefulWidget {
  const TaskCustomRepeatSheet({
    required this.initialConfig,
    required this.anchorDate,
    super.key,
  });

  final TaskRepeatConfig initialConfig;
  final DateTime anchorDate;

  @override
  State<TaskCustomRepeatSheet> createState() => _TaskCustomRepeatSheetState();
}

class _TaskCustomRepeatSheetState extends State<TaskCustomRepeatSheet> {
  late RecurrenceFrequency _frequency;
  late int _interval;
  late Set<RecurrenceWeekday> _weekdays;
  late int _monthlyDay;
  late CustomRepeatEndType _endType;
  late DateTime _endDate;
  late int _endCount;

  @override
  void initState() {
    super.initState();
    final c = widget.initialConfig;
    _frequency = c.frequency;
    _interval = c.interval.clamp(1, 99);
    _weekdays = c.weekdays.isNotEmpty
        ? Set<RecurrenceWeekday>.from(c.weekdays)
        : <RecurrenceWeekday>{
            RecurrenceWeekday.fromDateTimeWeekday(widget.anchorDate.weekday),
          };
    _monthlyDay =
        (c.preset == TaskRepeatPreset.custom
                ? c.monthlyDay
                : widget.anchorDate.day)
            .clamp(1, 31);
    _endType = c.endType;
    _endDate = c.endDate ?? addDays(widget.anchorDate, 90);
    if (_endDate.isBefore(dateOnly(widget.anchorDate))) {
      _endDate = dateOnly(widget.anchorDate);
    }
    _endCount = c.endCount.clamp(1, 999);
  }

  TaskRepeatConfig _buildConfig() {
    return TaskRepeatConfig.custom(
      frequency: _frequency,
      interval: _interval,
      weekdays: _weekdays,
      monthlyDay: _monthlyDay,
      endType: _endType,
      endDate: _endType == CustomRepeatEndType.onDate ? _endDate : null,
      endCount: _endCount,
    );
  }

  void _toggleWeekday(RecurrenceWeekday day) {
    setState(() {
      final next = Set<RecurrenceWeekday>.from(_weekdays);
      if (next.contains(day)) {
        if (next.length > 1) next.remove(day);
      } else {
        next.add(day);
      }
      _weekdays = next;
    });
  }

  Future<void> _pickEndDate() async {
    final anchor = dateOnly(widget.anchorDate);
    final initial = _endDate.isBefore(anchor) ? anchor : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(anchor.year, anchor.month, anchor.day),
      lastDate: DateTime(anchor.year + 10, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _endType = CustomRepeatEndType.onDate;
        _endDate = DateTime.utc(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final preview = _buildConfig().summary(widget.anchorDate);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing2,
            PlanBPrimitives.spacing3,
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing2,
          ),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Back',
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                  child: SizedBox(
                    width: PlanBMetrics.layoutMinTapTarget,
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: PlanBPrimitives.size10,
                      color: colors.iconDefault,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Custom Repeat',
                  style: PlanBTypography.h6.copyWith(color: colors.textDefault),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              PlanBPrimitives.spacing5,
              PlanBPrimitives.spacing2,
              PlanBPrimitives.spacing5,
              PlanBPrimitives.spacing4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Every [N] [Day | Week | Month]
                Wrap(
                  spacing: PlanBPrimitives.spacing2,
                  runSpacing: PlanBPrimitives.spacing2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Every',
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    _CompactNumberStepper(
                      value: _interval,
                      min: 1,
                      max: 99,
                      label: 'Repeat interval',
                      onChanged: (v) => setState(() => _interval = v),
                    ),
                    _FrequencySegment(
                      selected: _frequency,
                      onChanged: (freq) => setState(() => _frequency = freq),
                    ),
                  ],
                ),
                if (_frequency == RecurrenceFrequency.weekly) ...[
                  const SizedBox(height: PlanBPrimitives.spacing5),
                  Text(
                    'On',
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  WeekdayToggleRow(
                    selected: _weekdays,
                    onToggle: _toggleWeekday,
                  ),
                ],
                if (_frequency == RecurrenceFrequency.monthly) ...[
                  const SizedBox(height: PlanBPrimitives.spacing5),
                  Text(
                    'On',
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing4,
                      vertical: PlanBPrimitives.spacing2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceDefault,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border9,
                      ),
                      border: Border.all(color: colors.borderTertiaryLight),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Day $_monthlyDay of each month',
                            style: PlanBTypography.bodyMedium.copyWith(
                              color: colors.textDefault,
                            ),
                          ),
                        ),
                        _CompactNumberStepper(
                          value: _monthlyDay,
                          min: 1,
                          max: 31,
                          label: 'Day of month',
                          onChanged: (v) => setState(() => _monthlyDay = v),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: PlanBPrimitives.spacing5),
                Text(
                  'Ends',
                  style: PlanBTypography.bodySemiBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceDefault,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border9,
                    ),
                    border: Border.all(color: colors.borderTertiaryLight),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _EndsRow(
                        label: 'Never',
                        selected: _endType == CustomRepeatEndType.never,
                        onTap: () => setState(
                          () => _endType = CustomRepeatEndType.never,
                        ),
                      ),
                      Divider(
                        height: PlanBPrimitives.border2,
                        thickness: PlanBPrimitives.border2,
                        color: colors.borderDefault,
                      ),
                      _EndsRow(
                        label: 'On a date',
                        trailingText: formatShortDate(_endDate),
                        selected: _endType == CustomRepeatEndType.onDate,
                        onTap: _pickEndDate,
                      ),
                      Divider(
                        height: PlanBPrimitives.border2,
                        thickness: PlanBPrimitives.border2,
                        color: colors.borderDefault,
                      ),
                      _EndsRow(
                        label: 'After',
                        trailingText: _endCount == 1
                            ? '1 time'
                            : '$_endCount times',
                        selected: _endType == CustomRepeatEndType.afterCount,
                        onTap: () => setState(
                          () => _endType = CustomRepeatEndType.afterCount,
                        ),
                      ),
                      if (_endType == CustomRepeatEndType.afterCount)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            PlanBPrimitives.spacing4,
                            0,
                            PlanBPrimitives.spacing4,
                            PlanBPrimitives.spacing3,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Occurrences',
                                  style: PlanBTypography.paragraphSmRegular
                                      .copyWith(color: colors.textSecondary),
                                ),
                              ),
                              _CompactNumberStepper(
                                value: _endCount,
                                min: 1,
                                max: 999,
                                label: 'Repeat count',
                                onChanged: (v) => setState(() => _endCount = v),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing3,
                    vertical: PlanBPrimitives.spacing3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceBrandTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: PlanBPrimitives.size7,
                        color: colors.textBrand,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Expanded(
                        child: Text(
                          preview,
                          style: PlanBTypography.paragraphSmMedium.copyWith(
                            color: colors.textDefault,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing2,
            PlanBPrimitives.spacing5,
            PlanBPrimitives.spacing5,
          ),
          child: PlanBButton(
            label: 'Done',
            expand: true,
            onPressed: () => Navigator.of(context).pop(_buildConfig()),
          ),
        ),
      ],
    );
  }
}

class _FrequencySegment extends StatelessWidget {
  const _FrequencySegment({required this.selected, required this.onChanged});

  final RecurrenceFrequency selected;
  final ValueChanged<RecurrenceFrequency> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in const <(RecurrenceFrequency, String)>[
            (RecurrenceFrequency.daily, 'Day'),
            (RecurrenceFrequency.weekly, 'Week'),
            (RecurrenceFrequency.monthly, 'Month'),
          ])
            _FrequencyPill(
              label: item.$2,
              selected: selected == item.$1,
              colors: colors,
              isDark: theme.isDark,
              onTap: () => onChanged(item.$1),
            ),
        ],
      ),
    );
  }
}

class _FrequencyPill extends StatelessWidget {
  const _FrequencyPill({
    required this.label,
    required this.selected,
    required this.colors,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final PlanBColorTokens colors;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selectedBg = isDark ? colors.surfaceSecondary : colors.surfaceDefault;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
            minWidth: 56,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing2,
            ),
            decoration: BoxDecoration(
              color: selected ? selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style:
                  (selected
                          ? PlanBTypography.bodySemiBold
                          : PlanBTypography.bodyMedium)
                      .copyWith(
                        fontSize: 13,
                        color: selected
                            ? colors.textDefault
                            : colors.textSecondary,
                      ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactNumberStepper extends StatelessWidget {
  const _CompactNumberStepper({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        border: Border.all(color: colors.borderInvert),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            enabled: value > min,
            label: 'Decrease $label',
            child: InkWell(
              onTap: value > min ? () => onChanged(value - 1) : null,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: SizedBox(
                width: PlanBMetrics.layoutMinTapTarget,
                height: PlanBMetrics.layoutMinTapTarget,
                child: Icon(
                  Icons.remove_rounded,
                  size: PlanBPrimitives.size8,
                  color: value > min ? colors.iconDefault : colors.textDisabled,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing1,
            ),
            child: Text(
              '$value',
              style: PlanBTypography.bodyBold.copyWith(
                color: colors.textDefault,
              ),
            ),
          ),
          Semantics(
            button: true,
            enabled: value < max,
            label: 'Increase $label',
            child: InkWell(
              onTap: value < max ? () => onChanged(value + 1) : null,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: SizedBox(
                width: PlanBMetrics.layoutMinTapTarget,
                height: PlanBMetrics.layoutMinTapTarget,
                child: Icon(
                  Icons.add_rounded,
                  size: PlanBPrimitives.size8,
                  color: value < max ? colors.iconDefault : colors.textDisabled,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EndsRow extends StatelessWidget {
  const _EndsRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingText,
  });

  final String label;
  final String? trailingText;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: trailingText == null ? label : '$label, $trailingText',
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
                  child: Text(
                    label,
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: PlanBTypography.paragraphSmMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing3),
                ],
                PlanBRadioIndicator(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
