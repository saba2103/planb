import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Warm tagline footer shown at the bottom of scrollable PlanB screens,
/// matching Figma Navigation/Footer.
class PlanBFooter extends StatelessWidget {
  const PlanBFooter({required this.tagline, super.key});

  /// Canonical screen taglines from Figma Navigation/Footer.
  static const String homeTagline = 'Your day.\nReverse engineered.';
  // PRODUCT-QUESTION: Confirm Calendar screen footer tagline
  // ('Crafted for the chaos of everyday life' vs
  // 'Life\'s messy. We\'re your clean-up crew.').
  static const String calendarTagline =
      'Crafted for the chaos\nof everyday life';
  static const String chartsTagline = 'Less hustle.\nMore intention.';
  static const String todoTagline = 'Sometimes,\nsimple wins.';
  static const String taskDumpTagline = "Your brain's\nsecond pocket!";

  final String tagline;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBMetrics.footerPaddingX,
        vertical: PlanBPrimitives.spacing12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tagline,
            textAlign: TextAlign.center,
            style: PlanBTypography.h5.copyWith(
              color: colors.textTertiaryLight,
              height: 1.25,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: PlanBPrimitives.spacing1,
            children: [
              Text(
                'Crafted with love from',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textDefault,
                ),
              ),
              Text(
                'Team Plan B',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textBrand,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.favorite,
                size: PlanBPrimitives.size6,
                color: colors.colorsError,
                semanticLabel: 'love',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
