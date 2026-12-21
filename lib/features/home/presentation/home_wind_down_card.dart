import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';

/// Evening Wind-down card (R1 Home revamp, Figma `2196:78735`) displayed after
/// today's last Fixed task has ended.
class HomeWindDownCard extends StatelessWidget {
  const HomeWindDownCard({
    required this.lastFixedEndMinute,
    required this.countdownFormat,
    required this.onPlanTomorrow,
    required this.onDumpOnMind,
    super.key,
  });

  final int? lastFixedEndMinute;
  final CountdownFormat countdownFormat;
  final VoidCallback onPlanTomorrow;
  final VoidCallback onDumpOnMind;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final endText = lastFixedEndMinute == null
        ? null
        : formatMinuteOfDay(lastFixedEndMinute!);

    final String bodyText;
    if (endText != null && countdownFormat != CountdownFormat.off) {
      bodyText =
          'Last Fixed task ended at $endText. The countdown keeps ticking '
          'quietly until midnight. The rest of tonight is yours.';
    } else if (endText != null) {
      bodyText =
          'Last Fixed task ended at $endText. The rest of tonight is yours.';
    } else {
      bodyText = 'The rest of tonight is yours.';
    }

    return Container(
      key: const Key('home_wind_down_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.nightlight_round,
                size: PlanBPrimitives.size8,
                color: colors.textSecondary,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  'Your committed day is done',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            bodyText,
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              _WindDownPillButton(
                key: const Key('home_wind_down_plan_tomorrow'),
                label: 'Plan tomorrow',
                backgroundColor: colors.surfaceInvert,
                foregroundColor: colors.textInvert,
                onTap: onPlanTomorrow,
              ),
              _WindDownPillButton(
                key: const Key('home_wind_down_dump_on_mind'),
                label: "Dump what's on your mind",
                backgroundColor: colors.surfaceDefault,
                foregroundColor: colors.textDefault,
                borderColor: colors.borderTertiaryLight,
                onTap: onDumpOnMind,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WindDownPillButton extends StatelessWidget {
  const _WindDownPillButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    super.key,
    this.borderColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: backgroundColor,
        shape: StadiumBorder(
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing2,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: PlanBTypography.captionsMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: foregroundColor,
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
