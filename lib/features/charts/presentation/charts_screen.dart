import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/charts_providers.dart';
import 'package:planb/features/charts/presentation/widgets/by_label_donut_card.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';
import 'package:planb/features/charts/presentation/widgets/charts_date_navigator.dart';
import 'package:planb/features/charts/presentation/widgets/charts_empty_card.dart';
import 'package:planb/features/charts/presentation/widgets/charts_segmented_control.dart';
import 'package:planb/features/charts/presentation/widgets/day_by_label_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_fixed_flexible_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_hourly_availability_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_planned_completed_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_heatmap_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_summary_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_weekly_breakdown_card.dart';
import 'package:planb/features/charts/presentation/widgets/patterns_heatmap_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_available_trend_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_kpi_row.dart';
import 'package:planb/features/charts/presentation/widgets/week_planned_completed_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_time_allocation_card.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

/// Centre Charts tab (`/charts`), driven entirely by local PowerSync streams
/// and domain chart calculations.
class ChartsScreen extends ConsumerWidget {
  const ChartsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final initials = _resolveInitials(
      profile?.displayName ?? authUser?.displayName,
      authUser?.email,
    );

    final today = ref.watch(homeClockProvider.select((s) => s.date));
    final filter = ref.watch(chartsFilterControllerProvider);
    final controller = ref.read(chartsFilterControllerProvider.notifier);
    final snapshotAsync = ref.watch(chartsViewSnapshotProvider);
    final colors = context.planBColors;

    void openCreateTask() {
      final dateParam = filter.rangeKind == ChartsRangeKind.day
          ? '?date=${formatIsoDate(filter.range.start)}'
          : '';
      unawaited(context.push('/task/new$dateParam'));
    }

    // PRODUCT-QUESTION: Figma displays the Overview / By label / Patterns
    // sub-view chips on Week's By label and Patterns frames, while Day shows
    // all 4 overview cards inline. We expose these chips on Week and Month;
    // confirm whether Day should remain single-page or also show sub-view
    // chips.
    final showSubViewChips = filter.rangeKind != ChartsRangeKind.day;

    return Column(
      children: [
        PlanBTitleBar.brand(
          avatarInitials: initials,
          onCtaPressed: openCreateTask,
          onAvatarTap: () {
            if (kDebugMode) {
              unawaited(context.push('/dev/sync'));
            }
          },
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('charts_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing5,
              vertical: PlanBPrimitives.spacing4,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Charts',
                        style: PlanBTypography.h5.copyWith(
                          color: colors.textDefault,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      Text(
                        'Where your hours actually go',
                        style: PlanBTypography.captionsRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing5),
                      ChartsSegmentedControl(
                        selected: filter.rangeKind,
                        onChanged: controller.setRangeKind,
                      ),
                      if (showSubViewChips) ...[
                        const SizedBox(height: PlanBPrimitives.spacing3),
                        Wrap(
                          spacing: PlanBPrimitives.spacing2,
                          runSpacing: PlanBPrimitives.spacing1,
                          children: [
                            PlanBChipSm(
                              key: const Key('charts_subview_overview'),
                              label: 'Overview',
                              selected:
                                  filter.subView == ChartsSubView.overview,
                              onTap: () =>
                                  controller.setSubView(ChartsSubView.overview),
                            ),
                            PlanBChipSm(
                              key: const Key('charts_subview_byLabel'),
                              label: 'By label',
                              selected: filter.subView == ChartsSubView.byLabel,
                              onTap: () =>
                                  controller.setSubView(ChartsSubView.byLabel),
                            ),
                            PlanBChipSm(
                              key: const Key('charts_subview_patterns'),
                              label: 'Patterns',
                              selected:
                                  filter.subView == ChartsSubView.patterns,
                              onTap: () =>
                                  controller.setSubView(ChartsSubView.patterns),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: PlanBPrimitives.spacing3),
                      ChartsDateNavigator(
                        range: filter.range,
                        today: today,
                        onPrevious: controller.goPrevious,
                        onNext: controller.goNext,
                        onJumpToday: controller.goToToday,
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing4),
                      snapshotAsync.when(
                        data: (snapshot) => _ChartsContent(
                          snapshot: snapshot,
                          subView: filter.subView,
                          onCreateTask: openCreateTask,
                          onOpenDay: (date) => controller.goToDate(
                            date,
                            rangeKind: ChartsRangeKind.day,
                          ),
                        ),
                        loading: () => const _ChartsLoadingSection(),
                        error: (_, _) => _ChartsErrorSection(
                          onRetry: () =>
                              ref.invalidate(chartsRangeTasksProvider),
                        ),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing4),
                      const PlanBFooter(tagline: PlanBFooter.chartsTagline),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _resolveInitials(String? name, String? email) {
    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return trimmedName[0].toUpperCase();
    }
    final trimmedEmail = email?.trim();
    if (trimmedEmail != null && trimmedEmail.isNotEmpty) {
      return trimmedEmail[0].toUpperCase();
    }
    return 'S';
  }
}

class _ChartsContent extends StatelessWidget {
  const _ChartsContent({
    required this.snapshot,
    required this.subView,
    required this.onCreateTask,
    required this.onOpenDay,
  });

  final ChartsViewSnapshot snapshot;
  final ChartsSubView subView;
  final VoidCallback onCreateTask;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    if (snapshot.isEmpty) {
      return ChartsEmptyCard(onCreateTask: onCreateTask);
    }

    switch (snapshot.kind) {
      case ChartsRangeKind.day:
        final day = snapshot.day!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DayFixedFlexibleCard(budget: day.budget),
            const SizedBox(height: PlanBPrimitives.spacing4),
            DayPlannedCompletedCard(data: day),
            const SizedBox(height: PlanBPrimitives.spacing4),
            DayByLabelCard(
              entries: day.labelBreakdown,
              totalPlannedMin: day.budget.plannedMin,
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            DayHourlyAvailabilityCard(data: day),
          ],
        );

      case ChartsRangeKind.week:
        final week = snapshot.week!;
        switch (subView) {
          case ChartsSubView.overview:
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WeekKpiRow(data: week),
                const SizedBox(height: PlanBPrimitives.spacing4),
                WeekTimeAllocationCard(data: week),
                const SizedBox(height: PlanBPrimitives.spacing4),
                WeekPlannedCompletedCard(data: week),
                const SizedBox(height: PlanBPrimitives.spacing4),
                WeekAvailableTrendCard(data: week),
              ],
            );
          case ChartsSubView.byLabel:
            return ByLabelDonutCard(
              entries: week.labelBreakdown,
              totalPlannedMin: week.plannedMin,
              rangeSubtitle: week.range.formatCompactSubtitle(),
            );
          case ChartsSubView.patterns:
            return PatternsSection(patterns: week.patterns);
        }

      case ChartsRangeKind.month:
        final month = snapshot.month!;
        switch (subView) {
          case ChartsSubView.overview:
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MonthHeatmapCard(data: month, onOpenDay: onOpenDay),
                const SizedBox(height: PlanBPrimitives.spacing4),
                MonthSummaryCard(data: month),
                const SizedBox(height: PlanBPrimitives.spacing4),
                MonthWeeklyBreakdownCard(data: month),
              ],
            );
          case ChartsSubView.byLabel:
            return ByLabelDonutCard(
              entries: month.labelBreakdown,
              totalPlannedMin: month.totalPlannedMin,
              rangeSubtitle: month.range.formatCompactSubtitle(),
            );
          case ChartsSubView.patterns:
            return PatternsSection(patterns: month.patterns);
        }
    }
  }
}

class _ChartsLoadingSection extends StatelessWidget {
  const _ChartsLoadingSection();

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final barColor = chartsTrackColor(theme);
    return Column(
      key: const Key('charts_loading_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final height in const [84.0, 140.0, 120.0]) ...[
          Container(
            height: height,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
        ],
      ],
    );
  }
}

class _ChartsErrorSection extends StatelessWidget {
  const _ChartsErrorSection({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return ChartsCard(
      key: const Key('charts_error_card'),
      title: 'Unable to load charts',
      semanticsSummary: 'Unable to load charts. Tap retry to try again.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your local schedule could not be read right now. Try refreshing.',
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          PlanBButton(
            key: const Key('charts_retry_button'),
            label: 'Try again',
            variant: PlanBButtonVariant.outline,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
