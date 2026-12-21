import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/dump_fit.dart';
import 'package:planb/core/time/fresh_start.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';

/// Fresh Start card (R1 Home revamp, Figma `2196:78759`) shown on the first
/// open on the user's configured week start (Monday by default) or 1st of the
/// month when `new_week_prompt_enabled` is `true`.
class HomeFreshStartCard extends StatelessWidget {
  const HomeFreshStartCard({
    required this.evaluation,
    required this.weeklyDumpFit,
    required this.onPlanMyWeek,
    required this.onNotNow,
    super.key,
  });

  final FreshStartEvaluation evaluation;
  final DumpFitResult weeklyDumpFit;
  final VoidCallback onPlanMyWeek;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final weekday = homeWeekdayName(evaluation.date).toUpperCase();
    final eyebrow = switch (evaluation.trigger) {
      FreshStartTrigger.newWeek => 'NEW WEEK \u00B7 $weekday',
      FreshStartTrigger.newMonth => 'NEW MONTH',
      FreshStartTrigger.newWeekAndMonth => 'NEW WEEK & MONTH \u00B7 $weekday',
      null => 'NEW WEEK \u00B7 $weekday',
    };
    final headline = evaluation.trigger == FreshStartTrigger.newMonth
        ? 'A fresh month. Want to place a few things?'
        : 'A fresh week. Want to place a few things?';

    final waiting = weeklyDumpFit.waitingCount;
    final fitting = weeklyDumpFit.fittingCount;
    final String subtitle;
    if (waiting == 0) {
      subtitle =
          'No dump tasks are waiting yet. Ready to place a few things for the '
          'week ahead?';
    } else if (fitting > 0) {
      final waitingPart = waiting == 1
          ? '1 dump task is waiting.'
          : '$waiting dump tasks are waiting.';
      final fitPart = fitting == 1
          ? (waiting == 1
                ? "It fits into this week's free time."
                : "1 of them fits into this week's free time.")
          : "$fitting of them fit into this week's free time.";
      subtitle = '$waitingPart $fitPart';
    } else if (weeklyDumpFit.untimedTasks.isNotEmpty) {
      final waitingPart = waiting == 1
          ? '1 dump task is waiting.'
          : '$waiting dump tasks are waiting.';
      subtitle =
          "$waitingPart Open Task Dump to fit them into this week's free time.";
    } else {
      final waitingPart = waiting == 1
          ? '1 dump task is waiting.'
          : '$waiting dump tasks are waiting.';
      subtitle = "$waitingPart None fit into this week's free time yet.";
    }

    return Container(
      key: const Key('home_fresh_start_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceBrand,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            eyebrow,
            style: PlanBTypography.captionsSmBold.copyWith(
              color: colors.textOnBrand.withValues(alpha: 0.85),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            headline,
            style: PlanBTypography.h6.copyWith(color: colors.textOnBrand),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            subtitle,
            key: const Key('home_fresh_start_subtitle'),
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textOnBrand.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              _FreshStartPillButton(
                key: const Key('home_fresh_start_plan_week'),
                label: 'Plan my week',
                backgroundColor: PlanBPrimitives.primaryNeutral0,
                foregroundColor: PlanBPrimitives.brandBrandBlue,
                onTap: onPlanMyWeek,
              ),
              _FreshStartPillButton(
                key: const Key('home_fresh_start_not_now'),
                label: 'Not now',
                backgroundColor: colors.surfaceBrand,
                foregroundColor: colors.textOnBrand,
                borderColor: colors.textOnBrand.withValues(alpha: 0.45),
                onTap: onNotNow,
              ),
              if (evaluation.trigger != FreshStartTrigger.newMonth)
                _FreshStartPillButton(
                  key: const Key('home_fresh_start_last_week'),
                  label: 'Last week',
                  backgroundColor: colors.surfaceBrand,
                  foregroundColor: colors.textOnBrand,
                  borderColor: colors.textOnBrand.withValues(alpha: 0.45),
                  // R6: opens the Charts weekly review.
                  onTap: () => context.go('/charts?review=week'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FreshStartPillButton extends StatelessWidget {
  const _FreshStartPillButton({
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
