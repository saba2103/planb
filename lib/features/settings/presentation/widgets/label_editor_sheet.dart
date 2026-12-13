import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_colour_swatch_picker.dart';
import 'package:planb/core/widgets/planb_text_input.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

typedef SaveLabelCallback = Future<String?> Function({
  required String name,
  required LabelColour colour,
});

/// Bottom sheet matching Figma `PlanB/Settings-Labels-New` (`2177:70809`) used
/// for both creating a new label and renaming/recolouring an existing label.
class LabelEditorSheet extends StatefulWidget {
  const LabelEditorSheet({
    required this.onSave,
    super.key,
    this.existingLabel,
    this.initialName,
    this.initialColour,
  });

  final LabelModel? existingLabel;
  final String? initialName;
  final LabelColour? initialColour;
  final SaveLabelCallback onSave;

  @override
  State<LabelEditorSheet> createState() => _LabelEditorSheetState();
}

class _LabelEditorSheetState extends State<LabelEditorSheet> {
  late final TextEditingController _nameController;
  late LabelColour _selectedColour;
  String? _errorText;
  bool _isSaving = false;

  bool get _isEditing => widget.existingLabel != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingLabel?.name ?? widget.initialName ?? '',
    );
    _selectedColour =
        widget.initialColour ??
        LabelColour.fromKey(widget.existingLabel?.colourKey) ??
        LabelColour.blue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = 'Give this label a name.');
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    final error = await widget.onSave(name: trimmed, colour: _selectedColour);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorText = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final previewName = _nameController.text.trim().isEmpty
        ? 'Study'
        : _nameController.text.trim();
    final swatchColor = _selectedColour.resolve(theme.brightness);
    final chipBg = swatchColor.withValues(alpha: theme.isDark ? 0.22 : 0.14);
    final chipTextColor =
        _selectedColour == LabelColour.light ||
            _selectedColour == LabelColour.yellow
        ? colors.textDefault
        : swatchColor;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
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
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit label' : 'New label',
                    style: PlanBTypography.h6.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Close',
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(false),
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border8,
                    ),
                    child: SizedBox(
                      width: PlanBMetrics.layoutMinTapTarget,
                      height: PlanBMetrics.layoutMinTapTarget,
                      child: Icon(
                        Icons.close_rounded,
                        size: PlanBPrimitives.size9,
                        color: colors.iconDefault,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            PlanBTextInput(
              key: const Key('label_editor_name_input'),
              title: 'Label name',
              placeholder: 'e.g. Study',
              controller: _nameController,
              errorText: _errorText,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _errorText = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            Text(
              'Colour',
              style: PlanBTypography.bodySemiBold.copyWith(
                color: colors.textDefault,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            PlanBColourSwatchPicker(
              selected: _selectedColour,
              onSelected: (colour) => setState(() => _selectedColour = colour),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Every task labelled \u201C$previewName\u201D will use this '
              'colour.',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                Text(
                  'Preview',
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Container(
                  key: const Key('label_editor_preview_chip'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing3,
                    vertical: PlanBPrimitives.border7,
                  ),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border100,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: PlanBPrimitives.size1,
                        height: PlanBPrimitives.size1,
                        decoration: BoxDecoration(
                          color: swatchColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.border7),
                      Text(
                        previewName,
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: chipTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PlanBButton(
              key: const Key('label_editor_save_button'),
              label: _isSaving ? 'Saving…' : 'Save label',
              expand: true,
              onPressed: _isSaving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Presents [LabelEditorSheet] as a rounded modal bottom sheet.
Future<bool?> showLabelEditorSheet(
  BuildContext context, {
  required SaveLabelCallback onSave,
  LabelModel? existingLabel,
}) {
  final colors = context.planBColors;
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: colors.surfaceDefault,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PlanBPrimitives.border12),
      ),
    ),
    builder: (_) =>
        LabelEditorSheet(existingLabel: existingLabel, onSave: onSave),
  );
}

/// Confirmation dialog shown before deleting a label, reassuring the user that
/// tasks keep existing with no label (subtle grey).
Future<bool> showDeleteLabelConfirmDialog(
  BuildContext context, {
  required String labelName,
  required int taskCount,
}) async {
  final colors = context.planBColors;
  final countDetail = taskCount == 0
      ? 'This label is not currently assigned to any tasks.'
      : taskCount == 1
      ? '1 task with this label will keep existing with no label (grey).'
      : '$taskCount tasks with this label will keep existing with no label '
            '(grey).';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        key: const Key('delete_label_confirm_dialog'),
        backgroundColor: colors.surfaceDefault,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          side: BorderSide(color: colors.borderDefault),
        ),
        title: Text(
          'Delete \u201C$labelName\u201D?',
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        content: Text(
          countDetail,
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SettingsDestructiveButton(
                key: const Key('delete_label_confirm_button'),
                label: 'Delete label',
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              PlanBButton(
                label: 'Cancel',
                variant: PlanBButtonVariant.outline,
                expand: true,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ],
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
