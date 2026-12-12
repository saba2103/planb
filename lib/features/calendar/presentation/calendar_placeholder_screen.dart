import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P01 placeholder for the Calendar tab (`/calendar`).
class CalendarPlaceholderScreen extends StatelessWidget {
  const CalendarPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      children: [
        PlanBTitleBar.section(
          title: 'Calendar',
          tone: PlanBTitleBarTone.blue,
          showBackButton: false,
          onAvatarTap: () {},
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('calendar_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing6,
              vertical: PlanBPrimitives.spacing5,
            ),
            children: [
              Text(
                'Day Timeline',
                style: PlanBTypography.h5.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              Text(
                'Hourly blocks, anytime strip, and task details arrive in P06.',
                style: PlanBTypography.bodyRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              for (var hour = 8; hour < 18; hour++) ...[
                Container(
                  height: PlanBPrimitives.size17,
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing4,
                  ),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: colors.surfaceTertiaryLight2,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border9,
                    ),
                  ),
                  child: Text(
                    '${hour > 12 ? hour - 12 : hour}:00 '
                    '${hour >= 12 ? 'PM' : 'AM'}',
                    style: PlanBTypography.captionsMedium.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
              ],
              const PlanBFooter(tagline: PlanBFooter.calendarTagline),
            ],
          ),
        ),
      ],
    );
  }
}
