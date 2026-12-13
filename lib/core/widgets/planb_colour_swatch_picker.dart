import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Swatch picker for choosing a [LabelColour] palette key when creating or
/// editing a label, matching Figma Atoms/Color Selection.
class PlanBColourSwatchPicker extends StatelessWidget {
  const PlanBColourSwatchPicker({
    required this.selected,
    required this.onSelected,
    super.key,
    this.colours = LabelColour.values,
  });

  final LabelColour? selected;
  final ValueChanged<LabelColour> onSelected;
  final List<LabelColour> colours;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: PlanBPrimitives.spacing2,
      runSpacing: PlanBPrimitives.spacing2,
      children: [
        for (final colour in colours)
          _ColourSwatchItem(
            colour: colour,
            isSelected: colour == selected,
            onTap: () => onSelected(colour),
          ),
      ],
    );
  }
}

class _ColourSwatchItem extends StatefulWidget {
  const _ColourSwatchItem({
    required this.colour,
    required this.isSelected,
    required this.onTap,
  });

  final LabelColour colour;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ColourSwatchItem> createState() => _ColourSwatchItemState();
}

class _ColourSwatchItemState extends State<_ColourSwatchItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final swatchColor = widget.colour.resolve(theme.brightness);

    final borderColor = widget.isSelected
        ? colors.borderInvert
        : _isHovered
        ? colors.borderHover
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: '${widget.colour.label} colour',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox(
            width: PlanBMetrics.layoutMinTapTarget,
            height: PlanBMetrics.layoutMinTapTarget,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: PlanBPrimitives.size13,
                height: PlanBPrimitives.size13,
                padding: const EdgeInsets.all(
                  PlanBMetrics.colorSelectionPaddingX,
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor,
                    width: widget.isSelected
                        ? PlanBPrimitives.border3
                        : PlanBMetrics.colorSelectionBorderWidth,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: swatchColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
