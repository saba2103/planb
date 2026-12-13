import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Visual hierarchy variants for [PlanBButton] matching Figma Atoms/Button.
enum PlanBButtonVariant { primary, secondary, tertiary, outline, ghost }

/// Optional forced visual state for gallery previews and golden tests.
enum PlanBButtonPreviewState { normal, hover, pressed }

/// Shared PlanB button supporting Primary, Secondary, Tertiary, Outline, and
/// Ghost variants across default, hover, pressed, and disabled states.
class PlanBButton extends StatefulWidget {
  const PlanBButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = PlanBButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.expand = false,
    this.compact = false,
    this.previewState = PlanBButtonPreviewState.normal,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final PlanBButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool expand;
  final bool compact;
  final PlanBButtonPreviewState previewState;
  final String? semanticLabel;

  @override
  State<PlanBButton> createState() => _PlanBButtonState();
}

class _PlanBButtonState extends State<PlanBButton> {
  bool _isHovered = false;
  bool _isPressed = false;
  bool _isFocused = false;

  bool get _isDisabled => widget.onPressed == null;

  bool get _effectiveHovered =>
      !_isDisabled &&
      (_isHovered || widget.previewState == PlanBButtonPreviewState.hover);

  bool get _effectivePressed =>
      !_isDisabled &&
      (_isPressed || widget.previewState == PlanBButtonPreviewState.pressed);

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    final backgroundColor = _resolveBackground(colors, theme.isDark);
    final foregroundColor = _resolveForeground(colors);
    final border = _resolveBorder(colors);
    final textStyle =
        (widget.compact
                ? PlanBTypography.buttonMd
                : PlanBTypography.buttonDefault)
            .copyWith(color: foregroundColor);
    final iconSize = widget.compact
        ? PlanBPrimitives.size8
        : PlanBPrimitives.size9;

    final focusRingColor = theme.isDark
        ? colors.textBrand
        : colors.surfaceBrand;

    final child = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: PlanBMetrics.layoutMinTapTarget,
        minWidth: widget.expand
            ? double.infinity
            : PlanBMetrics.layoutMinTapTarget,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBMetrics.buttonPaddingX,
          vertical: PlanBMetrics.buttonPaddingY,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
          border: border,
          boxShadow: _isFocused && !_isDisabled
              ? <BoxShadow>[
                  BoxShadow(
                    color: focusRingColor.withValues(alpha: 0.45),
                    spreadRadius: PlanBPrimitives.border4,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.leadingIcon != null) ...[
              Icon(widget.leadingIcon, size: iconSize, color: foregroundColor),
              const SizedBox(width: PlanBMetrics.buttonSpacing),
            ],
            Flexible(
              child: Text(
                widget.label,
                style: textStyle,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            if (widget.trailingIcon != null) ...[
              const SizedBox(width: PlanBMetrics.buttonSpacing),
              Icon(widget.trailingIcon, size: iconSize, color: foregroundColor),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: !_isDisabled,
      focused: _isFocused,
      label: widget.semanticLabel ?? widget.label,
      child: FocusableActionDetector(
        enabled: !_isDisabled,
        mouseCursor: _isDisabled
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onFocusChange: (focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        actions: _isDisabled
            ? const <Type, Action<Intent>>{}
            : <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onPressed?.call();
                    return null;
                  },
                ),
              },
        child: MouseRegion(
          cursor: _isDisabled
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() {
            _isHovered = false;
            _isPressed = false;
          }),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _isDisabled ? null : widget.onPressed,
            onTapDown: _isDisabled
                ? null
                : (_) => setState(() => _isPressed = true),
            onTapUp: _isDisabled
                ? null
                : (_) => setState(() => _isPressed = false),
            onTapCancel: _isDisabled
                ? null
                : () => setState(() => _isPressed = false),
            child: Opacity(opacity: _isDisabled ? 0.45 : 1, child: child),
          ),
        ),
      ),
    );
  }

  Color _resolveBackground(PlanBColorTokens colors, bool isDark) {
    if (_isDisabled) {
      return switch (widget.variant) {
        PlanBButtonVariant.primary => colors.surfaceBrand,
        PlanBButtonVariant.secondary => colors.surfaceSecondary,
        PlanBButtonVariant.tertiary => colors.surfaceDefault,
        PlanBButtonVariant.outline ||
        PlanBButtonVariant.ghost => Colors.transparent,
      };
    }
    switch (widget.variant) {
      case PlanBButtonVariant.primary:
        if (_effectivePressed) return PlanBPrimitives.brandBrandBluePressed;
        if (_effectiveHovered) return PlanBPrimitives.brandBrandBlueHover;
        return colors.surfaceBrand;
      case PlanBButtonVariant.secondary:
        if (_effectivePressed) {
          return isDark
              ? PlanBPrimitives.primaryNeutral700
              : PlanBPrimitives.primaryNeutral200;
        }
        if (_effectiveHovered) {
          return isDark
              ? PlanBPrimitives.primaryNeutral700
              : PlanBPrimitives.primaryNeutral100;
        }
        return colors.surfaceSecondary;
      case PlanBButtonVariant.tertiary:
        if (_effectivePressed) return colors.surfaceSecondary;
        if (_effectiveHovered) return colors.surfaceTertiaryLight;
        return colors.surfaceDefault;
      case PlanBButtonVariant.outline:
      case PlanBButtonVariant.ghost:
        if (_effectivePressed) return colors.surfaceSecondary;
        if (_effectiveHovered) return colors.surfaceTertiaryLight;
        return Colors.transparent;
    }
  }

  Color _resolveForeground(PlanBColorTokens colors) {
    return switch (widget.variant) {
      PlanBButtonVariant.primary => colors.textOnBrand,
      PlanBButtonVariant.secondary ||
      PlanBButtonVariant.tertiary ||
      PlanBButtonVariant.outline ||
      PlanBButtonVariant.ghost => colors.textDefault,
    };
  }

  Border? _resolveBorder(PlanBColorTokens colors) {
    if (widget.variant != PlanBButtonVariant.outline) return null;
    return Border.all(
      color: _isDisabled ? colors.borderDisabled : colors.borderInvert,
      width: PlanBMetrics.buttonBorderWidth,
    );
  }
}
