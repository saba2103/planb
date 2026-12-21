import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_text_input.dart';

/// Step 1 of 9 — Name input matching Figma `PlanB/Onboarding-Name`
/// (`2178:70771`).
class OnboardingNameStep extends StatefulWidget {
  const OnboardingNameStep({
    required this.initialName,
    required this.onNameChanged,
    required this.onSubmitted,
    super.key,
  });

  final String initialName;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onSubmitted;

  @override
  State<OnboardingNameStep> createState() => _OnboardingNameStepState();
}

class _OnboardingNameStepState extends State<OnboardingNameStep> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void didUpdateWidget(covariant OnboardingNameStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialName != oldWidget.initialName &&
        widget.initialName != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.initialName,
        selection: TextSelection.collapsed(offset: widget.initialName.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing8),
        Text(
          'What should we call you?',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'We\u2019ll use it to greet you on Home.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        PlanBTextInput(
          key: const Key('onboarding_name_input'),
          controller: _controller,
          placeholder: 'Your name',
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          onChanged: widget.onNameChanged,
          onSubmitted: (_) => widget.onSubmitted(),
        ),
      ],
    );
  }
}
