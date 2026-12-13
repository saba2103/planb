import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';

/// Shared calm placeholder dialog for Terms of Service and Privacy Policy
/// until final hosted URLs are confirmed.
// PRODUCT-QUESTION: Confirm final hosted Terms of Service and Privacy Policy
// URLs so tapping these links opens the live legal documents.
Future<void> showPlanBLegalPlaceholderDialog(
  BuildContext context, {
  required String title,
}) {
  final colors = context.planBColors;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: colors.surfaceDefault,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          side: BorderSide(color: colors.borderDefault),
        ),
        title: Text(
          title,
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        content: Text(
          'PlanB $title will be linked here before launch. '
          'PlanB stores only your schedule data, never stores voice '
          'recordings, and never sells personal information.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          PlanBButton(
            label: 'Close',
            variant: PlanBButtonVariant.secondary,
            compact: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      );
    },
  );
}
