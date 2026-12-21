import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// R6 `"How realistic were your plans?"` (Figma `2199:78851`): share of
/// checked tasks that ran as planned and the repeat that ran over most, with a
/// one-tap "Plan 1h 20m" that updates the repeat after a confirm.
class WeekRealismCard extends ConsumerWidget {
  const WeekRealismCard({required this.data, super.key});

  final PlanRealismData data;

  Future<void> _confirmPlan(
    BuildContext context,
    WidgetRef ref,
    OverrunRepeat repeat,
  ) async {
    final length = formatDurationLower(repeat.typicalMin!);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('charts_realism_confirm_dialog'),
        title: Text('Plan ${repeat.title} as $length?'),
        content: Text(
          'Changes ${repeat.title} from today on. Past ${repeat.title} '
          'tasks keep their planned length.',
        ),
        actions: [
          TextButton(
            key: const Key('charts_realism_confirm_cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('charts_realism_confirm_ok'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Plan $length'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await ref
        .read(chartsActionsControllerProvider.notifier)
        .planRepeatLength(
          seriesId: repeat.seriesId,
          durationMin: repeat.typicalMin!,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${repeat.title} is now planned as $length'
              : 'Could not update ${repeat.title}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final percent = data.asPlannedPercent;
    final planLabel = data.overrunRepeat?.typicalMin == null
        ? ''
        : 'Plan ${formatDurationLower(data.overrunRepeat!.typicalMin!)}';
    final repeat = data.overrunRepeat;

    final summary = StringBuffer('How realistic were your plans, this week: ')
      ..write(
        percent == null
            ? 'no check-ins yet.'
            : '$percent percent of checked tasks ran as planned.',
      );
    if (repeat != null) {
      summary.write(' ${repeat.headline}. ${repeat.detail}.');
    }

    return ChartsCard(
      key: const Key('charts_week_realism_card'),
      title: 'How realistic were your plans?',
      subtitle: 'this week',
      semanticsSummary: summary.toString(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: PlanBPrimitives.spacing2,
              children: [
                Text(
                  percent == null ? '–' : '$percent%',
                  key: const Key('charts_realism_percent'),
                  style: PlanBTypography.h5.copyWith(color: colors.textBrand),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    percent == null
                        ? 'no check-ins yet this week'
                        : 'of checked tasks ran as planned',
                    style: PlanBTypography.captionsRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (repeat != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            Container(
              key: const Key('charts_realism_overrun_row'),
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing1,
              ),
              decoration: BoxDecoration(
                color: chartsTrackColor(context.planB),
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: PlanBPrimitives.spacing1,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              repeat.headline,
                              style: PlanBTypography.captionsMedium.copyWith(
                                color: colors.textDefault,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              repeat.detail,
                              style: PlanBTypography.captionsSmRegular.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (repeat.typicalMin != null) ...[
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Semantics(
                      button: true,
                      label:
                          'Plan ${repeat.title} as '
                          '${formatDurationLower(repeat.typicalMin!)}',
                      excludeSemantics: true,
                      child: InkWell(
                        key: const Key('charts_realism_plan_button'),
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border100,
                        ),
                        onTap: () =>
                            unawaited(_confirmPlan(context, ref, repeat)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: PlanBMetrics.layoutMinTapTarget,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: PlanBPrimitives.spacing3,
                                vertical: PlanBPrimitives.spacing1 + 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceBrand,
                                borderRadius: BorderRadius.circular(
                                  PlanBPrimitives.border100,
                                ),
                              ),
                              child: Text(
                                planLabel,
                                style: PlanBTypography.captionsSmBold.copyWith(
                                  color: colors.textOnBrand,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
