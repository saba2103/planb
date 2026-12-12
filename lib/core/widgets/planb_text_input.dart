import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Shared text input matching Figma Atoms/Text Input (with optional title,
/// placeholder, trailing icon, error state, hover/focus border, and disabled
/// styling).
class PlanBTextInput extends StatefulWidget {
  const PlanBTextInput({
    super.key,
    this.controller,
    this.focusNode,
    this.title,
    this.placeholder,
    this.errorText,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.trailingIcon,
    this.onTrailingTap,
    this.trailingSemanticLabel,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? title;
  final String? placeholder;
  final String? errorText;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final IconData? trailingIcon;
  final VoidCallback? onTrailingTap;
  final String? trailingSemanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PlanBTextInput> createState() => _PlanBTextInputState();
}

class _PlanBTextInputState extends State<PlanBTextInput> {
  FocusNode? _internalFocusNode;
  bool _isHovered = false;
  bool _isFocused = false;

  FocusNode get _focusNode => widget.focusNode ?? _internalFocusNode!;

  @override
  void initState() {
    super.initState();
    if (widget.focusNode == null) {
      _internalFocusNode = FocusNode();
    }
    _focusNode.addListener(_handleFocusChange);
    _isFocused = _focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant PlanBTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
        _handleFocusChange,
      );
      if (widget.focusNode == null) {
        _internalFocusNode ??= FocusNode();
      } else {
        _internalFocusNode?.dispose();
        _internalFocusNode = null;
      }
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final titleColor = !widget.enabled
        ? colors.textDisabled
        : hasError
        ? colors.textError
        : colors.textDefault;

    final surfaceColor = widget.enabled
        ? colors.surfaceDefault
        : colors.surfaceDisabled;

    final borderColor = !widget.enabled
        ? colors.borderTertiaryLight
        : hasError
        ? colors.borderError
        : _isFocused
        ? colors.borderInvert
        : _isHovered
        ? colors.borderSecondary
        : colors.borderTertiaryLight;

    final inputTextColor = widget.enabled
        ? colors.textDefault
        : colors.textDisabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.title != null) ...[
          Text(
            widget.title!,
            style: PlanBTypography.bodySemiBold.copyWith(color: titleColor),
          ),
          const SizedBox(height: PlanBMetrics.textInputSpacing),
        ],
        MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.textInputBorderRadius,
              ),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    readOnly: widget.readOnly,
                    obscureText: widget.obscureText,
                    maxLines: widget.maxLines,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: colors.textDefault,
                    style: PlanBTypography.bodyMedium.copyWith(
                      color: inputTextColor,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.placeholder,
                      hintStyle: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: PlanBPrimitives.spacing3,
                        vertical: PlanBPrimitives.spacing3,
                      ),
                    ),
                  ),
                ),
                if (widget.trailingIcon != null)
                  SizedBox(
                    width: PlanBMetrics.layoutMinTapTarget,
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Semantics(
                      button: widget.onTrailingTap != null,
                      label: widget.trailingSemanticLabel ?? 'Input action',
                      child: InkWell(
                        onTap: widget.enabled ? widget.onTrailingTap : null,
                        borderRadius: BorderRadius.circular(
                          PlanBMetrics.textInputBorderRadius,
                        ),
                        child: Icon(
                          widget.trailingIcon,
                          size: PlanBPrimitives.size9,
                          color: widget.enabled
                              ? colors.iconDefault
                              : colors.textDisabled,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            widget.errorText!,
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textError,
            ),
          ),
        ],
      ],
    );
  }
}
