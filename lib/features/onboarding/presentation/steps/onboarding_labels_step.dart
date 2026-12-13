import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

typedef OnboardingLabelSaveCallback = String? Function({
  required String name,
  required String colourKey,
});

/// Step 5 of 8 — Editable starter labels matching Figma
/// `PlanB/Onboarding-Labels` (`2178:71189`).
class OnboardingLabelsStep extends StatelessWidget {
  const OnboardingLabelsStep({
    required this.labels,
    required this.onAddLabel,
    required this.onUpdateLabel,
    required this.onRemoveLabel,
    super.key,
  });

  final List<OnboardingLabelDraft> labels;
  final OnboardingLabelSaveCallback onAddLabel;
  final String? Function({
    required String key,
    required String name,
    required String colourKey,
  })
  onUpdateLabel;
  final ValueChanged<String> onRemoveLabel;

  Future<void> _openEditor(
    BuildContext context, {
    OnboardingLabelDraft? existing,
  }) async {
    await showPlanBAdaptiveSheet<void>(
      context: context,
      builder: (_) => _OnboardingLabelEditorSheet(
        existing: existing,
        onSave: ({required name, required colourKey}) {
          if (existing == null) {
            return onAddLabel(name: name, colourKey: colourKey);
          }
          return onUpdateLabel(
            key: existing.key,
            name: name,
            colourKey: colourKey,
          );
        },
        onDelete: existing == null
            ? null
            : () {
                onRemoveLabel(existing.key);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Give your day colour',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Each label owns a colour. Work is always blue, Health always pink, '
          'everywhere in the app.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Wrap(
          spacing: PlanBPrimitives.spacing2,
          runSpacing: PlanBPrimitives.spacing2,
          children: [
            for (final label in labels)
              _StarterLabelPill(
                label: label,
                brightness: theme.brightness,
                onTap: () => _openEditor(context, existing: label),
              ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: 'Add label',
            child: InkWell(
              key: const Key('onboarding_add_label_button'),
              onTap: () => _openEditor(context),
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
                        'Add label',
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
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'You can rename, recolour or add labels any time in Settings.',
          style: PlanBTypography.paragraphSmMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _StarterLabelPill extends StatelessWidget {
  const _StarterLabelPill({
    required this.label,
    required this.brightness,
    required this.onTap,
  });

  final OnboardingLabelDraft label;
  final Brightness brightness;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = LabelColour.fromKey(label.colourKey) ?? LabelColour.blue;
    final bg = palette.resolve(brightness);
    final fg = palette.foregroundOn(brightness);

    return Semantics(
      button: true,
      label: '${label.name} label, ${palette.label}. Tap to edit.',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
        child: InkWell(
          key: Key('onboarding_label_chip_${label.key}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing4,
                vertical: PlanBPrimitives.spacing2,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label.name,
                  style: PlanBTypography.bodySemiBold.copyWith(color: fg),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingLabelEditorSheet extends StatefulWidget {
  const _OnboardingLabelEditorSheet({
    required this.onSave,
    this.existing,
    this.onDelete,
  });

  final OnboardingLabelDraft? existing;
  final OnboardingLabelSaveCallback onSave;
  final VoidCallback? onDelete;

  @override
  State<_OnboardingLabelEditorSheet> createState() =>
      _OnboardingLabelEditorSheetState();
}

class _OnboardingLabelEditorSheetState
    extends State<_OnboardingLabelEditorSheet> {
  late final TextEditingController _nameController;
  late LabelColour _selectedColour;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedColour =
        LabelColour.fromKey(widget.existing?.colourKey) ?? LabelColour.blue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.onSave(
      name: _nameController.text,
      colourKey: _selectedColour.key,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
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
            isEdit ? 'Edit label' : 'New label',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          PlanBTextInput(
            key: const Key('onboarding_label_editor_name'),
            controller: _nameController,
            title: 'Label name',
            placeholder: 'e.g. Study',
            errorText: _error,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_error != null) {
                setState(() => _error = null);
              }
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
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
          const SizedBox(height: PlanBPrimitives.spacing5),
          PlanBButton(
            key: const Key('onboarding_label_editor_save'),
            label: isEdit ? 'Save label' : 'Add label',
            expand: true,
            onPressed: _submit,
          ),
          if (widget.onDelete != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            PlanBButton(
              key: const Key('onboarding_label_editor_delete'),
              label: 'Remove label',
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
