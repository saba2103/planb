import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/home/presentation/home_donut_chart.dart';
import 'package:planb/features/home/presentation/home_duration_strip.dart';
import 'package:planb/features/home/presentation/home_greetings_bar.dart';
import 'package:planb/features/home/presentation/home_mini_timeline.dart';
import 'package:planb/features/home/presentation/home_over_budget_banner.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/home/presentation/home_responsive_views.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Home tab (`/home`): PlanB's daily 24-hour time console.
///
/// Adapts across Phone (`< 600 px`), Tablet (`600..1024 px`), and Desktop
/// (`> 1024 px`) while sharing a single [ScrollController] so resizing across
/// breakpoints never loses scroll position or selection state.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final windowClass = context.planBWindowClass;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final displayName = _resolveDisplayName(
      profile?.displayName,
      authUser?.displayName,
    );
    final initials = _resolveInitials(displayName, authUser?.email);

    final clock = ref.watch(clockProvider);
    final policy = ref.watch(homeDayPolicyProvider);
    final tickEnabled = ref.watch(homeLiveTickerEnabledProvider);
    final clockSnap = ref.watch(homeClockProvider);
    final today = clockSnap.date;
    final nowMinute = clockSnap.minuteOfDay;
    final snapshotAsync = ref.watch(homeDaySnapshotProvider);
    final selection = ref.watch(homeDonutSelectionControllerProvider);

    void onCenterTap() => ref
        .read(homeDonutSelectionControllerProvider.notifier)
        .onCenterTap();
    void onMidnightCrossed() =>
        ref.read(homeClockProvider.notifier).syncWithClock();

    if (windowClass == PlanBWindowClass.phone) {
      return Column(
        children: [
          PlanBTitleBar.brand(
            avatarInitials: initials,
            onCtaPressed: () => unawaited(context.push('/task/new')),
            onAvatarTap: () => unawaited(context.push('/settings')),
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey<String>('home_tab_scroll'),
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
                        HomeGreetingsBar(
                          displayName: displayName,
                          clock: clock,
                          policy: policy,
                          tickEnabled: tickEnabled,
                          onMidnightCrossed: onMidnightCrossed,
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing6),
                        snapshotAsync.when(
                          data: (snapshot) => _HomeBody(
                            snapshot: snapshot,
                            nowMinuteOfDay: nowMinute,
                            selection: selection,
                            onCenterTap: onCenterTap,
                            onTaskArcTap: (task) => ref
                                .read(
                                  homeDonutSelectionControllerProvider.notifier,
                                )
                                .onTaskArcTap(task),
                            onFreeArcTap: (slot) => ref
                                .read(
                                  homeDonutSelectionControllerProvider.notifier,
                                )
                                .onFreeArcTap(slot),
                            onDumpCountTap: () => context.go('/dump'),
                            onOpenTaskDetail: (task) =>
                                _openTaskDetail(context, task),
                            onOpenCreateForSlot: (slot) => _openCreateForSlot(
                              context,
                              snapshot.date,
                              slot,
                            ),
                          ),
                          loading: () => const _HomeLoadingSection(),
                          error: (error, _) => _HomeErrorSection(
                            onRetry: () => ref.invalidate(homeDayTasksProvider),
                          ),
                        ),
                        const PlanBFooter(tagline: PlanBFooter.homeTagline),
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

    // Tablet (600..1024 px) & Desktop (> 1024 px) layouts matching Figma
    // `PlanB/Tablet-Home` (2184:75150) & `PlanB/Desktop-Home` (2185:75170).
    // PRODUCT-QUESTION: Desktop Figma frames show a "Search tasks & todos" box
    // in the top bar; global search is not in MVP scope, so it is omitted.
    final isDesktop = windowClass == PlanBWindowClass.desktop;
    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    return ColoredBox(
      color: planBResponsiveCanvasColor(theme),
      child: SafeArea(
        left: false,
        child: ListView(
          key: const PageStorageKey<String>('home_tab_scroll'),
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
                      title: isDesktop
                          ? formatTimeOfDayGreeting(nowMinute, displayName)
                          : 'Today',
                      subtitle: formatFullLongDate(today),
                      primaryActionLabel: 'New Task',
                      onPrimaryAction: () =>
                          unawaited(context.push('/task/new')),
                      onNotificationsTap: () =>
                          unawaited(context.push('/settings')),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    snapshotAsync.when(
                      loading: () => const _HomeLoadingSection(),
                      error: (_, _) => _HomeErrorSection(
                        onRetry: () => ref.invalidate(homeDayTasksProvider),
                      ),
                      data: (snapshot) {
                        if (isDesktop) {
                          return _DesktopHomeDashboard(
                            displayName: displayName,
                            today: today,
                            clock: clock,
                            policy: policy,
                            tickEnabled: tickEnabled,
                            nowMinute: nowMinute,
                            snapshot: snapshot,
                            selection: selection,
                            onMidnightCrossed: onMidnightCrossed,
                            onCenterTap: onCenterTap,
                            onOpenTaskDetail: (task) =>
                                _openTaskDetail(context, task),
                            onEmptyHourTap: (hour) => _openCreateForHour(
                              context,
                              snapshot.date,
                              hour,
                            ),
                            onOpenTodosTab: () => context.go('/todo'),
                          );
                        }
                        return _TabletHomeDashboard(
                          displayName: displayName,
                          today: today,
                          clock: clock,
                          policy: policy,
                          tickEnabled: tickEnabled,
                          nowMinute: nowMinute,
                          snapshot: snapshot,
                          selection: selection,
                          onMidnightCrossed: onMidnightCrossed,
                          onCenterTap: onCenterTap,
                          onOpenTaskDetail: (task) =>
                              _openTaskDetail(context, task),
                          onCreateTask: () =>
                              unawaited(context.push('/task/new')),
                          onEmptyHourTap: (hour) =>
                              _openCreateForHour(context, snapshot.date, hour),
                        );
                      },
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    const PlanBFooter(tagline: PlanBFooter.homeTagline),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _openCreateForHour(
    BuildContext context,
    DateTime date,
    int hour,
  ) {
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'date': formatIsoDate(date),
        'start': '${hour * minutesPerHour}',
      },
    );
    unawaited(context.push(uri.toString()));
  }

  static String _resolveDisplayName(String? profileName, String? authName) {
    final p = profileName?.trim();
    if (p != null && p.isNotEmpty) return p;
    final a = authName?.trim();
    if (a != null && a.isNotEmpty) return a;
    return '';
  }

  static String _resolveInitials(String displayName, String? email) {
    if (displayName.isNotEmpty) {
      return displayName[0].toUpperCase();
    }
    final e = email?.trim();
    if (e != null && e.isNotEmpty) {
      return e[0].toUpperCase();
    }
    return 'S';
  }

  static void _openCreateForSlot(
    BuildContext context,
    DateTime date,
    FreeSlot slot,
  ) {
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'date': formatIsoDate(date),
        'start': '${slot.startMinute}',
        'duration': '${slot.durationMin}',
      },
    );
    unawaited(context.push(uri.toString()));
  }

  static void _openTaskDetail(BuildContext context, DayTask task) {
    final uri = Uri(
      path: '/task/${Uri.encodeComponent(task.id)}',
      queryParameters: <String, String>{'date': formatIsoDate(task.date)},
    );
    unawaited(context.push(uri.toString()));
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.snapshot,
    required this.nowMinuteOfDay,
    required this.selection,
    required this.onCenterTap,
    required this.onTaskArcTap,
    required this.onFreeArcTap,
    required this.onDumpCountTap,
    required this.onOpenTaskDetail,
    required this.onOpenCreateForSlot,
  });

  final HomeDaySnapshot snapshot;
  final int nowMinuteOfDay;
  final HomeDonutSelection selection;
  final VoidCallback onCenterTap;
  final ValueChanged<DayTask> onTaskArcTap;
  final ValueChanged<FreeSlot> onFreeArcTap;
  final VoidCallback onDumpCountTap;
  final ValueChanged<DayTask> onOpenTaskDetail;
  final ValueChanged<FreeSlot> onOpenCreateForSlot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeDurationStrip(budget: snapshot.budget),
        const SizedBox(height: PlanBPrimitives.spacing3),
        HomeMiniTimeline(
          segments: snapshot.timelineSegments,
          nowMinuteOfDay: nowMinuteOfDay,
        ),
        if (snapshot.isOverBudget) ...[
          const SizedBox(height: PlanBPrimitives.spacing5),
          HomeOverBudgetBanner(snapshot: snapshot, onTaskTap: onOpenTaskDetail),
        ],
        const SizedBox(height: PlanBPrimitives.spacing6),
        HomeDonutChart(
          snapshot: snapshot,
          selection: selection,
          nowMinuteOfDay: nowMinuteOfDay,
          onCenterTap: onCenterTap,
          onTaskArcTap: onTaskArcTap,
          onFreeArcTap: onFreeArcTap,
          onDumpCountTap: onDumpCountTap,
        ),
        const SizedBox(height: PlanBPrimitives.spacing6),
        _TodayScheduleList(
          snapshot: snapshot,
          onOpenTaskDetail: onOpenTaskDetail,
          onOpenCreateForSlot: onOpenCreateForSlot,
        ),
        if (snapshot.hasUntimedTasks) ...[
          const SizedBox(height: PlanBPrimitives.spacing5),
          _AnytimeTodaySection(
            snapshot: snapshot,
            onOpenTaskDetail: onOpenTaskDetail,
          ),
        ],
        if (snapshot.hasCountsTomorrow) ...[
          const SizedBox(height: PlanBPrimitives.spacing5),
          _CountsTomorrowSection(
            snapshot: snapshot,
            onOpenTaskDetail: onOpenTaskDetail,
          ),
        ],
      ],
    );
  }
}

class _TodayScheduleList extends StatelessWidget {
  const _TodayScheduleList({
    required this.snapshot,
    required this.onOpenTaskDetail,
    required this.onOpenCreateForSlot,
  });

  final HomeDaySnapshot snapshot;
  final ValueChanged<DayTask> onOpenTaskDetail;
  final ValueChanged<FreeSlot> onOpenCreateForSlot;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('home_schedule_list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < snapshot.timelineEntries.length; i++) ...[
          if (i > 0) const SizedBox(height: PlanBPrimitives.spacing1),
          switch (snapshot.timelineEntries[i]) {
            HomeTaskListEntry(:final task) => PlanBTaskListItem(
              key: ValueKey<String>('home_task_${task.id}'),
              title: task.title,
              kind: task.kind,
              labelColour: LabelColour.fromKey(task.label?.colourKey),
              durationLabel: formatDurationUpper(task.durationMin),
              timeRangeLabel: formatTaskTimeRange(task),
              onTap: () => onOpenTaskDetail(task),
            ),
            HomeFreeSlotListEntry(:final slot) => PlanBTaskListItem(
              key: ValueKey<String>(
                'home_slot_${slot.startMinute}_${slot.endMinute}',
              ),
              title: 'Add New Task',
              kind: TaskKind.flexible,
              durationLabel: formatDurationUpper(slot.durationMin),
              timeRangeLabel: formatTimeRange(slot.startMinute, slot.endMinute),
              isFreeSlot: true,
              isHighlightedFreeSlot: snapshot.isEmpty,
              onTap: () => onOpenCreateForSlot(slot),
            ),
          },
        ],
      ],
    );
  }
}

class _AnytimeTodaySection extends StatelessWidget {
  const _AnytimeTodaySection({
    required this.snapshot,
    required this.onOpenTaskDetail,
  });

  final HomeDaySnapshot snapshot;
  final ValueChanged<DayTask> onOpenTaskDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final unplacedText =
        '${formatDurationLower(snapshot.budget.untimedMin)} unplaced';

    return Column(
      key: const Key('home_anytime_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing2,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'ANYTIME TODAY',
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Text(
                unplacedText,
                style: PlanBTypography.captionsSmBold.copyWith(
                  color: colors.textBrand,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        for (var i = 0; i < snapshot.untimedTasks.length; i++) ...[
          if (i > 0) const SizedBox(height: PlanBPrimitives.spacing2),
          PlanBTaskListItem(
            key: ValueKey<String>(
              'home_untimed_${snapshot.untimedTasks[i].id}',
            ),
            title: snapshot.untimedTasks[i].title,
            kind: snapshot.untimedTasks[i].kind,
            labelColour: LabelColour.fromKey(
              snapshot.untimedTasks[i].label?.colourKey,
            ),
            durationLabel: formatDurationUpper(
              snapshot.untimedTasks[i].durationMin,
            ),
            timeRangeLabel: 'No time set',
            isSubtleCard: true,
            isTimeRangeMuted: true,
            onTap: () => onOpenTaskDetail(snapshot.untimedTasks[i]),
          ),
        ],
      ],
    );
  }
}

class _CountsTomorrowSection extends StatelessWidget {
  const _CountsTomorrowSection({
    required this.snapshot,
    required this.onOpenTaskDetail,
  });

  final HomeDaySnapshot snapshot;
  final ValueChanged<DayTask> onOpenTaskDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final tomorrowWeekday = homeWeekdayName(addDays(snapshot.date, 1));

    return Column(
      key: const Key('home_counts_tomorrow_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing2,
          ),
          child: Text(
            'TONIGHT · COUNTS TOMORROW',
            style: PlanBTypography.captionsSmBold.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing2),
        for (var i = 0; i < snapshot.countsTomorrow.length; i++) ...[
          if (i > 0) const SizedBox(height: PlanBPrimitives.spacing2),
          _DashedBorderContainer(
            color: colors.borderDisabled,
            radius: PlanBMetrics.taskListBorderRadius,
            child: Opacity(
              opacity: 0.45,
              child: PlanBTaskListItem(
                key: ValueKey<String>(
                  'home_tomorrow_${snapshot.countsTomorrow[i].id}',
                ),
                title: snapshot.countsTomorrow[i].title,
                kind: snapshot.countsTomorrow[i].kind,
                labelColour: LabelColour.fromKey(
                  snapshot.countsTomorrow[i].label?.colourKey,
                ),
                durationLabel: formatDurationUpper(
                  snapshot.countsTomorrow[i].durationMin,
                ),
                timeRangeLabel: formatTaskTimeRange(snapshot.countsTomorrow[i]),
                isTimeRangeMuted: true,
                onTap: () => onOpenTaskDetail(snapshot.countsTomorrow[i]),
              ),
            ),
          ),
        ],
        const SizedBox(height: PlanBPrimitives.spacing2),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing2,
          ),
          child: Text(
            "Crosses midnight, so it comes out of $tomorrowWeekday's 24h.",
            style: PlanBTypography.captionsSmMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedBorderContainer extends StatelessWidget {
  const _DashedBorderContainer({
    required this.color,
    required this.radius,
    required this.child,
  });

  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedRRectPainter(color: color, radius: radius),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(PlanBPrimitives.border1),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlanBPrimitives.border2;

    const dashLength = PlanBPrimitives.spacing1;
    const gapLength = PlanBPrimitives.spacing1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _HomeLoadingSection extends StatelessWidget {
  const _HomeLoadingSection();

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      key: const Key('home_loading_state'),
      padding: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: PlanBPrimitives.size10,
            height: PlanBPrimitives.size10,
            child: CircularProgressIndicator(
              strokeWidth: PlanBPrimitives.border4,
              color: colors.surfaceBrand,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Text(
            'Loading your day...',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeErrorSection extends StatelessWidget {
  const _HomeErrorSection({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('home_error_state'),
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing5),
      decoration: BoxDecoration(
        color: colors.colorsErrorLight,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: PlanBPrimitives.size12,
            color: colors.colorsError,
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            "Couldn't load today's schedule",
            style: PlanBTypography.displayBold.copyWith(
              color: colors.textDefault,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            'Your local data is safe. Try refreshing.',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          PlanBButton(label: 'Try again', compact: true, onPressed: onRetry),
        ],
      ),
    );
  }
}

class _TabletHomeDashboard extends StatelessWidget {
  const _TabletHomeDashboard({
    required this.displayName,
    required this.today,
    required this.clock,
    required this.policy,
    required this.tickEnabled,
    required this.nowMinute,
    required this.snapshot,
    required this.selection,
    required this.onMidnightCrossed,
    required this.onCenterTap,
    required this.onOpenTaskDetail,
    required this.onCreateTask,
    required this.onEmptyHourTap,
  });

  final String displayName;
  final DateTime today;
  final Clock clock;
  final DayPolicy policy;
  final bool tickEnabled;
  final int nowMinute;
  final HomeDaySnapshot snapshot;
  final HomeDonutSelection selection;
  final VoidCallback onMidnightCrossed;
  final VoidCallback onCenterTap;
  final ValueChanged<DayTask> onOpenTaskDetail;
  final VoidCallback onCreateTask;
  final ValueChanged<int> onEmptyHourTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeResponsiveCountdownCard(
          displayName: displayName,
          today: today,
          clock: clock,
          policy: policy,
          tickEnabled: tickEnabled,
          onMidnightCrossed: onMidnightCrossed,
          snapshot: snapshot,
          onOpenTaskDetail: onOpenTaskDetail,
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        LayoutBuilder(
          builder: (context, constraints) {
            final sideBySide = constraints.maxWidth >= 520;
            final plannedCard = HomeResponsivePlannedCard(
              snapshot: snapshot,
              selection: selection,
              onCenterTap: onCenterTap,
            );
            final upNextCard = HomeResponsiveUpNextCard(
              snapshot: snapshot,
              nowMinuteOfDay: nowMinute,
              onOpenTaskDetail: onOpenTaskDetail,
              onCreateTask: onCreateTask,
            );
            if (!sideBySide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  plannedCard,
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  upNextCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: plannedCard),
                const SizedBox(width: PlanBPrimitives.spacing5),
                Expanded(child: upNextCard),
              ],
            );
          },
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        HomeResponsiveDayGridCard(
          snapshot: snapshot,
          nowMinuteOfDay: nowMinute,
          onEmptyHourTap: onEmptyHourTap,
          onTaskTap: onOpenTaskDetail,
          viewportHeight: 540,
        ),
        if (snapshot.hasCountsTomorrow) ...[
          const SizedBox(height: PlanBPrimitives.spacing5),
          _CountsTomorrowSection(
            snapshot: snapshot,
            onOpenTaskDetail: onOpenTaskDetail,
          ),
        ],
      ],
    );
  }
}

class _DesktopHomeDashboard extends StatelessWidget {
  const _DesktopHomeDashboard({
    required this.displayName,
    required this.today,
    required this.clock,
    required this.policy,
    required this.tickEnabled,
    required this.nowMinute,
    required this.snapshot,
    required this.selection,
    required this.onMidnightCrossed,
    required this.onCenterTap,
    required this.onOpenTaskDetail,
    required this.onEmptyHourTap,
    required this.onOpenTodosTab,
  });

  final String displayName;
  final DateTime today;
  final Clock clock;
  final DayPolicy policy;
  final bool tickEnabled;
  final int nowMinute;
  final HomeDaySnapshot snapshot;
  final HomeDonutSelection selection;
  final VoidCallback onMidnightCrossed;
  final VoidCallback onCenterTap;
  final ValueChanged<DayTask> onOpenTaskDetail;
  final ValueChanged<int> onEmptyHourTap;
  final VoidCallback onOpenTodosTab;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeResponsiveCountdownCard(
                displayName: displayName,
                today: today,
                clock: clock,
                policy: policy,
                tickEnabled: tickEnabled,
                onMidnightCrossed: onMidnightCrossed,
                snapshot: snapshot,
                onOpenTaskDetail: onOpenTaskDetail,
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              HomeResponsiveDayGridCard(
                snapshot: snapshot,
                nowMinuteOfDay: nowMinute,
                onEmptyHourTap: onEmptyHourTap,
                onTaskTap: onOpenTaskDetail,
                viewportHeight: 620,
              ),
              if (snapshot.hasCountsTomorrow) ...[
                const SizedBox(height: PlanBPrimitives.spacing5),
                _CountsTomorrowSection(
                  snapshot: snapshot,
                  onOpenTaskDetail: onOpenTaskDetail,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing6),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HomeResponsivePlannedCard(
                snapshot: snapshot,
                selection: selection,
                onCenterTap: onCenterTap,
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              HomeResponsiveTodosCard(
                today: today,
                onOpenTodosTab: onOpenTodosTab,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
