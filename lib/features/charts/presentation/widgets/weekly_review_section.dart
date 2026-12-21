import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/domain/charts_revamp.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';
import 'package:planb/features/charts/presentation/widgets/patterns_heatmap_card.dart';

/// Forgiving copy under "Repeats you kept" (Figma `2199:78910`).
const String repeatsKeptNote =
    'New habits take around two months to stick. Missing a day doesn’t '
    'undo the progress.';

/// R6 weekly review (Figma `2195:79498`): last week in three numbers, the
/// repeats you kept, and insights. Shown on Week > Overview on Mondays or
/// when opened from Home's fresh-start card.
class WeeklyReviewSection extends StatelessWidget {
  const WeeklyReviewSection({
    required this.data,
    required this.today,
    super.key,
  });

  final WeeklyReviewData data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('charts_weekly_review_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ReviewHeroCard(data: data, today: today),
        const SizedBox(height: PlanBPrimitives.spacing4),
        _RepeatsKeptCard(rows: data.repeats),
        if (data.insights.isNotEmpty) ...[
          const SizedBox(height: PlanBPrimitives.spacing4),
          ChartsInsightsCard(
            key: const Key('charts_weekly_review_insights'),
            insights: data.insights,
          ),
        ],
      ],
    );
  }
}

class _ReviewHeroCard extends ConsumerWidget {
  const _ReviewHeroCard({required this.data, required this.today});

  final WeeklyReviewData data;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final onBrand = colors.textOnBrand;
    final waiting = ref.watch(chartsWaitingDumpCountProvider).asData?.value;
    final percent = data.asPlannedPercent;
    final numbers = <(String, String, String)>[
      (formatDurationLower(data.plannedMin), 'planned', 'planned'),
      (
        '${data.dumpPlacedCount}',
        'dump tasks placed',
        data.dumpPlacedCount == 1 ? 'dump task placed' : 'dump tasks placed',
      ),
      (percent == null ? '–' : '$percent%', 'ran as planned', ''),
    ];
    final realismText = percent == null
        ? 'no check-ins'
        : '$percent percent ran as planned';
    final summary =
        'Week in review, ${data.range.formatCompactSubtitle()}. '
        '${numbers[0].$1} planned, ${numbers[1].$1} ${numbers[1].$3}, '
        '$realismText.';

    return Semantics(
      container: true,
      label: summary,
      child: Container(
        key: const Key('charts_weekly_review_card'),
        padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
        decoration: BoxDecoration(
          color: colors.surfaceBrand,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weekdayFullName(today.weekday).toUpperCase()} '
                    '· WEEK IN REVIEW',
                    style: PlanBTypography.captionsSmBold.copyWith(
                      color: onBrand,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Text(
                    'Last week in three numbers',
                    style: PlanBTypography.h6.copyWith(color: onBrand),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  Wrap(
                    spacing: PlanBPrimitives.spacing2,
                    runSpacing: PlanBPrimitives.spacing2,
                    children: [
                      for (final n in numbers)
                        _NumberTile(value: n.$1, caption: n.$2, color: onBrand),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            Wrap(
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing1,
              children: [
                _ReviewPill(
                  key: const Key('charts_weekly_review_plan_week'),
                  label: 'Plan this week',
                  background: PlanBPrimitives.primaryNeutral0,
                  foreground: PlanBPrimitives.brandBrandBlue,
                  onTap: () =>
                      unawaited(context.push('/dump/review?scope=week')),
                ),
                if (waiting != null && waiting > 0)
                  _ReviewPill(
                    key: const Key('charts_weekly_review_waiting'),
                    label:
                        '$waiting dump ${waiting == 1 ? 'task' : 'tasks'} '
                        'waiting',
                    background: colors.surfaceBrand,
                    foreground: onBrand,
                    border: onBrand.withValues(alpha: 0.45),
                    onTap: () => context.go('/dump'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberTile extends StatelessWidget {
  const _NumberTile({
    required this.value,
    required this.caption,
    required this.color,
  });

  final String value;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 92),
      child: Container(
        padding: const EdgeInsets.all(PlanBPrimitives.spacing2 + 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9 - 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: PlanBTypography.h6.copyWith(color: color)),
            Text(
              caption,
              style: PlanBTypography.captionsSmRegular.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewPill extends StatelessWidget {
  const _ReviewPill({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    super.key,
    this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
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
                color: background,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
                border: border == null ? null : Border.all(color: border!),
              ),
              child: Text(
                label,
                style: PlanBTypography.captionsSmBold.copyWith(
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RepeatsKeptCard extends StatelessWidget {
  const _RepeatsKeptCard({required this.rows});

  final List<RepeatKeptRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final rowSummary = rows.isEmpty
        ? 'No Flexible repeats last week.'
        : rows.map((r) => '${r.title}, ${r.subtitle}').join('. ');

    return ChartsCard(
      key: const Key('charts_repeats_kept_card'),
      title: 'Repeats you kept',
      // Label kept as in Figma: streaks are Phase 4.
      subtitle: 'Phase 4 preview',
      semanticsSummary: 'Repeats you kept. $rowSummary. $repeatsKeptNote',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (rows.isEmpty)
              Text(
                'No Flexible repeats last week.',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            for (final r in rows) ...[
              Row(
                key: Key('charts_repeat_kept_${r.seriesId}'),
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textDefault,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          r.subtitle,
                          style: PlanBTypography.captionsSmRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Wrap(
                    spacing: PlanBPrimitives.spacing1,
                    children: [
                      for (final kept in r.kept)
                        Container(
                          width: PlanBPrimitives.size6,
                          height: PlanBPrimitives.size6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: kept
                                ? LabelColour.resolveOrNoLabel(
                                    r.colourKey,
                                    theme.brightness,
                                  )
                                : chartsTrackColor(theme),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
            ],
            if (rows.isEmpty) const SizedBox(height: PlanBPrimitives.spacing3),
            Text(
              repeatsKeptNote,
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
