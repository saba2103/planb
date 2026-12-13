import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P01 placeholder for the Todo tab (`/todo`).
class TodoPlaceholderScreen extends StatelessWidget {
  const TodoPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      children: [
        PlanBTitleBar.section(
          title: 'Todo',
          subtitle: 'Quick checklists to lighten your day!',
          tone: PlanBTitleBarTone.green,
          showBackButton: false,
          onAvatarTap: () {},
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('todo_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing6,
              vertical: PlanBPrimitives.spacing5,
            ),
            children: [
              Text(
                'All Your Simple Todos In One Place',
                style: PlanBTypography.h5.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              PlanBEmptyState(
                message: 'Nothing logged yet',
                actionLabel: 'Add a Todo',
                onAction: () {},
              ),
              const PlanBFooter(tagline: PlanBFooter.todoTagline),
            ],
          ),
        ),
      ],
    );
  }
}
