import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Step 4 of 8 — Todo & Task Dump concept slide matching Figma
/// `PlanB/Onboarding-TodoDump` (`2178:71084`).
class OnboardingTodoDumpStep extends StatelessWidget {
  const OnboardingTodoDumpStep({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Two places for everything else',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Neither one uses up your 24 hours.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        _SectionHighlightCard(
          backgroundColor: colors.sectionTodo,
          icon: Icons.check_box_outlined,
          title: 'Todo',
          description:
              'Quick checklists for the day. Tick them off. Unticked ones '
              'stay on their date, marked overdue.',
        ),
        const SizedBox(height: PlanBPrimitives.spacing4),
        _SectionHighlightCard(
          backgroundColor: colors.sectionTaskDump,
          icon: Icons.schedule_rounded,
          title: 'Task Dump',
          description:
              'Capture now, plan later. Type or speak a task, then add it to '
              'your calendar when there\u2019s room.',
        ),
      ],
    );
  }
}

class _SectionHighlightCard extends StatelessWidget {
  const _SectionHighlightCard({
    required this.backgroundColor,
    required this.icon,
    required this.title,
    required this.description,
  });

  final Color backgroundColor;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: PlanBPrimitives.size10,
                color: colors.iconOnBrand,
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Text(
                  title,
                  style: PlanBTypography.displayBold.copyWith(
                    color: colors.textOnBrand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            description,
            style: PlanBTypography.paragraphSmMedium.copyWith(
              color: colors.textOnBrand,
            ),
          ),
        ],
      ),
    );
  }
}
