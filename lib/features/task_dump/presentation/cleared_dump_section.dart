import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';

/// Collapsible `"Cleared · N"` section showing dump tasks that were converted
/// into calendar tasks or repeating series (never deleted on convert), matching
/// Figma `Cleared` (`2182:73289`).
class ClearedDumpSection extends StatelessWidget {
  const ClearedDumpSection({
    required this.entries,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onTapEntry,
    this.recurrenceEngine,
    this.timeZone = DayPolicy.defaultTimeZone,
    super.key,
  });

  final List<ClearedDumpEntry> entries;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<ClearedDumpEntry> onTapEntry;
  final RecurrenceEngine? recurrenceEngine;
  final String timeZone;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final theme = context.planB;
    final colors = theme.colors;

    return Column(
      key: const Key('dump_cleared_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          expanded: isExpanded,
          label: 'Cleared tasks, ${entries.length} items',
          child: InkWell(
            key: const Key('dump_cleared_header'),
            onTap: onToggleExpanded,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.buttonBorderRadius,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: PlanBMetrics.layoutMinTapTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: PlanBPrimitives.spacing2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Cleared · ${entries.length}',
                        style: PlanBTypography.bodyBold.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: PlanBPrimitives.size9,
                      color: colors.iconDefault,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (isExpanded) ...[
          const SizedBox(height: PlanBPrimitives.spacing2),
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: PlanBPrimitives.spacing3),
            _ClearedDumpCard(
              entry: entries[i],
              summary: entries[i].scheduleSummary(
                recurrenceEngine: recurrenceEngine,
                timeZone: timeZone,
              ),
              isDark: theme.isDark,
              onTap: entries[i].hasLiveLink
                  ? () => onTapEntry(entries[i])
                  : null,
            ),
          ],
        ],
      ],
    );
  }
}

class _ClearedDumpCard extends StatelessWidget {
  const _ClearedDumpCard({
    required this.entry,
    required this.summary,
    required this.isDark,
    required this.onTap,
  });

  final ClearedDumpEntry entry;
  final String summary;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final cardSurface = isDark
        ? colors.surfaceTertiaryDark
        : colors.surfaceTertiaryLight;

    return Semantics(
      button: onTap != null,
      label: '${entry.dumpTask.title}, $summary',
      child: Material(
        color: cardSurface,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        child: InkWell(
          key: Key('dump_cleared_card_${entry.dumpTask.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(
            PlanBMetrics.taskListBorderRadius,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing4,
                vertical: PlanBPrimitives.spacing3,
              ),
              child: Row(
                children: [
                  Container(
                    width: PlanBPrimitives.size11, // 28 px
                    height: PlanBPrimitives.size11,
                    decoration: BoxDecoration(
                      color: colors.sectionTodo.withValues(
                        alpha: isDark ? 0.2 : 0.14,
                      ),
                      borderRadius: BorderRadius.circular(
                        PlanBMetrics.buttonBorderRadius,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: PlanBPrimitives.size7, // 16 px
                      color: colors.sectionTodo,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.dumpTask.title,
                          style: PlanBTypography.bodySemiBold.copyWith(
                            color: colors.textSecondary,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing1),
                        Text(
                          summary,
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: PlanBPrimitives.size7,
                      color: colors.textSecondary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
