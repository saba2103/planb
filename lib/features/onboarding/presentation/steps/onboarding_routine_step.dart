import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/tasks/presentation/pickers/task_duration_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

typedef RoutineUpsertCallback = void Function({
  required String title,
  required int startMinute,
  required int durationMin,
  required Set<RecurrenceWeekday> weekdays,
  String? id,
  String? labelKey,
  bool enabled,
});

/// Step 7 of 9 — Daily routine items matching Figma `PlanB/Onboarding-Routine`
/// (`2178:71402`).
class OnboardingRoutineStep extends StatelessWidget {
  const OnboardingRoutineStep({
    required this.items,
    required this.labels,
    required this.onToggleItem,
    required this.onUpsertItem,
    required this.onRemoveItem,
    super.key,
  });

  final List<OnboardingRoutineItemDraft> items;
  final List<OnboardingLabelDraft> labels;
  final void Function(String id, {required bool enabled}) onToggleItem;
  final RoutineUpsertCallback onUpsertItem;
  final ValueChanged<String> onRemoveItem;

  Future<void> _openItemSheet(
    BuildContext context, {
    OnboardingRoutineItemDraft? existing,
  }) async {
    await showPlanBAdaptiveSheet<void>(
      context: context,
      builder: (_) => _OnboardingRoutineItemSheet(
        existing: existing,
        labels: labels,
        onSave: onUpsertItem,
        onDelete: (existing != null && existing.isCustom)
            ? () => onRemoveItem(existing.id)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    // PRODUCT-QUESTION: Figma 2178:71402 enables Work (9 AM – 6 PM) and Lunch
    // (1 PM, 1h) together by default as Fixed tasks. Confirm whether default
    // onboarding should keep them as designed or split Work / make Lunch
    // Flexible.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What else happens every day?',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Turn on what applies. These become repeating Fixed tasks.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: colors.borderTertiaryLight),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: PlanBPrimitives.border2,
                    thickness: PlanBPrimitives.border2,
                    color: colors.borderDefault,
                  ),
                _RoutineRow(
                  item: items[i],
                  swatchColor: _resolveSwatch(
                    items[i].labelKey,
                    theme.brightness,
                  ),
                  onTap: () => _openItemSheet(context, existing: items[i]),
                  onToggle: (value) =>
                      onToggleItem(items[i].id, enabled: value),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: 'Add something else',
            child: InkWell(
              key: const Key('onboarding_add_routine_button'),
              onTap: () => _openItemSheet(context),
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing1,
                    vertical: PlanBPrimitives.spacing2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        size: PlanBPrimitives.size8,
                        color: colors.textBrand,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Text(
                        'Add something else',
                        style: PlanBTypography.bodySemiBold.copyWith(
                          color: colors.textBrand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _resolveSwatch(String? labelKey, Brightness brightness) {
    if (labelKey != null) {
      for (final label in labels) {
        if (label.key == labelKey) {
          return LabelColour.resolveOrNoLabel(label.colourKey, brightness);
        }
      }
    }
    return LabelColour.noLabel(brightness);
  }
}

class _RoutineRow extends StatelessWidget {
  const _RoutineRow({
    required this.item,
    required this.swatchColor,
    required this.onTap,
    required this.onToggle,
  });

  final OnboardingRoutineItemDraft item;
  final Color swatchColor;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return InkWell(
      key: Key('onboarding_routine_row_${item.id}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: PlanBMetrics.layoutMinTapTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PlanBPrimitives.spacing4,
            PlanBPrimitives.spacing2,
            PlanBPrimitives.spacing2,
            PlanBPrimitives.spacing2,
          ),
          child: Row(
            children: [
              Container(
                width: PlanBPrimitives.size4,
                height: PlanBPrimitives.size4,
                decoration: BoxDecoration(
                  color: swatchColor,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      item.subtitle,
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              PlanBToggle(
                key: Key('onboarding_routine_toggle_${item.id}'),
                value: item.enabled,
                semanticLabel: 'Include ${item.title} in routine',
                onChanged: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingRoutineItemSheet extends StatefulWidget {
  const _OnboardingRoutineItemSheet({
    required this.labels,
    required this.onSave,
    this.existing,
    this.onDelete,
  });

  final OnboardingRoutineItemDraft? existing;
  final List<OnboardingLabelDraft> labels;
  final RoutineUpsertCallback onSave;
  final VoidCallback? onDelete;

  @override
  State<_OnboardingRoutineItemSheet> createState() =>
      _OnboardingRoutineItemSheetState();
}

class _OnboardingRoutineItemSheetState
    extends State<_OnboardingRoutineItemSheet> {
  late final TextEditingController _titleController;
  late int _startMinute;
  late int _durationMin;
  late Set<RecurrenceWeekday> _weekdays;
  String? _labelKey;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _startMinute = existing?.startMinute ?? 18 * 60;
    _durationMin = existing?.durationMin ?? 60;
    _weekdays = Set<RecurrenceWeekday>.of(
      existing?.weekdays ?? OnboardingRoutineItemDraft.allWeekdays,
    );
    _labelKey = existing?.labelKey;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _startMinute ~/ 60,
        minute: _startMinute % 60,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _startMinute = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _pickDuration() async {
    final picked = await showPlanBAdaptiveSheet<int>(
      context: context,
      builder: (_) => TaskDurationPickerSheet(initialDurationMin: _durationMin),
    );
    if (picked != null && mounted) {
      setState(() => _durationMin = picked);
    }
  }

  void _toggleWeekday(RecurrenceWeekday day) {
    setState(() {
      if (_weekdays.contains(day)) {
        if (_weekdays.length > 1) {
          _weekdays.remove(day);
        }
      } else {
        _weekdays.add(day);
      }
    });
  }

  void _submit() {
    final trimmed = _titleController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Enter a routine task name.');
      return;
    }
    widget.onSave(
      id: widget.existing?.id,
      title: trimmed,
      startMinute: _startMinute,
      durationMin: _durationMin,
      weekdays: _weekdays,
      labelKey: _labelKey,
      enabled: widget.existing?.enabled ?? true,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existing != null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing3,
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing6 + bottomInset,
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
            isEdit ? 'Edit routine task' : 'Add routine task',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          PlanBTextInput(
            key: const Key('onboarding_routine_editor_title'),
            controller: _titleController,
            title: 'Task name',
            placeholder: 'e.g. Morning walk',
            errorText: _error,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_error != null) {
                setState(() => _error = null);
              }
            },
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Row(
            children: [
              Expanded(
                child: _FieldPickerButton(
                  key: const Key('onboarding_routine_editor_time'),
                  label: 'Start time',
                  value: formatMinuteOfDay(_startMinute),
                  onTap: _pickStartTime,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: _FieldPickerButton(
                  key: const Key('onboarding_routine_editor_duration'),
                  label: 'Duration',
                  value: formatDurationLower(_durationMin),
                  onTap: _pickDuration,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Text(
            'Repeat days',
            style: PlanBTypography.bodySemiBold.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              PlanBChipSm(
                label: 'Daily',
                selected: _weekdays.length == RecurrenceWeekday.values.length,
                onTap: () => setState(
                  () => _weekdays = Set<RecurrenceWeekday>.of(
                    OnboardingRoutineItemDraft.allWeekdays,
                  ),
                ),
              ),
              PlanBChipSm(
                label: 'Mon\u2013Fri',
                selected:
                    _weekdays.length ==
                        OnboardingRoutineItemDraft.mondayToFriday.length &&
                    _weekdays.containsAll(
                      OnboardingRoutineItemDraft.mondayToFriday,
                    ),
                onTap: () => setState(
                  () => _weekdays = Set<RecurrenceWeekday>.of(
                    OnboardingRoutineItemDraft.mondayToFriday,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Wrap(
            spacing: PlanBPrimitives.spacing1,
            runSpacing: PlanBPrimitives.spacing1,
            children: [
              for (final day in RecurrenceWeekday.values)
                _WeekdayToggleChip(
                  day: day,
                  selected: _weekdays.contains(day),
                  onTap: () => _toggleWeekday(day),
                ),
            ],
          ),
          if (widget.labels.isNotEmpty) ...[
            const SizedBox(height: PlanBPrimitives.spacing4),
            Text(
              'Label',
              style: PlanBTypography.bodySemiBold.copyWith(
                color: colors.textDefault,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Wrap(
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                PlanBChipSm(
                  label: 'No label',
                  selected: _labelKey == null,
                  onTap: () => setState(() => _labelKey = null),
                ),
                for (final label in widget.labels)
                  PlanBChipSm(
                    label: label.name,
                    selected: _labelKey == label.key,
                    onTap: () => setState(() => _labelKey = label.key),
                  ),
              ],
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing5),
          PlanBButton(
            key: const Key('onboarding_routine_editor_save'),
            label: isEdit ? 'Save task' : 'Add to routine',
            expand: true,
            onPressed: _submit,
          ),
          if (widget.onDelete != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            PlanBButton(
              key: const Key('onboarding_routine_editor_delete'),
              label: 'Remove task',
              variant: PlanBButtonVariant.ghost,
              expand: true,
              onPressed: () {
                widget.onDelete!();
                Navigator.of(context).pop();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _FieldPickerButton extends StatelessWidget {
  const _FieldPickerButton({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: InkWell(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.border4),
              Text(
                value,
                style: PlanBTypography.bodySemiBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekdayToggleChip extends StatelessWidget {
  const _WeekdayToggleChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final RecurrenceWeekday day;
  final bool selected;
  final VoidCallback onTap;

  String get _letter => switch (day) {
    RecurrenceWeekday.monday => 'M',
    RecurrenceWeekday.tuesday => 'T',
    RecurrenceWeekday.wednesday => 'W',
    RecurrenceWeekday.thursday => 'T',
    RecurrenceWeekday.friday => 'F',
    RecurrenceWeekday.saturday => 'S',
    RecurrenceWeekday.sunday => 'S',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: day.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        child: Container(
          width: PlanBMetrics.layoutMinTapTarget,
          height: PlanBMetrics.layoutMinTapTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.surfaceBrand : colors.surfaceTertiaryLight,
            shape: BoxShape.circle,
          ),
          child: Text(
            _letter,
            style: PlanBTypography.bodySemiBold.copyWith(
              color: selected ? colors.textOnBrand : colors.textDefault,
            ),
          ),
        ),
      ),
    );
  }
}
