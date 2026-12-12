import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_task_type_icon.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Task row matching Figma Molecules/Task List Item:
/// colour dot, task name, Fixed/Flexible type icon, duration pill, and
/// optional time range.
class PlanBTaskListItem extends StatelessWidget {
  const PlanBTaskListItem({
    required this.title,
    required this.kind,
    required this.durationLabel,
    super.key,
    this.labelColour,
    this.timeRangeLabel,
    this.onTap,
    this.isFreeSlot = false,
  });

  final String title;
  final TaskKind kind;
  final String durationLabel;
  final LabelColour? labelColour;
  final String? timeRangeLabel;
  final VoidCallback? onTap;
  final bool isFreeSlot;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final dotColor =
        labelColour?.resolve(theme.brightness) ??
        LabelColour.noLabel(theme.brightness);

    final surfaceColor = isFreeSlot
        ? colors.surfaceTertiaryLight
        : colors.surfaceDefault;
    final pillColor = isFreeSlot
        ? colors.surfaceDefault
        : colors.surfaceTertiaryLight2;

    final metadata = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: PlanBPrimitives.spacing1,
      runSpacing: PlanBPrimitives.spacing1,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing2,
            vertical: PlanBPrimitives.spacing1,
          ),
          decoration: BoxDecoration(
            color: pillColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border11),
          ),
          child: Text(
            durationLabel,
            style: PlanBTypography.captionsSmMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ),
        if (timeRangeLabel != null && timeRangeLabel!.isNotEmpty) ...[
          Text(
            '·',
            style: PlanBTypography.captionsSmMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          Text(
            timeRangeLabel!,
            style: PlanBTypography.captionsSmMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ],
      ],
    );

    final leadingGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFreeSlot)
          Icon(
            Icons.add_box_outlined,
            size: PlanBPrimitives.size7,
            color: colors.iconDefault,
          )
        else
          Container(
            width: PlanBPrimitives.size7,
            height: PlanBPrimitives.size7,
            decoration: BoxDecoration(
              color: dotColor,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
            ),
          ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Flexible(
          child: Text(
            title,
            style: PlanBTypography.displayBold.copyWith(
              color: colors.textDefault,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
        if (!isFreeSlot) ...[
          const SizedBox(width: PlanBPrimitives.spacing2),
          PlanBTaskTypeIcon(kind: kind),
        ],
      ],
    );

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackVertically = textScale >= 1.5;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: PlanBMetrics.layoutMinTapTarget,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBMetrics.taskListPaddingX,
          vertical: PlanBMetrics.taskListPaddingY,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
        ),
        child: stackVertically
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  leadingGroup,
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  metadata,
                ],
              )
            : Row(
                children: [
                  Expanded(child: leadingGroup),
                  const SizedBox(width: PlanBMetrics.taskListSpacing),
                  Flexible(flex: 0, child: metadata),
                ],
              ),
      ),
    );

    if (onTap == null) return content;

    final timeSuffix = timeRangeLabel != null ? ', $timeRangeLabel' : '';
    final semanticSummary = isFreeSlot
        ? '$title, $durationLabel$timeSuffix'
        : '$title, ${kind.label}, $durationLabel$timeSuffix';

    return Semantics(
      button: true,
      label: semanticSummary,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        child: content,
      ),
    );
  }
}
