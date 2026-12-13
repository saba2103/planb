import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Calm empty state matching Figma Molecules/Empty.
class PlanBEmptyState extends StatelessWidget {
  const PlanBEmptyState({
    required this.message,
    super.key,
    this.actionLabel,
    this.actionIcon = Icons.add_box_outlined,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing6,
        vertical: PlanBMetrics.emptyPaddingY,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: PlanBTypography.displayMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: PlanBMetrics.emptySpacing),
              PlanBButton(
                label: actionLabel!,
                variant: PlanBButtonVariant.secondary,
                leadingIcon: actionIcon,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
