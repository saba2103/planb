import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_text_input.dart';

/// Bottom sheet allowing the user to update their profile display name.
class EditProfileNameSheet extends StatefulWidget {
  const EditProfileNameSheet({
    required this.initialName,
    required this.onSave,
    super.key,
  });

  final String initialName;
  final Future<String?> Function(String name) onSave;

  @override
  State<EditProfileNameSheet> createState() => _EditProfileNameSheetState();
}

class _EditProfileNameSheetState extends State<EditProfileNameSheet> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = 'Enter a name to save.');
      return;
    }
    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    final error = await widget.onSave(trimmed);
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
    final colors = context.planBColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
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
            const SizedBox(height: PlanBPrimitives.spacing4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit name',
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
              key: const Key('edit_profile_name_input'),
              title: 'Your name',
              placeholder: 'How should Plan B greet you?',
              controller: _controller,
              errorText: _errorText,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PlanBButton(
              key: const Key('edit_profile_name_save_button'),
              label: _isSaving ? 'Saving…' : 'Save name',
              expand: true,
              onPressed: _isSaving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Presents [EditProfileNameSheet] as a rounded modal bottom sheet.
Future<bool?> showEditProfileNameSheet(
  BuildContext context, {
  required String initialName,
  required Future<String?> Function(String name) onSave,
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
        EditProfileNameSheet(initialName: initialName, onSave: onSave),
  );
}
