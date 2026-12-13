import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/charts/domain/charts_models.dart';

/// Day / Week / Month segmented switcher matching Figma Charts frames.
class ChartsSegmentedControl extends StatelessWidget {
  const ChartsSegmentedControl({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final ChartsRangeKind selected;
  final ValueChanged<ChartsRangeKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final trackColor = theme.isDark
        ? colors.surfaceTertiaryLight
        : colors.surfaceTertiaryLight;
    final selectedSurface = theme.isDark
        ? colors.surfaceSecondary
        : colors.surfaceDefault;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        border: theme.isDark ? Border.all(color: colors.borderDefault) : null,
      ),
      child: Row(
        children: [
          for (final kind in ChartsRangeKind.values)
            Expanded(
              child: _SegmentItem(
                key: Key('charts_segment_${kind.name}'),
                label: switch (kind) {
                  ChartsRangeKind.day => 'Day',
                  ChartsRangeKind.week => 'Week',
                  ChartsRangeKind.month => 'Month',
                },
                selected: selected == kind,
                selectedSurface: selectedSurface,
                onTap: () => onChanged(kind),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.label,
    required this.selected,
    required this.selectedSurface,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final Color selectedSurface;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label charts view',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing2,
              vertical: PlanBPrimitives.spacing2,
            ),
            decoration: BoxDecoration(
              color: selected ? selectedSurface : null,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (selected
                          ? PlanBTypography.bodySemiBold
                          : PlanBTypography.bodyMedium)
                      .copyWith(
                        color: selected
                            ? colors.textDefault
                            : colors.textSecondary,
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
