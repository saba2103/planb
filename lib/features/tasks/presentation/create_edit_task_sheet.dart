import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/duration_hint.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/pickers/task_duration_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_edit_scope_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_label_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/pickers/task_repeat_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Unified Create / Edit Task sheet matching Figma `Add-Task-v2`,
/// `Add-Task-Flexible`, `Add-Task-Conflict`, `Add-Task-Midnight`, and
/// `Dark-CreateTask`.
class CreateEditTaskSheet extends ConsumerStatefulWidget {
  const CreateEditTaskSheet({
    required this.launchArgs,
    super.key,
    this.onSaved,
    this.onSavedWithDate,
    this.onDismiss,
    this.embeddedInPanel = false,
  });

  final TaskFormLaunchArgs launchArgs;
  final VoidCallback? onSaved;
  final ValueChanged<DateTime>? onSavedWithDate;
  final VoidCallback? onDismiss;
  final bool embeddedInPanel;

  @override
  ConsumerState<CreateEditTaskSheet> createState() =>
      _CreateEditTaskSheetState();
}

class _CreateEditTaskSheetState extends ConsumerState<CreateEditTaskSheet> {
  late final TextEditingController _titleController;
  final FocusNode _titleFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final initial = ref.read(taskFormControllerProvider(widget.launchArgs));
    _titleController = TextEditingController(text: initial.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  void _dismiss([DateTime? scheduledDate]) {
    if (widget.embeddedInPanel) {
      widget.onDismiss?.call();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop(scheduledDate);
      } else {
        router.go('/home');
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(scheduledDate);
    }
  }

  Future<void> _pickDate(TaskFormState state) async {
    final current = state.date;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040, 12, 31),
    );
    if (picked != null && mounted) {
      ref
          .read(taskFormControllerProvider(widget.launchArgs).notifier)
          .setDate(DateTime.utc(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _pickTime(TaskFormState state) async {
    final initialMinute = state.startMinute ?? 9 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initialMinute ~/ 60,
        minute: initialMinute % 60,
      ),
    );
    if (picked != null && mounted) {
      ref
          .read(taskFormControllerProvider(widget.launchArgs).notifier)
          .setStartMinute(picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _pickDuration(TaskFormState state) async {
    final picked = await showPlanBAdaptiveSheet<int>(
      context: context,
      builder: (_) =>
          TaskDurationPickerSheet(initialDurationMin: state.durationMin),
    );
    if (picked != null && mounted) {
      ref
          .read(taskFormControllerProvider(widget.launchArgs).notifier)
          .setDurationMin(picked);
    }
  }

  Future<void> _pickLabel(TaskFormState state) async {
    final controller = ref.read(
      taskFormControllerProvider(widget.launchArgs).notifier,
    );
    final selection = await showPlanBAdaptiveSheet<TaskLabelSelection>(
      context: context,
      builder: (_) => TaskLabelPickerSheet(
        selectedLabelId: state.labelId,
        onCreateLabel: controller.createLabelInline,
      ),
    );
    if (selection != null && mounted) {
      controller.setLabelId(selection.labelId);
    }
  }

  Future<void> _pickRepeat(TaskFormState state) async {
    if (!state.canEditRepeat) return;
    final picked = await showPlanBAdaptiveSheet<TaskRepeatConfig>(
      context: context,
      builder: (_) => TaskRepeatPickerSheet(
        initialRepeat: state.repeat,
        anchorDate: state.date,
      ),
    );
    if (picked != null && mounted) {
      ref
          .read(taskFormControllerProvider(widget.launchArgs).notifier)
          .setRepeat(picked);
    }
  }

  Future<void> _pickReminder(TaskFormState state) async {
    if (!state.hasTime) return;
    final selection = await showPlanBAdaptiveSheet<TaskReminderSelection>(
      context: context,
      builder: (_) => TaskReminderPickerSheet(
        selectedOffsetMin: state.effectiveRemindOffsetMin,
      ),
    );
    if (selection != null && mounted) {
      ref
          .read(taskFormControllerProvider(widget.launchArgs).notifier)
          .setRemindOffsetMin(selection.offsetMin);
    }
  }

  Future<void> _handleSubmit() async {
    final controller = ref.read(
      taskFormControllerProvider(widget.launchArgs).notifier,
    );
    var outcome = await controller.submit();
    if (!mounted) return;

    if (outcome.status == TaskSaveStatus.needsEditScope) {
      final state = ref.read(taskFormControllerProvider(widget.launchArgs));
      final target = state.editTarget!;
      final scope = await showPlanBAdaptiveSheet<SeriesEditScope>(
        context: context,
        builder: (_) => TaskEditScopeSheet(
          taskTitle: target.series!.title,
          repeatSummary: state.repeat.sentenceSummary(target.occurrenceDate!),
          occurrenceDate: target.occurrenceDate!,
        ),
      );
      if (scope == null || !mounted) return;
      outcome = await controller.submit(chosenScope: scope);
      if (!mounted) return;
    }

    if (outcome.status == TaskSaveStatus.saved) {
      final savedState = ref.read(
        taskFormControllerProvider(widget.launchArgs),
      );
      widget.onSaved?.call();
      widget.onSavedWithDate?.call(savedState.storageSchedule.date);
      _dismiss(savedState.storageSchedule.date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(taskFormControllerProvider(widget.launchArgs));
    final controller = ref.read(
      taskFormControllerProvider(widget.launchArgs).notifier,
    );

    // Sync async-loaded title (edit target or dump task prefill) without
    // clobbering active typing.
    ref.listen<TaskFormState>(taskFormControllerProvider(widget.launchArgs), (
      prev,
      next,
    ) {
      if (next.title != _titleController.text &&
          (prev == null ||
              prev.isLoading != next.isLoading ||
              prev.title != next.title)) {
        _titleController.value = TextEditingValue(
          text: next.title,
          selection: TextSelection.collapsed(offset: next.title.length),
        );
      }
    });

    final theme = context.planB;
    final colors = theme.colors;
    final clock = ref.watch(clockProvider);
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final today = DayPolicy(timeZone: profile?.timeZone ?? 'UTC').today(clock);
    final tomorrow = addDays(today, 1);

    final labels =
        ref.watch(labelsStreamProvider).asData?.value ?? const <LabelModel>[];
    LabelModel? selectedLabel;
    if (state.labelId != null) {
      for (final label in labels) {
        if (label.id == state.labelId) {
          selectedLabel = label;
          break;
        }
      }
    }

    final isFromDump =
        !widget.launchArgs.isEdit &&
        widget.launchArgs.fromDumpId != null &&
        widget.launchArgs.fromDumpId!.isNotEmpty;
    final headerTitle = widget.launchArgs.isEdit
        ? 'Edit Task'
        : isFromDump
        ? 'Schedule Dump Task'
        : 'Create a New Task';
    final primaryCtaLabel = state.isSaving
        ? 'Saving\u2026'
        : widget.launchArgs.isEdit
        ? 'Save Changes'
        : isFromDump
        ? 'Add to Calendar'
        : 'Add Task';
    final canSubmit =
        !state.isLoading && !state.isSaving && state.conflict == null;
    final labelName = selectedLabel?.name ?? 'No label';
    final repeatSummary = state.repeat.summary(state.date);
    final reminderLabel = formatReminderOffset(state.effectiveRemindOffsetMin);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _dismiss,
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (canSubmit) {
            unawaited(_handleSubmit());
          }
        },
        const SingleActivator(LogicalKeyboardKey.numpadEnter): () {
          if (canSubmit) {
            unawaited(_handleSubmit());
          }
        },
      },
      child: Focus(
        autofocus: !widget.embeddedInPanel,
        canRequestFocus: !widget.embeddedInPanel,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHeader(title: headerTitle, onBack: _dismiss),
              Flexible(
                child: state.isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(PlanBPrimitives.spacing8),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : SingleChildScrollView(
                        key: const Key('create_task_form_scroll'),
                        padding: const EdgeInsets.fromLTRB(
                          PlanBPrimitives.spacing5,
                          PlanBPrimitives.spacing2,
                          PlanBPrimitives.spacing5,
                          PlanBPrimitives.spacing5,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (isFromDump) ...[
                              _FromDumpBanner(isDark: theme.isDark),
                              const SizedBox(height: PlanBPrimitives.spacing4),
                            ],
                            // 1. Task Name
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(1),
                              child: PlanBTextInput(
                                controller: _titleController,
                                focusNode: _titleFocusNode,
                                title: 'Task Name',
                                placeholder: 'e.g. Doctor\u2019s appointment',
                                errorText: state.titleError,
                                textInputAction: TextInputAction.done,
                                onChanged: controller.setTitle,
                                onSubmitted: (_) {
                                  if (canSubmit) {
                                    unawaited(_handleSubmit());
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 2. Date + Today / Tomorrow chips
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(2),
                              child: _DateFieldSection(
                                date: state.date,
                                today: today,
                                tomorrow: tomorrow,
                                onPickDate: () => _pickDate(state),
                                onSelectDate: controller.setDate,
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 3. Task Type (Fixed / Flexible)
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(3),
                              child: _TaskTypeSection(
                                selected: state.kind,
                                onChanged: controller.setKind,
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 4. Time & Duration
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(4),
                              child: _TimeAndDurationSection(
                                state: state,
                                onPickTime: () => _pickTime(state),
                                onClearTime: () =>
                                    controller.setStartMinute(null),
                                onPickDuration: () => _pickDuration(state),
                              ),
                            ),

                            // 4b. "Usually takes" hint (R2)
                            if (state.durationHint != null) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              _UsuallyTakesHint(
                                title: state.title.trim(),
                                hint: state.durationHint!,
                                onUse: controller.applyDurationHint,
                              ),
                            ],

                            // 5a. Conflict card
                            if (state.conflict != null) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              _ConflictCard(
                                conflict: state.conflict!,
                                userDate: state.date,
                                onStartAfter:
                                    state.conflict!.suggestedStartMinute != null
                                    ? controller.applyConflictSuggestionStartAt
                                    : null,
                                onMakeFlexible: controller
                                    .applyConflictSuggestionMakeFlexible,
                              ),
                            ]
                            // 5b. Midnight-crossing card
                            else if (state.crossesMidnight) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              _MidnightCard(
                                state: state,
                                today: today,
                                selectedLabel: selectedLabel,
                              ),
                            ],
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 6. Label row
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(5),
                              child: _FormSectionField(
                                label: 'Label',
                                semanticLabel: 'Label: $labelName',
                                onTap: () => _pickLabel(state),
                                leading: Container(
                                  width: PlanBPrimitives.size4,
                                  height: PlanBPrimitives.size4,
                                  decoration: BoxDecoration(
                                    color: LabelColour.resolveOrNoLabel(
                                      selectedLabel?.colourKey,
                                      theme.brightness,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                value: selectedLabel?.name ?? 'No label',
                                isPlaceholder: selectedLabel == null,
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 7. Repeat row
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(6),
                              child: _FormSectionField(
                                label: 'Repeat',
                                semanticLabel: 'Repeat: $repeatSummary',
                                enabled: state.canEditRepeat,
                                errorText: state.repeatError,
                                helperText: state.canEditRepeat
                                    ? null
                                    : 'Editing only this occurrence',
                                onTap: state.canEditRepeat
                                    ? () => _pickRepeat(state)
                                    : null,
                                leading: Icon(
                                  Icons.repeat_rounded,
                                  size: PlanBPrimitives.size8,
                                  color: state.canEditRepeat
                                      ? colors.iconDefault
                                      : colors.textDisabled,
                                ),
                                value: state.repeat.summary(state.date),
                              ),
                            ),
                            const SizedBox(height: PlanBPrimitives.spacing5),

                            // 8. Remind me row
                            FocusTraversalOrder(
                              order: const NumericFocusOrder(7),
                              child: _FormSectionField(
                                label: 'Remind me',
                                semanticLabel: state.hasTime
                                    ? 'Remind me: $reminderLabel'
                                    : 'Remind me: unavailable until a start '
                                          'time is set',
                                enabled: state.hasTime,
                                onTap: state.hasTime
                                    ? () => _pickReminder(state)
                                    : null,
                                leading: Icon(
                                  Icons.notifications_none_rounded,
                                  size: PlanBPrimitives.size8,
                                  color: state.hasTime
                                      ? colors.iconDefault
                                      : colors.textDisabled,
                                ),
                                value: state.hasTime
                                    ? formatReminderOffset(
                                        state.effectiveRemindOffsetMin,
                                      )
                                    : 'Set a start time to add a reminder',
                                isPlaceholder:
                                    !state.hasTime ||
                                    state.effectiveRemindOffsetMin == null,
                                helperText: state.kind == TaskKind.fixed
                                    ? 'Default for timed Fixed tasks. '
                                          'Change it per task.'
                                    : 'Off by default for Flexible tasks.',
                              ),
                            ),

                            // 9. Fit / Anytime status banner
                            if (state.conflict == null &&
                                !state.crossesMidnight) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              _StatusInfoBanner(state: state, today: today),
                            ],

                            // 9b. Dump conversion info notice
                            if (isFromDump) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              _DumpClearedInfoNotice(isDark: theme.isDark),
                            ],

                            // 10. General error banner
                            if (state.generalError != null) ...[
                              const SizedBox(height: PlanBPrimitives.spacing4),
                              Container(
                                padding: const EdgeInsets.all(
                                  PlanBPrimitives.spacing3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.colorsErrorLight,
                                  borderRadius: BorderRadius.circular(
                                    PlanBPrimitives.border8,
                                  ),
                                ),
                                child: Text(
                                  state.generalError!,
                                  style: PlanBTypography.paragraphSmMedium
                                      .copyWith(color: colors.textError),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),

              // Sticky footer CTA
              Container(
                decoration: BoxDecoration(
                  color: colors.surfaceDefault,
                  border: Border(top: BorderSide(color: colors.borderDefault)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing5,
                      vertical: PlanBPrimitives.spacing4,
                    ),
                    child: FocusTraversalOrder(
                      order: const NumericFocusOrder(8),
                      child: PlanBButton(
                        label: primaryCtaLabel,
                        expand: true,
                        onPressed: canSubmit ? _handleSubmit : null,
                      ),
                    ),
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

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing2,
        PlanBPrimitives.spacing2,
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing2,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Close',
            child: InkWell(
              onTap: onBack,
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
              title,
              style: PlanBTypography.h6.copyWith(
                fontSize: 18,
                color: colors.textDefault,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateFieldSection extends StatelessWidget {
  const _DateFieldSection({
    required this.date,
    required this.today,
    required this.tomorrow,
    required this.onPickDate,
    required this.onSelectDate,
  });

  final DateTime date;
  final DateTime today;
  final DateTime tomorrow;
  final VoidCallback onPickDate;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final isToday = isSameCalendarDate(date, today);
    final isTomorrow = isSameCalendarDate(date, tomorrow);
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final dateBox = Semantics(
      button: true,
      label: 'Date: ${formatFormDate(date)}',
      child: InkWell(
        onTap: onPickDate,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing3,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            border: Border.all(color: colors.borderTertiaryLight),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  formatFormDate(date),
                  style: PlanBTypography.bodyMedium.copyWith(
                    color: colors.textDefault,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Icon(
                Icons.calendar_today_outlined,
                size: PlanBPrimitives.size8,
                color: colors.iconDefault,
              ),
            ],
          ),
        ),
      ),
    );

    final chips = Wrap(
      spacing: PlanBPrimitives.spacing2,
      runSpacing: PlanBPrimitives.spacing1,
      children: [
        PlanBChipSm(
          label: 'Today',
          selected: isToday,
          onTap: () => onSelectDate(today),
        ),
        PlanBChipSm(
          label: 'Tomorrow',
          selected: isTomorrow,
          onTap: () => onSelectDate(tomorrow),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date',
          style: PlanBTypography.bodySemiBold.copyWith(
            color: colors.textDefault,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 330 || textScale > 1.35) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dateBox,
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  chips,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: dateBox),
                const SizedBox(width: PlanBPrimitives.spacing2),
                PlanBChipSm(
                  label: 'Today',
                  selected: isToday,
                  onTap: () => onSelectDate(today),
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
                PlanBChipSm(
                  label: 'Tomorrow',
                  selected: isTomorrow,
                  onTap: () => onSelectDate(tomorrow),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TaskTypeSection extends StatelessWidget {
  const _TaskTypeSection({required this.selected, required this.onChanged});

  final TaskKind selected;
  final ValueChanged<TaskKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Task Type',
          style: PlanBTypography.bodySemiBold.copyWith(
            color: colors.textDefault,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
          decoration: BoxDecoration(
            color: colors.surfaceTertiaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: _TypeSegmentButton(
                  label: 'Fixed',
                  icon: Icons.lock_outline_rounded,
                  selected: selected == TaskKind.fixed,
                  isDark: theme.isDark,
                  colors: colors,
                  onTap: () => onChanged(TaskKind.fixed),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing1),
              Expanded(
                child: _TypeSegmentButton(
                  label: 'Flexible',
                  icon: Icons.swap_horiz_rounded,
                  selected: selected == TaskKind.flexible,
                  isDark: theme.isDark,
                  colors: colors,
                  onTap: () => onChanged(TaskKind.flexible),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypeSegmentButton extends StatelessWidget {
  const _TypeSegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final PlanBColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (isDark ? colors.surfaceSecondary : colors.surfaceDefault)
        : Colors.transparent;
    final fgColor = selected ? colors.textDefault : colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing2,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: PlanBPrimitives.size8, color: fgColor),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Flexible(
                child: Text(
                  label,
                  style:
                      (selected
                              ? PlanBTypography.bodySemiBold
                              : PlanBTypography.bodyMedium)
                          .copyWith(color: fgColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeAndDurationSection extends StatelessWidget {
  const _TimeAndDurationSection({
    required this.state,
    required this.onPickTime,
    required this.onClearTime,
    required this.onPickDuration,
  });

  final TaskFormState state;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;
  final VoidCallback onPickDuration;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final hasConflict = state.conflict != null;
    final highlightFixedTime = !hasConflict && state.isFixedWithoutTime;
    final useErrorBorder = hasConflict || highlightFixedTime;

    final timeSurface = useErrorBorder
        ? (theme.isDark
              ? colors.colorsErrorLight.withValues(alpha: 0.45)
              : colors.colorsErrorLight.withValues(alpha: 0.6))
        : colors.surfaceDefault;

    final timeText = state.startMinute != null
        ? formatMinuteOfDay(state.startMinute!)
        : state.kind == TaskKind.fixed
        ? 'Start time'
        : 'Anytime';

    final timeColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Time',
              style: PlanBTypography.bodySemiBold.copyWith(
                color: colors.textDefault,
              ),
            ),
            if (hasConflict)
              Text(
                'Clashes',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textError,
                ),
              )
            else if (highlightFixedTime)
              Text(
                'Boosts follow-through',
                key: const Key('create_task_fixed_time_nudge'),
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textError,
                ),
              )
            else if (!state.hasTime && state.isLeisureFlexible)
              Text(
                'Leisure = Anytime',
                key: const Key('create_task_leisure_anytime'),
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
              )
            else if (!state.hasTime && state.kind == TaskKind.flexible)
              Text(
                'Optional',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Semantics(
          button: true,
          label: state.hasTime ? 'Start time: $timeText' : 'Set start time',
          child: InkWell(
            onTap: onPickTime,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
              ),
              padding: const EdgeInsets.only(
                left: PlanBPrimitives.spacing3,
                right: PlanBPrimitives.spacing2,
              ),
              decoration: BoxDecoration(
                color: timeSurface,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                border: Border.all(
                  color: useErrorBorder
                      ? colors.borderError
                      : colors.borderTertiaryLight,
                  width: useErrorBorder
                      ? PlanBPrimitives.border3
                      : PlanBPrimitives.border2,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: PlanBPrimitives.spacing3,
                      ),
                      child: Text(
                        timeText,
                        style: PlanBTypography.bodyMedium.copyWith(
                          color: state.hasTime
                              ? colors.textDefault
                              : colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (state.hasTime)
                    Semantics(
                      button: true,
                      label: 'Clear start time',
                      child: InkWell(
                        onTap: onClearTime,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border100,
                        ),
                        child: SizedBox(
                          width: PlanBMetrics.layoutMinTapTarget,
                          height: PlanBMetrics.layoutMinTapTarget,
                          child: Icon(
                            Icons.close_rounded,
                            size: PlanBPrimitives.size7,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(
                        right: PlanBPrimitives.spacing1,
                      ),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: PlanBPrimitives.size9,
                        color: colors.iconDefault,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    final durationColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Duration',
          style: PlanBTypography.bodySemiBold.copyWith(
            color: colors.textDefault,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Semantics(
          button: true,
          label: 'Duration: ${formatDurationLower(state.durationMin)}',
          child: InkWell(
            onTap: onPickDuration,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing3,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceDefault,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                border: Border.all(
                  color: state.durationError != null
                      ? colors.borderError
                      : colors.borderTertiaryLight,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatDurationLower(state.durationMin),
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textDefault,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Icon(
                    Icons.timelapse_rounded,
                    size: PlanBPrimitives.size9,
                    color: colors.iconDefault,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 300 || textScale > 1.4) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  timeColumn,
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  durationColumn,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: timeColumn),
                const SizedBox(width: PlanBPrimitives.spacing3),
                Expanded(child: durationColumn),
              ],
            );
          },
        ),
        if (state.durationError != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            state.durationError!,
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textError,
            ),
          ),
        ],
      ],
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({
    required this.conflict,
    required this.userDate,
    required this.onStartAfter,
    required this.onMakeFlexible,
  });

  final TaskFormConflict conflict;
  final DateTime userDate;
  final VoidCallback? onStartAfter;
  final VoidCallback onMakeFlexible;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final other = conflict.conflictingTask;
    final otherRange = formatTaskTimeRange(other) ?? '';
    final isDifferentDay = !isSameCalendarDate(conflict.conflictDate, userDate);
    final datePart = isDifferentDay
        ? ' on ${formatWeekdayDayMonth(conflict.conflictDate)}'
        : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.colorsErrorLight,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: PlanBPrimitives.size8,
                color: colors.textError,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  'Overlaps a Fixed task',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textError,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            '\u201c${other.title}\u201d is Fixed from $otherRange$datePart. '
            'Two Fixed tasks can\u2019t share the same time.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              if (onStartAfter != null && conflict.suggestedStartMinute != null)
                _ConflictActionPill(
                  label:
                      'Start at '
                      '${formatMinuteOfDay(conflict.suggestedStartMinute!)}',
                  borderColor: colors.borderError,
                  textColor: colors.textError,
                  onTap: onStartAfter!,
                ),
              _ConflictActionPill(
                label: 'Make it Flexible',
                borderColor: colors.borderDisabled,
                textColor: colors.textDefault,
                onTap: onMakeFlexible,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConflictActionPill extends StatelessWidget {
  const _ConflictActionPill({
    required this.label,
    required this.borderColor,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color borderColor;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: label,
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
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                label,
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MidnightCard extends StatelessWidget {
  const _MidnightCard({
    required this.state,
    required this.today,
    required this.selectedLabel,
  });

  final TaskFormState state;
  final DateTime today;
  final LabelModel? selectedLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final startDate = state.date;
    final endDate = state.effectiveCountDate;
    final startMin = state.startMinute!;
    final endMin = state.displayEndMinute!;
    final eveningMin = (minutesPerDay - startMin).clamp(1, minutesPerDay);
    final totalMin = state.durationMin.clamp(1, minutesPerDay);
    final barColor = selectedLabel != null
        ? LabelColour.resolveOrNoLabel(
            selectedLabel!.colourKey,
            theme.brightness,
          )
        : colors.colorsGreen;
    final trackColor = theme.isDark
        ? colors.surfaceSecondary
        : PlanBPrimitives.primaryNeutral100;

    final startDayPhrase = isSameCalendarDate(startDate, today)
        ? 'Today'
        : weekdayShortName(startDate.weekday);
    final nextDayPhrase = isSameCalendarDate(endDate, addDays(today, 1))
        ? 'tomorrow'
        : formatWeekdayDayMonth(endDate);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceBrandTint,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.dark_mode_outlined,
                size: PlanBPrimitives.size8,
                color: colors.textBrand,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  'Counts toward ${formatWeekdayDayMonth(endDate)}',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textBrand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            '${formatTimeRange(startMin, endMin)} crosses midnight, so all '
            '${formatDurationLong(state.durationMin)} come out of '
            '$nextDayPhrase\u2019s 24h. $startDayPhrase stays as it is.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          // Evening-before bar (faded tail)
          Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  weekdayShortName(startDate.weekday),
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (minutesPerDay - eveningMin > 0)
                          Expanded(
                            flex: minutesPerDay - eveningMin,
                            child: ColoredBox(color: trackColor),
                          ),
                        Expanded(
                          flex: eveningMin,
                          child: ColoredBox(
                            color: barColor.withValues(alpha: 0.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // End-day bar (solid block counting full duration)
          Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  weekdayShortName(endDate.weekday),
                  style: PlanBTypography.captionsMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textDefault,
                  ),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: totalMin,
                          child: ColoredBox(color: barColor),
                        ),
                        if (minutesPerDay - totalMin > 0)
                          Expanded(
                            flex: minutesPerDay - totalMin,
                            child: ColoredBox(color: trackColor),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormSectionField extends StatelessWidget {
  const _FormSectionField({
    required this.label,
    required this.value,
    required this.leading,
    required this.semanticLabel,
    this.onTap,
    this.enabled = true,
    this.isPlaceholder = false,
    this.errorText,
    this.helperText,
  });

  final String label;
  final String value;
  final Widget leading;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool enabled;
  final bool isPlaceholder;
  final String? errorText;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final bgColor = enabled ? colors.surfaceDefault : colors.surfaceDisabled;
    final textColor = !enabled
        ? colors.textDisabled
        : isPlaceholder
        ? colors.textSecondary
        : colors.textDefault;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: PlanBTypography.bodySemiBold.copyWith(
            color: enabled ? colors.textDefault : colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        Semantics(
          button: enabled && onTap != null,
          enabled: enabled,
          label: semanticLabel,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing3,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                border: Border.all(
                  color: errorText != null
                      ? colors.borderError
                      : colors.borderTertiaryLight,
                ),
              ),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: PlanBPrimitives.spacing3),
                  Expanded(
                    child: Text(
                      value,
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: textColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: PlanBPrimitives.size8,
                    color: enabled ? colors.textSecondary : colors.textDisabled,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            helperText!,
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
        if (errorText != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            errorText!,
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textError,
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusInfoBanner extends StatelessWidget {
  const _StatusInfoBanner({required this.state, required this.today});

  final TaskFormState state;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final impact = state.budgetImpact;

    if (!state.hasTime && state.isLeisureFlexible) {
      return _InfoPill(
        key: const Key('create_task_leisure_info'),
        backgroundColor: colors.surfaceBrandTint,
        iconColor: colors.textBrand,
        text: 'Free time doesn\u2019t need a timestamp. You can still add one.',
      );
    }

    if (!state.hasTime && state.kind == TaskKind.flexible) {
      final isToday = isSameCalendarDate(state.effectiveCountDate, today);
      final groupName = isToday ? 'Anytime today' : 'Anytime';
      return _InfoPill(
        backgroundColor: colors.surfaceBrandTint,
        iconColor: colors.textBrand,
        text: 'No time set \u00b7 shows under \u201c$groupName\u201d on Home',
      );
    }

    if (impact == null) return const SizedBox.shrink();

    if (impact.isOverBudget) {
      return _InfoPill(
        backgroundColor: colors.colorsWarningLight,
        iconColor: theme.isDark
            ? colors.colorsWarning
            : PlanBPrimitives.primaryWarning700,
        text:
            'Over 24h by ${formatDurationLower(impact.overByMin)} '
            '\u00b7 you can adjust Flexible tasks later',
      );
    }

    return _InfoPill(
      backgroundColor: theme.isDark
          ? colors.surfaceSecondary
          : colors.colorsSuccessLight,
      iconColor: colors.colorsGreen,
      text:
          'Fits your day \u00b7 '
          '${formatDurationLower(impact.availableAfterMin)} '
          'still available after this',
    );
  }
}

/// "Usually takes" duration hint card (R2, Figma `2196:78768`).
class _UsuallyTakesHint extends StatelessWidget {
  const _UsuallyTakesHint({
    required this.title,
    required this.hint,
    required this.onUse,
  });

  final String title;
  final DurationHint hint;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final typical = formatDurationLower(hint.typicalMin);
    final basis = hint.ranOverCount > 0
        ? 'Based on your last ${hint.sampleCount} \u00b7 from '
              '\u201cran over\u201d check-ins'
        : 'Based on your last ${hint.sampleCount} check-ins';
    return Container(
      key: const Key('create_task_duration_hint'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing3,
        vertical: PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your $title tasks usually run $typical',
                  style: PlanBTypography.paragraphSmMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.textDefault,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  basis,
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Semantics(
            button: true,
            label: 'Use $typical',
            child: InkWell(
              key: const Key('create_task_duration_hint_use'),
              onTap: onUse,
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
                      vertical: PlanBPrimitives.spacing1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceBrand,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                    ),
                    child: Text(
                      'Use $typical',
                      style: PlanBTypography.captionsMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textOnBrand,
                      ),
                    ),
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.backgroundColor,
    super.key,
    required this.iconColor,
    required this.text,
  });

  final Color backgroundColor;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing3,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: PlanBPrimitives.size7,
            color: iconColor,
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Expanded(
            child: Text(
              text,
              style: PlanBTypography.paragraphSmMedium.copyWith(
                color: colors.textDefault,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FromDumpBanner extends StatelessWidget {
  const _FromDumpBanner({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('create_task_from_dump_banner'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing3,
        vertical: PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: colors.sectionTaskDump.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
      ),
      child: Row(
        children: [
          Icon(
            Icons.schedule_rounded,
            size: PlanBPrimitives.size7,
            color: colors.sectionTaskDump,
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Expanded(
            child: Text(
              'From Task Dump',
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.sectionTaskDump,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DumpClearedInfoNotice extends StatelessWidget {
  const _DumpClearedInfoNotice({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('create_task_dump_cleared_notice'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing3,
        vertical: PlanBPrimitives.spacing3,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surfaceTertiaryDark
            : colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: PlanBPrimitives.size7,
            color: colors.textSecondary,
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Expanded(
            child: Text(
              'Once scheduled, this dump task moves to Cleared and stays '
              'linked to the calendar task.',
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textDefault,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
