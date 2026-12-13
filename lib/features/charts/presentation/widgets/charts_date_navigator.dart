import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/charts/domain/charts_models.dart';

/// Previous / next date navigation row (`< Today · Tue, 9 Dec >`,
/// `< 8 – 14 Dec >`, `< December 2026 >`) with >= 44 px tap targets and
/// one-tap return to today when viewing another period.
class ChartsDateNavigator extends StatelessWidget {
  const ChartsDateNavigator({
    required this.range,
    required this.today,
    required this.onPrevious,
    required this.onNext,
    required this.onJumpToday,
    super.key,
  });

  final ChartsDateRange range;
  final DateTime today;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onJumpToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final unitName = switch (range.kind) {
      ChartsRangeKind.day => 'day',
      ChartsRangeKind.week => 'week',
      ChartsRangeKind.month => 'month',
    };
    final isCurrentPeriod = range.contains(today);
    final label = range.formatHeaderLabel(today: today);

    return Row(
      children: [
        IconButton(
          key: const Key('charts_date_prev'),
          onPressed: onPrevious,
          tooltip: 'Previous $unitName',
          constraints: const BoxConstraints(
            minWidth: PlanBMetrics.layoutMinTapTarget,
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          icon: Icon(
            Icons.chevron_left_rounded,
            color: colors.iconDefault,
            semanticLabel: 'Previous $unitName',
          ),
        ),
        Expanded(
          child: Semantics(
            button: !isCurrentPeriod,
            label: isCurrentPeriod
                ? label
                : '$label. Tap to return to current $unitName.',
            child: InkWell(
              key: const Key('charts_date_label'),
              onTap: isCurrentPeriod ? null : onJumpToday,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: PlanBPrimitives.spacing2,
                    children: [
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: PlanBTypography.bodySemiBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      if (!isCurrentPeriod)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: PlanBPrimitives.spacing2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceBrandTint,
                            borderRadius: BorderRadius.circular(
                              PlanBPrimitives.border100,
                            ),
                          ),
                          child: Text(
                            'Today',
                            style: PlanBTypography.captionsSmBold.copyWith(
                              color: colors.textBrand,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: const Key('charts_date_next'),
          onPressed: onNext,
          tooltip: 'Next $unitName',
          constraints: const BoxConstraints(
            minWidth: PlanBMetrics.layoutMinTapTarget,
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          icon: Icon(
            Icons.chevron_right_rounded,
            color: colors.iconDefault,
            semanticLabel: 'Next $unitName',
          ),
        ),
      ],
    );
  }
}
