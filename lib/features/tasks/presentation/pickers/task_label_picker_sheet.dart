import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';

/// Result wrapper distinguishing dismissing the Label picker (`null`) from
/// selecting `"No label"` (`TaskLabelSelection(null)`).
@immutable
class TaskLabelSelection {
  const TaskLabelSelection(this.labelId);

  final String? labelId;
}

typedef CreateInlineLabelCallback =
    Future<({LabelModel? label, String? error})> Function({
      required String name,
      required LabelColour colour,
    });

/// Label picker sheet matching Figma `PlanB/Add-Task-LabelPicker`
/// (`2179:71248`) with inline `"+ New label"` creation.
class TaskLabelPickerSheet extends ConsumerStatefulWidget {
  const TaskLabelPickerSheet({
    required this.selectedLabelId,
    required this.onCreateLabel,
    super.key,
    this.labelsOverride,
    this.initialShowCreate = false,
  });

  final String? selectedLabelId;
  final CreateInlineLabelCallback onCreateLabel;
  final List<LabelModel>? labelsOverride;
  final bool initialShowCreate;

  @override
  ConsumerState<TaskLabelPickerSheet> createState() =>
      _TaskLabelPickerSheetState();
}

class _TaskLabelPickerSheetState extends ConsumerState<TaskLabelPickerSheet> {
  late bool _showCreateForm;
  final TextEditingController _nameController = TextEditingController();
  LabelColour _selectedColour = LabelColour.blue;
  String? _createError;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _showCreateForm = widget.initialShowCreate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submitNewLabel() async {
    if (_isCreating) return;
    setState(() {
      _isCreating = true;
      _createError = null;
    });
    final result = await widget.onCreateLabel(
      name: _nameController.text,
      colour: _selectedColour,
    );
    if (!mounted) return;
    if (result.error != null || result.label == null) {
      setState(() {
        _isCreating = false;
        _createError = result.error ?? 'Could not create label.';
      });
      return;
    }
    Navigator.of(context).pop(TaskLabelSelection(result.label!.id));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final labels =
        widget.labelsOverride ??
        ref.watch(labelsStreamProvider).asData?.value ??
        const <LabelModel>[];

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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Label',
                  style: PlanBTypography.h6.copyWith(color: colors.textDefault),
                ),
              ),
              if (GoRouter.maybeOf(context) != null)
                Semantics(
                  button: true,
                  label: 'Manage labels',
                  child: InkWell(
                    key: const Key('task_label_picker_manage_button'),
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      unawaited(router.push('/settings/labels'));
                    },
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border8,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PlanBMetrics.layoutMinTapTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing2,
                        ),
                        child: Center(
                          child: Text(
                            'Manage',
                            style: PlanBTypography.captionsMedium.copyWith(
                              color: colors.textBrand,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            'One label per task. The label sets the colour.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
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
                _LabelOptionRow(
                  name: 'No label',
                  swatchColor: LabelColour.noLabel(theme.brightness),
                  selected: widget.selectedLabelId == null,
                  onTap: () =>
                      Navigator.of(context).pop(const TaskLabelSelection(null)),
                ),
                for (final label in labels) ...[
                  Divider(
                    height: PlanBPrimitives.border2,
                    thickness: PlanBPrimitives.border2,
                    color: colors.borderDefault,
                  ),
                  _LabelOptionRow(
                    name: label.name,
                    swatchColor: LabelColour.resolveOrNoLabel(
                      label.colourKey,
                      theme.brightness,
                    ),
                    selected: widget.selectedLabelId == label.id,
                    onTap: () =>
                        Navigator.of(context).pop(TaskLabelSelection(label.id)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          if (!_showCreateForm)
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: 'New label',
                child: InkWell(
                  onTap: () => setState(() => _showCreateForm = true),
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
                            'New label',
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
            )
          else
            Container(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
              decoration: BoxDecoration(
                color: colors.surfaceTertiaryLight2,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
                border: Border.all(color: colors.borderTertiaryLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'New label',
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  PlanBTextInput(
                    controller: _nameController,
                    placeholder: 'Label name',
                    errorText: _createError,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_createError != null) {
                        setState(() => _createError = null);
                      }
                    },
                    onSubmitted: (_) => _submitNewLabel(),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  PlanBColourSwatchPicker(
                    selected: _selectedColour,
                    onSelected: (colour) =>
                        setState(() => _selectedColour = colour),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  Row(
                    children: [
                      Expanded(
                        child: PlanBButton(
                          label: 'Cancel',
                          variant: PlanBButtonVariant.outline,
                          compact: true,
                          expand: true,
                          onPressed: _isCreating
                              ? null
                              : () => setState(() {
                                  _showCreateForm = false;
                                  _createError = null;
                                  _nameController.clear();
                                }),
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing3),
                      Expanded(
                        child: PlanBButton(
                          label: _isCreating ? 'Saving…' : 'Create label',
                          compact: true,
                          expand: true,
                          onPressed: _isCreating ? null : _submitNewLabel,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LabelOptionRow extends StatelessWidget {
  const _LabelOptionRow({
    required this.name,
    required this.swatchColor,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color swatchColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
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
                Container(
                  width: PlanBPrimitives.size6,
                  height: PlanBPrimitives.size6,
                  decoration: BoxDecoration(
                    color: swatchColor,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border6,
                    ),
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                Expanded(
                  child: Text(
                    name,
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
                PlanBRadioIndicator(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
