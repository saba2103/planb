import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Compact circular badge showing lock for [TaskKind.fixed] and swap arrows
/// (`⇄`) for [TaskKind.flexible], matching Figma Molecules/Task Type.
class PlanBTaskTypeIcon extends StatelessWidget {
  const PlanBTaskTypeIcon({
    required this.kind,
    super.key,
    this.size = PlanBPrimitives.size9,
  });

  final TaskKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final iconData = switch (kind) {
      TaskKind.fixed => Icons.lock_rounded,
      TaskKind.flexible => Icons.swap_horiz_rounded,
    };

    return Semantics(
      label: kind.label,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceTertiaryLight2,
          shape: BoxShape.circle,
        ),
        child: Icon(iconData, size: size * 0.55, color: colors.iconDefault),
      ),
    );
  }
}
