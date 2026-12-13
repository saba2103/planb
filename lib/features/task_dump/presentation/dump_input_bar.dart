import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Bottom-pinned Task Dump input bar matching Figma `PlanB/Dump` (`2157:49406`,
/// `2157:49424`, `2182:73409`).
///
/// Title-only fast capture with:
/// - `"Dump a task"` text field (Enter submits).
/// - Circular orange Voice Dump mic button (`>= 44 px` tap target), hidden
///   where speech recognition is unavailable (e.g. Firefox, Brave).
/// - `"Add"` ghost CTA button.
class DumpInputBar extends StatelessWidget {
  const DumpInputBar({
    required this.controller,
    required this.focusNode,
    required this.canSubmit,
    required this.showMicButton,
    required this.onChanged,
    required this.onSubmit,
    required this.onTapMic,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool canSubmit;
  final bool showMicButton;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final VoidCallback onTapMic;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final surfaceColor = theme.isDark
        ? colors.surfaceTertiaryDark
        : colors.surfaceTertiaryLight2;

    return DecoratedBox(
      key: const Key('dump_input_bar'),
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
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('dump_input_field'),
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
                      hintText: 'Dump a task',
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
                ),
                if (showMicButton) ...[
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Semantics(
                    button: true,
                    label: 'Voice Dump',
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: const Key('dump_mic_button'),
                        onTap: onTapMic,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: PlanBMetrics.layoutMinTapTarget,
                          height: PlanBMetrics.layoutMinTapTarget,
                          child: Center(
                            child: Container(
                              width: PlanBPrimitives.size13, // 40 px circle
                              height: PlanBPrimitives.size13,
                              decoration: BoxDecoration(
                                color: colors.sectionTaskDump,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.mic_none_rounded,
                                size: PlanBPrimitives.size9,
                                color: colors.textOnBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: PlanBPrimitives.spacing1),
                PlanBButton(
                  key: const Key('dump_add_button'),
                  label: 'Add',
                  variant: PlanBButtonVariant.ghost,
                  onPressed: canSubmit ? onSubmit : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
