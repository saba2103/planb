import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P01 placeholder for the Task Dump tab (`/dump`).
class TaskDumpPlaceholderScreen extends StatelessWidget {
  const TaskDumpPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      children: [
        PlanBTitleBar.section(
          title: 'Task Dump',
          subtitle: 'Save it now. Plan it later!',
          tone: PlanBTitleBarTone.orange,
          showBackButton: false,
          onAvatarTap: () {},
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('dump_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing6,
              vertical: PlanBPrimitives.spacing5,
            ),
            children: [
              Text(
                'A Safehouse for your Unplanned Tasks',
                style: PlanBTypography.h5.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              PlanBEmptyState(
                message: 'Nothing logged yet',
                actionLabel: 'Dump a task',
                onAction: () {},
              ),
              const PlanBFooter(tagline: PlanBFooter.taskDumpTagline),
            ],
          ),
        ),
      ],
    );
  }
}
