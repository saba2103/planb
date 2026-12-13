import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';

/// Month switcher bar matching Figma Molecules/Month Swap (`1968:35026`).
class CalendarMonthHeader extends StatelessWidget {
  const CalendarMonthHeader({
    required this.selectedDate,
    required this.isViewingToday,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onJumpToToday,
    super.key,
  });

  final DateTime selectedDate;
  final bool isViewingToday;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onJumpToToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final label = formatCalendarMonthYear(selectedDate);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlanBPrimitives.spacing2),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Previous month',
            child: InkWell(
              key: const Key('calendar_prev_month'),
              onTap: onPreviousMonth,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: SizedBox(
                width: PlanBPrimitives.size16,
                height: PlanBPrimitives.size16,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: PlanBPrimitives.size10,
                  color: colors.iconDefault,
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    key: const Key('calendar_month_label'),
                    style: PlanBTypography.displayBold.copyWith(
                      color: colors.textDefault,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (!isViewingToday) ...[
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Semantics(
                    button: true,
                    label: 'Jump to today',
                    child: InkWell(
                      key: const Key('calendar_jump_today'),
                      onTap: onJumpToToday,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: PlanBPrimitives.size12,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing3,
                          vertical: PlanBPrimitives.spacing1,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceBrandTint,
                          borderRadius: BorderRadius.circular(
                            PlanBPrimitives.border100,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Today',
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textBrand,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Next month',
            child: InkWell(
              key: const Key('calendar_next_month'),
              onTap: onNextMonth,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: SizedBox(
                width: PlanBPrimitives.size16,
                height: PlanBPrimitives.size16,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: PlanBPrimitives.size10,
                  color: colors.iconDefault,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
