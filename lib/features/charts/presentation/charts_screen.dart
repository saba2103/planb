import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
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
import 'package:planb/features/charts/presentation/widgets/completion_split_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_by_label_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_hourly_availability_card.dart';
import 'package:planb/features/charts/presentation/widgets/day_radial_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_heatmap_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_summary_card.dart';
import 'package:planb/features/charts/presentation/widgets/month_weekly_breakdown_card.dart';
import 'package:planb/features/charts/presentation/widgets/patterns_heatmap_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_available_trend_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_intensity_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_kpi_row.dart';
import 'package:planb/features/charts/presentation/widgets/week_realism_card.dart';
import 'package:planb/features/charts/presentation/widgets/week_time_allocation_card.dart';
import 'package:planb/features/charts/presentation/widgets/weekly_review_section.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

/// Centre Charts tab (`/charts`), driven entirely by local PowerSync streams
/// and domain chart calculations.
///
/// Adapts across Phone (`< 600 px`), Tablet (`600..1024 px`), and Desktop
/// (`> 1024 px`) while sharing a single [ScrollController] so resizing across
/// breakpoints never loses scroll offset or active filter state.
class ChartsScreen extends ConsumerStatefulWidget {
  const ChartsScreen({super.key, this.openWeeklyReview = false});

  /// Opens Week > Overview with the weekly review (`/charts?review=week`).
  final bool openWeeklyReview;

  @override
  ConsumerState<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends ConsumerState<ChartsScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _lastTrackedViewKey;

  void _trackChartViewedIfNeeded({
    required ChartsFilterState filter,
    required ChartsViewSnapshot snapshot,
  }) {
    final viewKey =
        '${filter.rangeKind.name}:${filter.subView.name}:${snapshot.isEmpty}';
    if (_lastTrackedViewKey == viewKey) return;
    _lastTrackedViewKey = viewKey;
    ref
        .read(planBAnalyticsProvider)
        .trackChartViewed(
          rangeKind: filter.rangeKind.name,
          subView: filter.subView.name,
          isEmpty: snapshot.isEmpty,
        );
  }

  @override
  void initState() {
    super.initState();
    if (widget.openWeeklyReview) _scheduleOpenReview();
  }

  @override
  void didUpdateWidget(ChartsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.openWeeklyReview && !oldWidget.openWeeklyReview) {
      _scheduleOpenReview();
    }
  }

  void _scheduleOpenReview() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(chartsFilterControllerProvider.notifier).openWeeklyReview();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final windowClass = context.planBWindowClass;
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
    final resolvedSnapshot = snapshotAsync.asData?.value;
    if (resolvedSnapshot != null) {
      _trackChartViewedIfNeeded(filter: filter, snapshot: resolvedSnapshot);
    }

    void openCreateTask() {
      final dateParam = filter.rangeKind == ChartsRangeKind.day
          ? '?date=${formatIsoDate(filter.range.start)}'
          : '';
      unawaited(context.push('/task/new$dateParam'));
    }

    // PRODUCT-QUESTION: Figma displays the Overview / By label / Patterns
    // sub-view chips on Week's By label and Patterns frames, while Day shows
    // all 4 overview cards inline. We expose these chips on Week and Month on
    // phone; on Tablet/Desktop all sections appear together in a multi-card
    // dashboard grid matching Figma Responsive.
    final showSubViewChips = filter.rangeKind != ChartsRangeKind.day;

    if (windowClass == PlanBWindowClass.phone) {
      return Column(
        children: [
          PlanBTitleBar.brand(
            avatarInitials: initials,
            onCtaPressed: openCreateTask,
            onAvatarTap: () => unawaited(context.push('/settings')),
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey<String>('charts_tab_scroll'),
              controller: _scrollController,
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
                                onTap: () => controller.setSubView(
                                  ChartsSubView.overview,
                                ),
                              ),
                              PlanBChipSm(
                                key: const Key('charts_subview_byLabel'),
                                label: 'By label',
                                selected:
                                    filter.subView == ChartsSubView.byLabel,
                                onTap: () => controller.setSubView(
                                  ChartsSubView.byLabel,
                                ),
                              ),
                              PlanBChipSm(
                                key: const Key('charts_subview_patterns'),
                                label: 'Patterns',
                                selected:
                                    filter.subView == ChartsSubView.patterns,
                                onTap: () => controller.setSubView(
                                  ChartsSubView.patterns,
                                ),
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
                            today: today,
                            showReview: filter.showsWeeklyReview(today),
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

    // Tablet (600..1024 px) & Desktop (> 1024 px) multi-card dashboard matching
    // Figma `PlanB/Tablet-Charts` (2184:75952) & `PlanB/Desktop-Charts`
    // (2186:75161).
    final isDesktop = windowClass == PlanBWindowClass.desktop;
    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    return ColoredBox(
      color: planBResponsiveCanvasColor(theme),
      child: SafeArea(
        left: false,
        child: ListView(
          key: const PageStorageKey<String>('charts_tab_scroll'),
          controller: _scrollController,
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPad,
            vertical: PlanBPrimitives.spacing6,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isDesktop
                      ? PlanBContentWidth.desktopDashboard
                      : PlanBContentWidth.tabletContent,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlanBPageTopBar(
                      title: 'Charts',
                      subtitle: 'Where your hours actually go',
                      onNotificationsTap: () =>
                          unawaited(context.push('/settings')),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: PlanBPrimitives.spacing4,
                      runSpacing: PlanBPrimitives.spacing3,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: ChartsSegmentedControl(
                            selected: filter.rangeKind,
                            onChanged: controller.setRangeKind,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: ChartsDateNavigator(
                            range: filter.range,
                            today: today,
                            onPrevious: controller.goPrevious,
                            onNext: controller.goNext,
                            onJumpToday: controller.goToToday,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    snapshotAsync.when(
                      data: (snapshot) => _WideChartsContent(
                        snapshot: snapshot,
                        isDesktop: isDesktop,
                        today: today,
                        showReview:
                            filter.rangeKind == ChartsRangeKind.week &&
                            filter.range.contains(today) &&
                            (filter.reviewRequested ||
                                filter.weekStart.isStartDay(today)),
                        onCreateTask: openCreateTask,
                        onOpenDay: (date) => controller.goToDate(
                          date,
                          rangeKind: ChartsRangeKind.day,
                        ),
                      ),
                      loading: () => const _ChartsLoadingSection(),
                      error: (_, _) => _ChartsErrorSection(
                        onRetry: () => ref.invalidate(chartsRangeTasksProvider),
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

class _WideChartsContent extends StatelessWidget {
  const _WideChartsContent({
    required this.snapshot,
    required this.isDesktop,
    required this.today,
    required this.showReview,
    required this.onCreateTask,
    required this.onOpenDay,
  });

  final ChartsViewSnapshot snapshot;
  final bool isDesktop;
  final DateTime today;
  final bool showReview;
  final VoidCallback onCreateTask;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final review = snapshot.week?.weeklyReview;
    final reviewSection = showReview && review != null
        ? <Widget>[
            WeeklyReviewSection(data: review, today: today),
            const SizedBox(height: PlanBPrimitives.spacing5),
          ]
        : const <Widget>[];

    if (snapshot.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...reviewSection,
          ChartsEmptyCard(onCreateTask: onCreateTask),
        ],
      );
    }

    switch (snapshot.kind) {
      case ChartsRangeKind.day:
        final day = snapshot.day!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ResponsivePairRow(
              left: day.radial == null
                  ? const SizedBox.shrink()
                  : DayRadialCard(data: day.radial!),
              right: CompletionSplitCard(
                key: const Key('charts_day_completion_split_card'),
                stats: day.checkinStats,
                subtitle: _daySplitSubtitle(day),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            _ResponsivePairRow(
              left: DayByLabelCard(
                entries: day.labelBreakdown,
                totalPlannedMin: day.budget.plannedMin,
              ),
              right: DayHourlyAvailabilityCard(data: day),
            ),
          ],
        );

      case ChartsRangeKind.week:
        final week = snapshot.week!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...reviewSection,
            WeekKpiRow(data: week),
            const SizedBox(height: PlanBPrimitives.spacing5),
            _ResponsivePairRow(
              leftFlex: isDesktop ? 6 : 1,
              rightFlex: isDesktop ? 5 : 1,
              left: week.intensity == null
                  ? const SizedBox.shrink()
                  : WeekIntensityCard(data: week.intensity!),
              right: WeekTimeAllocationCard(data: week),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            _ResponsivePairRow(
              left: week.realism == null
                  ? const SizedBox.shrink()
                  : WeekRealismCard(data: week.realism!),
              right: WeekAvailableTrendCard(data: week),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            _ResponsivePairRow(
              left: ByLabelDonutCard(
                entries: week.labelBreakdown,
                totalPlannedMin: week.plannedMin,
                rangeSubtitle: week.range.formatCompactSubtitle(),
              ),
              right: PatternsSection(patterns: week.patterns),
            ),
          ],
        );

      case ChartsRangeKind.month:
        final month = snapshot.month!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ResponsivePairRow(
              leftFlex: 6,
              rightFlex: 4,
              left: MonthHeatmapCard(data: month, onOpenDay: onOpenDay),
              right: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MonthSummaryCard(data: month),
                  const SizedBox(height: PlanBPrimitives.spacing5),
                  CompletionSplitCard(
                    key: const Key('charts_month_completion_split_card'),
                    stats: month.checkinStats,
                    subtitle: 'this month',
                  ),
                ],
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            _ResponsivePairRow(
              left: MonthWeeklyBreakdownCard(data: month),
              right: ByLabelDonutCard(
                entries: month.labelBreakdown,
                totalPlannedMin: month.totalPlannedMin,
                rangeSubtitle: month.range.formatCompactSubtitle(),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PatternsSection(patterns: month.patterns),
          ],
        );
    }
  }
}

String _daySplitSubtitle(DayChartData day) =>
    day.isToday ? 'so far today' : (day.isFuture ? 'planned only' : 'this day');

class _ResponsivePairRow extends StatelessWidget {
  const _ResponsivePairRow({
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
  });

  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 540) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: PlanBPrimitives.spacing4),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: leftFlex, child: left),
            const SizedBox(width: PlanBPrimitives.spacing5),
            Expanded(flex: rightFlex, child: right),
          ],
        );
      },
    );
  }
}

class _ChartsContent extends StatelessWidget {
  const _ChartsContent({
    required this.snapshot,
    required this.subView,
    required this.today,
    required this.showReview,
    required this.onCreateTask,
    required this.onOpenDay,
  });

  final ChartsViewSnapshot snapshot;
  final ChartsSubView subView;
  final DateTime today;
  final bool showReview;
  final VoidCallback onCreateTask;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final review = snapshot.week?.weeklyReview;
    final reviewSection = showReview && review != null
        ? <Widget>[
            WeeklyReviewSection(data: review, today: today),
            const SizedBox(height: PlanBPrimitives.spacing4),
          ]
        : const <Widget>[];

    if (snapshot.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...reviewSection,
          ChartsEmptyCard(onCreateTask: onCreateTask),
        ],
      );
    }

    switch (snapshot.kind) {
      case ChartsRangeKind.day:
        final day = snapshot.day!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (day.radial != null) ...[
              DayRadialCard(data: day.radial!),
              const SizedBox(height: PlanBPrimitives.spacing4),
            ],
            CompletionSplitCard(
              key: const Key('charts_day_completion_split_card'),
              stats: day.checkinStats,
              subtitle: _daySplitSubtitle(day),
            ),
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
                ...reviewSection,
                WeekKpiRow(data: week),
                if (week.intensity != null) ...[
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  WeekIntensityCard(data: week.intensity!),
                ],
                const SizedBox(height: PlanBPrimitives.spacing4),
                WeekTimeAllocationCard(data: week),
                if (week.realism != null) ...[
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  WeekRealismCard(data: week.realism!),
                ],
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
                CompletionSplitCard(
                  key: const Key('charts_month_completion_split_card'),
                  stats: month.checkinStats,
                  subtitle: 'this month',
                ),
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
