import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_chips.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_when_chips.dart';

/// Bottom pinned Todo input bar matching Figma `PlanB/Todo` (`Input+Calendar`).
///
/// Features:
/// - `"Add a todo"` text field (Enter submits on web and mobile).
/// - `Today`, `Tomorrow`, and calendar date-picker chips (plus an active chip
///   for any custom picked date).
/// - `"Add"` ghost button.
/// - R3 "When will you do it? Optional" chips above the input while
///   [showWhenChips] is true.
class TodoInputBar extends StatelessWidget {
  const TodoInputBar({
    required this.controller,
    required this.focusNode,
    required this.today,
    required this.selectedDate,
    required this.canSubmit,
    required this.onChanged,
    required this.onSelectDate,
    required this.onPickDate,
    required this.onSubmit,
    this.whenSlot,
    this.showWhenChips = false,
    this.onWhenChanged,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final DateTime today;
  final DateTime selectedDate;
  final bool canSubmit;
  final ValueChanged<String> onChanged;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final TodoWhenSlot? whenSlot;
  final bool showWhenChips;
  final ValueChanged<TodoWhenSlot?>? onWhenChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final normalizedToday = dateOnly(today);
    final tomorrow = addDays(normalizedToday, 1);
    final normalizedSelected = dateOnly(selectedDate);

    final isTodaySelected = isSameCalendarDate(
      normalizedSelected,
      normalizedToday,
    );
    final isTomorrowSelected = isSameCalendarDate(normalizedSelected, tomorrow);
    final isCustomDate = !isTodaySelected && !isTomorrowSelected;

    final surfaceColor = theme.isDark
        ? colors.surfaceTertiaryDark
        : colors.surfaceTertiaryLight2;

    final inputBar = DecoratedBox(
      key: const Key('todo_input_bar'),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(top: BorderSide(color: colors.borderDefault)),
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PlanBPrimitives.spacing5,
              PlanBPrimitives.spacing3,
              PlanBPrimitives.spacing3,
              PlanBPrimitives.spacing3,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('todo_input_field'),
                  controller: controller,
                  focusNode: focusNode,
                  textInputAction: TextInputAction.done,
                  style: PlanBTypography.displayMedium.copyWith(
                    color: colors.textDefault,
                  ),
                  cursorColor: colors.textDefault,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Add a todo',
                    hintStyle: PlanBTypography.displayMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: PlanBPrimitives.spacing2,
                    ),
                  ),
                  onChanged: onChanged,
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      onSubmit();
                    }
                  },
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: PlanBPrimitives.spacing2,
                        runSpacing: PlanBPrimitives.spacing1,
                        children: [
                          PlanBChipSm(
                            key: const Key('todo_chip_today'),
                            label: 'Today',
                            selected: isTodaySelected,
                            onTap: () => onSelectDate(normalizedToday),
                          ),
                          PlanBChipSm(
                            key: const Key('todo_chip_tomorrow'),
                            label: 'Tomorrow',
                            selected: isTomorrowSelected,
                            onTap: () => onSelectDate(tomorrow),
                          ),
                          if (isCustomDate)
                            PlanBChipSm(
                              key: const Key('todo_chip_custom_date'),
                              label: formatTodoShortDate(
                                normalizedSelected,
                                normalizedToday,
                              ),
                              leadingIcon: Icons.calendar_today_outlined,
                              selected: true,
                              onTap: onPickDate,
                            )
                          else
                            Semantics(
                              button: true,
                              label: 'Pick a date',
                              child: InkWell(
                                key: const Key('todo_chip_pick_date'),
                                onTap: onPickDate,
                                borderRadius: BorderRadius.circular(
                                  PlanBMetrics.buttonBorderRadius,
                                ),
                                child: SizedBox(
                                  width: PlanBMetrics.layoutMinTapTarget,
                                  height: PlanBMetrics.layoutMinTapTarget,
                                  child: Center(
                                    child: Icon(
                                      Icons.calendar_today_outlined,
                                      size: PlanBPrimitives.size9,
                                      color: colors.iconDefault,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    PlanBButton(
                      key: const Key('todo_add_button'),
                      label: 'Add',
                      variant: PlanBButtonVariant.ghost,
                      onPressed: canSubmit ? onSubmit : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Always a Column so the keyed input bar keeps its element (and the text
    // field its focus) when the chips band appears or hides.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showWhenChips && onWhenChanged != null)
          DecoratedBox(
            key: const Key('todo_when_chips_band'),
            decoration: BoxDecoration(
              color: colors.surfaceDefault,
              border: Border(top: BorderSide(color: colors.borderDefault)),
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PlanBPrimitives.spacing5,
                    PlanBPrimitives.spacing3,
                    PlanBPrimitives.spacing5,
                    PlanBPrimitives.spacing1,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TodoWhenChips(
                      selected: whenSlot,
                      onChanged: onWhenChanged!,
                    ),
                  ),
                ),
              ),
            ),
          ),
        inputBar,
      ],
    );
  }
}
