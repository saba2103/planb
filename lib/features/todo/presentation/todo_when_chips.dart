import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_chips.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';

/// "When will you do it? Optional" chips (Figma R3 When chips `2197:78708`).
///
/// Tapping the selected chip again clears it. Wrapped in a
/// [TextFieldTapRegion] so tapping a chip keeps the todo text field focused.
class TodoWhenChips extends StatelessWidget {
  const TodoWhenChips({
    required this.selected,
    required this.onChanged,
    this.showPrompt = true,
    super.key,
  });

  final TodoWhenSlot? selected;
  final ValueChanged<TodoWhenSlot?> onChanged;
  final bool showPrompt;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showPrompt)
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'When will you do it?',
                    style: PlanBTypography.captionsMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textDefault,
                    ),
                  ),
                  const TextSpan(text: '  '),
                  TextSpan(
                    text: 'Optional',
                    style: PlanBTypography.captionsSmRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              for (final slot in TodoWhenSlot.values)
                PlanBChipSm(
                  key: Key('todo_when_chip_${slot.key}'),
                  label: slot.label,
                  leadingIcon: slot == TodoWhenSlot.morning
                      ? Icons.wb_sunny_outlined
                      : null,
                  selected: slot == selected,
                  selectedColor: colors.sectionTodo,
                  onTap: () => onChanged(slot == selected ? null : slot),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small when tag shown next to a todo title.
class TodoWhenTag extends StatelessWidget {
  const TodoWhenTag({required this.slot, super.key});

  final TodoWhenSlot slot;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing1 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.sectionTodo.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(PlanBMetrics.chipSmBorderRadius),
      ),
      child: Text(
        slot.label,
        style: PlanBTypography.captionsSmMedium.copyWith(
          color: colors.textDefault,
        ),
      ),
    );
  }
}
