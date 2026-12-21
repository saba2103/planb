import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// Copy under the completion split (Figma `2199:78767`).
const String completionSplitNote =
    'No check-in still counts as completed. The few taps you do give make '
    'this number mean something.';

/// R6 `"Planned vs completed"` split (Figma `2199:78742`): ended tasks as
/// planned / ran over / skipped / no check-in. Skipped tasks don't count as
/// completed (D02 exception).
class CompletionSplitCard extends StatelessWidget {
  const CompletionSplitCard({
    required this.stats,
    required this.subtitle,
    super.key,
  });

  final CheckinCompletionStats stats;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final noCheckinColor = chartsAvailableBarColor(theme);

    final parts = <(int, Color, String, String)>[
      (stats.asPlannedCount, colors.colorsGreen, 'as planned', 'as_planned'),
      (stats.ranOverCount, colors.colorsOrange, 'ran over', 'ran_over'),
      (stats.skippedCount, colors.colorsRed, 'skipped', 'skipped'),
      (stats.noCheckinCount, noCheckinColor, 'no check-in', 'no_checkin'),
    ];
    final ended = stats.endedCount;

    final summary = ended == 0
        ? 'Planned versus completed, $subtitle: no tasks have ended yet.'
        : 'Planned versus completed, $subtitle: ${stats.completedCount} of '
              '$ended past tasks happened. ${stats.asPlannedCount} as planned, '
              '${stats.ranOverCount} ran over, ${stats.skippedCount} skipped, '
              '${stats.noCheckinCount} with no check-in. $completionSplitNote';

    return ChartsCard(
      title: 'Planned vs completed',
      subtitle: subtitle,
      semanticsSummary: summary,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: PlanBPrimitives.spacing2,
              children: [
                Text(
                  ended == 0 ? '0 of 0' : '${stats.completedCount} of $ended',
                  key: const Key('charts_completion_split_headline'),
                  style: PlanBTypography.h5.copyWith(color: colors.textBrand),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    ended == 0
                        ? 'nothing has ended yet'
                        : 'past tasks happened',
                    style: PlanBTypography.captionsRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            SizedBox(
              height: PlanBPrimitives.size2,
              child: ended == 0
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: chartsTrackColor(theme),
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border5,
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        for (final p in parts.where((p) => p.$1 > 0)) ...[
                          Expanded(
                            flex: p.$1,
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: p.$2,
                                borderRadius: BorderRadius.circular(
                                  PlanBPrimitives.border5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            Wrap(
              spacing: PlanBPrimitives.spacing3,
              runSpacing: PlanBPrimitives.spacing1,
              children: [
                for (final p in parts)
                  Row(
                    key: Key('charts_completion_split_${p.$4}'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: PlanBPrimitives.size1,
                        height: PlanBPrimitives.size1,
                        decoration: BoxDecoration(
                          color: p.$2,
                          borderRadius: BorderRadius.circular(
                            PlanBPrimitives.border4,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing1),
                      Text(
                        '${p.$1} ${p.$3}',
                        style: PlanBTypography.captionsSmMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            Text(
              completionSplitNote,
              style: PlanBTypography.captionsSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
