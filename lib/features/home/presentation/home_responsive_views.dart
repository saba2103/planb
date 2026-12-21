import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/presentation/calendar_anytime_strip.dart';
import 'package:planb/features/calendar/presentation/calendar_hour_grid.dart';
import 'package:planb/features/home/domain/home_day_snapshot.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/home/domain/home_revamp_snapshot.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_countdown_payoff_card.dart';
import 'package:planb/features/home/presentation/home_greetings_bar.dart';
import 'package:planb/features/home/presentation/home_over_budget_banner.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';

/// Formats a full human date like `"Tuesday, 15 December 2026"`.
String formatFullLongDate(DateTime date) {
  const weekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} '
      '${months[date.month - 1]} ${date.year}';
}

/// Time-of-day greeting for Desktop Home top bar (`"Good afternoon, Saba"`).
String formatTimeOfDayGreeting(int minuteOfDay, String displayName) {
  final period = minuteOfDay < 12 * 60
      ? 'Good morning'
      : minuteOfDay < 17 * 60
      ? 'Good afternoon'
      : 'Good evening';
  final name = displayName.trim();
  return name.isEmpty ? period : '$period, $name';
}

/// Countdown & 24h Fixed/Flexible/Available hero card matching Figma
/// `PlanB/Tablet-Home` (`2184:75209`) and `PlanB/Desktop-Home` (`2185:75258`).
class HomeResponsiveCountdownCard extends StatelessWidget {
  const HomeResponsiveCountdownCard({
    required this.displayName,
    required this.today,
    required this.clock,
    required this.policy,
    required this.tickEnabled,
    required this.onMidnightCrossed,
    super.key,
    this.snapshot,
    this.revampSnapshot,
    this.priorityCardsWidget,
    this.onOpenTaskDetail,
    this.onNextFixedTap,
  });

  final String displayName;
  final DateTime today;
  final Clock clock;
  final DayPolicy policy;
  final bool tickEnabled;
  final VoidCallback onMidnightCrossed;
  final HomeDaySnapshot? snapshot;
  final HomeRevampSnapshot? revampSnapshot;
  final Widget? priorityCardsWidget;
  final ValueChanged<DayTask>? onOpenTaskDetail;
  final ValueChanged<DayTask>? onNextFixedTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final trimmed = displayName.trim();
    final name = trimmed.isEmpty ? 'there' : trimmed;
    final countdownFormat =
        revampSnapshot?.countdownFormat ?? CountdownFormat.decimal;
    final isWindDown = revampSnapshot?.isWindDown ?? false;
    final showPayoff = revampSnapshot?.shouldShowPayoff ?? false;
    final budget =
        snapshot?.budget ??
        DayBudget(
          date: today,
          fixedMin: 0,
          flexibleMin: 0,
          plannedMin: 0,
          availableMin: policy.budgetMinutesPerDay,
          overByMin: 0,
          untimedMin: 0,
          budgetMin: policy.budgetMinutesPerDay,
          taskCount: 0,
        );
    final totalDenom = math.max(
      budget.budgetMin,
      budget.fixedMin + budget.flexibleMin + budget.availableMin,
    );

    return PlanBResponsiveCard(
      key: const Key('home_responsive_countdown_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Hello,',
                      style: PlanBTypography.bodyRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      '$name!',
                      style: PlanBTypography.h4.copyWith(
                        color: colors.textDefault,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (countdownFormat != CountdownFormat.off) ...[
                const SizedBox(width: PlanBPrimitives.spacing3),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HomeCountdownClock(
                      clock: clock,
                      policy: policy,
                      format: countdownFormat,
                      isWindDown: isWindDown,
                      tickEnabled: tickEnabled,
                      onMidnightCrossed: onMidnightCrossed,
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      HomeGreetingsBar.subtitleFor(
                        format: countdownFormat,
                        isWindDown: isWindDown,
                      ),
                      key: const Key('home_countdown_subtitle'),
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          if (showPayoff) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            HomeCountdownPayoffCard(
              payoff: revampSnapshot!.payoff,
              onNextFixedTap: onNextFixedTap ?? onOpenTaskDetail,
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing3),
          Text(
            formatFullLongDate(today),
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          _SegmentedBudgetBar(budget: budget, totalDenom: totalDenom),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing4,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              _BudgetLegendChip(
                color: colors.semanticFixed,
                label: '${formatDurationLower(budget.fixedMin)} Fixed',
              ),
              _BudgetLegendChip(
                color: colors.semanticFlexible,
                label: '${formatDurationLower(budget.flexibleMin)} Flexible',
              ),
              _BudgetLegendChip(
                color: colors.surfaceSecondary,
                label: '${formatDurationLower(budget.availableMin)} Available',
              ),
            ],
          ),
          if (priorityCardsWidget != null &&
              (revampSnapshot?.visibleCards.isNotEmpty ?? false)) ...[
            const SizedBox(height: PlanBPrimitives.spacing4),
            priorityCardsWidget!,
          ] else if (priorityCardsWidget == null &&
              snapshot != null &&
              snapshot!.isOverBudget &&
              onOpenTaskDetail != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing4),
            HomeOverBudgetBanner(
              snapshot: snapshot!,
              onTaskTap: onOpenTaskDetail!,
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentedBudgetBar extends StatelessWidget {
  const _SegmentedBudgetBar({required this.budget, required this.totalDenom});

  final DayBudget budget;
  final int totalDenom;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final denom = math.max(1, totalDenom);
    final segments = <(int, Color)>[
      if (budget.fixedMin > 0) (budget.fixedMin, colors.semanticFixed),
      if (budget.flexibleMin > 0) (budget.flexibleMin, colors.semanticFlexible),
      if (budget.availableMin > 0)
        (budget.availableMin, colors.surfaceSecondary),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
      child: SizedBox(
        height: PlanBPrimitives.size8,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (segments.isEmpty)
              Expanded(child: ColoredBox(color: colors.surfaceSecondary))
            else
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(width: PlanBPrimitives.border4),
                Expanded(
                  flex: math.max(1, ((segments[i].$1 * 1000) / denom).round()),
                  child: ColoredBox(color: segments[i].$2),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _BudgetLegendChip extends StatelessWidget {
  const _BudgetLegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: PlanBPrimitives.size2,
          height: PlanBPrimitives.size2,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Text(
          label,
          style: PlanBTypography.captionsSmBold.copyWith(
            color: colors.textDefault,
          ),
        ),
      ],
    );
  }
}

/// Interactive "Planned today" donut + per-label duration legend card matching
/// Figma `PlanB/Tablet-Home` (`2184:75233`) & `PlanB/Desktop-Home`.
class HomeResponsivePlannedCard extends StatelessWidget {
  const HomeResponsivePlannedCard({
    required this.snapshot,
    required this.selection,
    required this.onCenterTap,
    super.key,
  });

  final HomeDaySnapshot snapshot;
  final HomeDonutSelection selection;
  final VoidCallback onCenterTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final activeSelection = snapshot.normalizeSelection(selection);
    final centerData = snapshot.donutCenterData(activeSelection);
    final allTasks = <DayTask>[
      ...snapshot.timedTasks,
      ...snapshot.untimedTasks,
    ];
    final labelTotals = _computeLabelTotals(allTasks);
    final taskCountLabel = allTasks.length == 1
        ? '1 task'
        : '${allTasks.length} tasks';
    final headlineText = formatDurationLower(centerData.durationMin);
    final captionText = centerData.title.toLowerCase();

    return PlanBResponsiveCard(
      key: const Key('home_responsive_planned_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Planned today',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              Text(
                taskCountLabel,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 290;
              final donut = Semantics(
                button: true,
                label: '$headlineText $captionText. Tap to cycle summary.',
                child: InkWell(
                  onTap: onCenterTap,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 148,
                    height: 148,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(148, 148),
                          painter: _CompactDonutPainter(
                            labelTotals: labelTotals,
                            availableMin: snapshot.budget.availableMin,
                            budgetMin: snapshot.budget.budgetMin,
                            brightness: theme.brightness,
                            trackColor: colors.surfaceSecondary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(
                            PlanBPrimitives.spacing5,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                headlineText,
                                style: PlanBTypography.displayBold.copyWith(
                                  color: colors.textDefault,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                captionText,
                                style: PlanBTypography.captionsSmRegular
                                    .copyWith(color: colors.textSecondary),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              final legend = labelTotals.isEmpty
                  ? Text(
                      'No tasks planned yet. All 24h are available.',
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (
                          var i = 0;
                          i < math.min(labelTotals.length, 7);
                          i++
                        ) ...[
                          if (i > 0)
                            const SizedBox(height: PlanBPrimitives.spacing2),
                          Row(
                            children: [
                              Container(
                                width: PlanBPrimitives.size2,
                                height: PlanBPrimitives.size2,
                                decoration: BoxDecoration(
                                  color: LabelColour.resolveOrNoLabel(
                                    labelTotals[i].colourKey,
                                    theme.brightness,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    PlanBPrimitives.border5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: PlanBPrimitives.spacing2),
                              Expanded(
                                child: Text(
                                  labelTotals[i].name,
                                  style: PlanBTypography.captionsMedium
                                      .copyWith(color: colors.textDefault),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: PlanBPrimitives.spacing2),
                              Text(
                                formatDurationLower(labelTotals[i].minutes),
                                style: PlanBTypography.captionsRegular.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    );

              if (stack) {
                return Column(
                  children: [
                    Center(child: donut),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    legend,
                  ],
                );
              }

              return Row(
                children: [
                  donut,
                  const SizedBox(width: PlanBPrimitives.spacing5),
                  Expanded(child: legend),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LabelTotalEntry {
  const _LabelTotalEntry({
    required this.name,
    required this.colourKey,
    required this.minutes,
  });

  final String name;
  final String? colourKey;
  final int minutes;
}

List<_LabelTotalEntry> _computeLabelTotals(List<DayTask> tasks) {
  final map = <String, _LabelTotalEntry>{};
  for (final task in tasks) {
    final key = task.label?.id ?? '__none__';
    final existing = map[key];
    map[key] = _LabelTotalEntry(
      name: task.label?.name ?? 'No label',
      colourKey: task.label?.colourKey,
      minutes: (existing?.minutes ?? 0) + task.durationMin,
    );
  }
  final list = map.values.toList(growable: false)
    ..sort((a, b) => b.minutes.compareTo(a.minutes));
  return list;
}

class _CompactDonutPainter extends CustomPainter {
  const _CompactDonutPainter({
    required this.labelTotals,
    required this.availableMin,
    required this.budgetMin,
    required this.brightness,
    required this.trackColor,
  });

  final List<_LabelTotalEntry> labelTotals;
  final int availableMin;
  final int budgetMin;
  final Brightness brightness;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (math.min(size.width, size.height) - strokeWidth) / 2,
    );
    final basePaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, basePaint);

    final totalPlanned = labelTotals.fold<int>(0, (sum, e) => sum + e.minutes);
    final denom = math.max(budgetMin, totalPlanned + availableMin);
    if (denom <= 0 || labelTotals.isEmpty) return;

    var startAngle = -math.pi / 2;
    const gapAngle = 0.03;
    for (final entry in labelTotals) {
      final sweep = (entry.minutes / denom) * math.pi * 2;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..color = LabelColour.resolveOrNoLabel(entry.colourKey, brightness)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startAngle + gapAngle / 2,
        math.max(0.02, sweep - gapAngle),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CompactDonutPainter oldDelegate) {
    return oldDelegate.labelTotals != labelTotals ||
        oldDelegate.availableMin != availableMin ||
        oldDelegate.brightness != brightness ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Tablet "Up next" card matching Figma `PlanB/Tablet-Home` (`2184:75281`).
class HomeResponsiveUpNextCard extends StatelessWidget {
  const HomeResponsiveUpNextCard({
    required this.snapshot,
    required this.nowMinuteOfDay,
    required this.onOpenTaskDetail,
    required this.onCreateTask,
    super.key,
  });

  final HomeDaySnapshot snapshot;
  final int nowMinuteOfDay;
  final ValueChanged<DayTask> onOpenTaskDetail;
  final VoidCallback onCreateTask;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final upcoming = snapshot.timedTasks
        .where((task) => (task.endMinute ?? 0) > nowMinuteOfDay)
        .toList(growable: false);
    final allTasks = <DayTask>[
      ...snapshot.timedTasks,
      ...snapshot.untimedTasks,
    ];
    final visibleTasks = (upcoming.isNotEmpty ? upcoming : allTasks)
        .take(3)
        .toList(growable: false);

    return PlanBResponsiveCard(
      key: const Key('home_responsive_up_next_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Up next',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              Text(
                formatMinuteOfDay(nowMinuteOfDay),
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          if (visibleTasks.isEmpty)
            InkWell(
              onTap: onCreateTask,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
              child: Container(
                padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                decoration: BoxDecoration(
                  color: theme.isDark
                      ? colors.surfaceDefault
                      : colors.surfaceTertiaryLight2,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
                ),
                child: Text(
                  'No upcoming tasks today. Tap to add one.',
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            for (var i = 0; i < visibleTasks.length; i++) ...[
              if (i > 0) const SizedBox(height: PlanBPrimitives.spacing2),
              _UpNextTaskRow(
                task: visibleTasks[i],
                onTap: () => onOpenTaskDetail(visibleTasks[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _UpNextTaskRow extends StatelessWidget {
  const _UpNextTaskRow({required this.task, required this.onTap});

  final DayTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final accent = LabelColour.resolveOrNoLabel(
      task.label?.colourKey,
      theme.brightness,
    );
    final timeRange = formatTaskTimeRange(task);
    final duration = formatDurationLower(task.durationMin);
    final subtitle = timeRange == null
        ? 'Anytime \u00B7 $duration'
        : '$timeRange \u00B7 $duration';

    return Material(
      color: theme.isDark
          ? colors.surfaceDefault
          : colors.surfaceTertiaryLight2,
      borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing3,
            ),
            child: Row(
              children: [
                Container(
                  width: PlanBPrimitives.spacing1,
                  height: PlanBPrimitives.size12,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border100,
                    ),
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        task.title,
                        style: PlanBTypography.bodySemiBold.copyWith(
                          color: colors.textDefault,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: PlanBPrimitives.border2),
                      Text(
                        subtitle,
                        style: PlanBTypography.captionsSmRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
                _KindPillBadge(kind: task.kind),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KindPillBadge extends StatelessWidget {
  const _KindPillBadge({required this.kind});

  final TaskKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing1,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            kind == TaskKind.fixed
                ? Icons.lock_outline_rounded
                : Icons.swap_horiz_rounded,
            size: PlanBPrimitives.size4,
            color: colors.textDefault,
          ),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Text(
            kind.label,
            style: PlanBTypography.captionsSmBold.copyWith(
              color: colors.textDefault,
            ),
          ),
        ],
      ),
    );
  }
}

/// Embedded today Calendar day grid card paired beside Home on Tablet & Desktop
/// matching Figma `PlanB/Tablet-Home` & `PlanB/Desktop-Home`.
class HomeResponsiveDayGridCard extends StatefulWidget {
  const HomeResponsiveDayGridCard({
    required this.snapshot,
    required this.nowMinuteOfDay,
    required this.onEmptyHourTap,
    required this.onTaskTap,
    super.key,
    this.viewportHeight = 600,
  });

  final HomeDaySnapshot snapshot;
  final int nowMinuteOfDay;
  final ValueChanged<int> onEmptyHourTap;
  final ValueChanged<DayTask> onTaskTap;
  final double viewportHeight;

  @override
  State<HomeResponsiveDayGridCard> createState() =>
      _HomeResponsiveDayGridCardState();
}

class _HomeResponsiveDayGridCardState extends State<HomeResponsiveDayGridCard> {
  late final ScrollController _gridController;

  @override
  void initState() {
    super.initState();
    final initialMinute = (widget.nowMinuteOfDay - 180).clamp(
      0,
      minutesPerDay - 360,
    );
    _gridController = ScrollController(
      initialScrollOffset:
          (initialMinute / minutesPerHour) * CalendarHourGrid.defaultHourHeight,
    );
  }

  @override
  void dispose() {
    _gridController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = computeCalendarGridBlocks(
      timedTasks: widget.snapshot.timedTasks,
      countsTomorrow: widget.snapshot.countsTomorrow,
    );

    return PlanBResponsiveCard(
      key: const Key('home_responsive_day_grid_card'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.snapshot.hasUntimedTasks)
            CalendarAnytimeStrip(
              tasks: widget.snapshot.untimedTasks,
              untimedTotalMin: widget.snapshot.budget.untimedMin,
              onTaskTap: widget.onTaskTap,
            ),
          SizedBox(
            height: widget.viewportHeight,
            child: SingleChildScrollView(
              controller: _gridController,
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing3,
              ),
              child: CalendarHourGrid(
                blocks: blocks,
                nowMinuteOfDay: widget.nowMinuteOfDay,
                onEmptyHourTap: widget.onEmptyHourTap,
                onTaskTap: widget.onTaskTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Companion live Todos card rendered in Desktop Home's right pane matching
/// Figma `PlanB/Desktop-Home` (`2185:75341`).
class HomeResponsiveTodosCard extends ConsumerStatefulWidget {
  const HomeResponsiveTodosCard({
    required this.today,
    required this.onOpenTodosTab,
    super.key,
  });

  final DateTime today;
  final VoidCallback onOpenTodosTab;

  @override
  ConsumerState<HomeResponsiveTodosCard> createState() =>
      _HomeResponsiveTodosCardState();
}

class _HomeResponsiveTodosCardState
    extends ConsumerState<HomeResponsiveTodosCard> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final created = await ref
        .read(todoActionsControllerProvider.notifier)
        .addTodo(title: text, date: widget.today);
    if (mounted && created != null) {
      _controller.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final snapshot = ref.watch(todoListSnapshotProvider).asData?.value;

    final overdueItems = <TodoModel>[];
    final todayItems = <TodoModel>[];
    if (snapshot != null) {
      for (final group in snapshot.groups) {
        if (group.isOverdue) {
          overdueItems.addAll(group.todos.where((t) => !t.isDone));
        } else if (group.isToday) {
          todayItems.addAll(group.todos);
        }
      }
    }
    final todayDone = todayItems.where((t) => t.isDone).length;
    final headerSummary = todayItems.isEmpty
        ? 'Today'
        : 'Today \u00B7 $todayDone of ${todayItems.length} done';

    return PlanBResponsiveCard(
      key: const Key('home_responsive_todos_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onOpenTodosTab,
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
                  child: Text(
                    'Todos',
                    style: PlanBTypography.bodyBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
              ),
              Text(
                headerSummary,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          if (overdueItems.isNotEmpty) ...[
            Text(
              'OVERDUE \u00B7 ${overdueItems.length}',
              style: PlanBTypography.captionsSmBold.copyWith(
                color: colors.colorsError,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            for (final todo in overdueItems.take(3))
              _CompactTodoRow(
                todo: todo,
                isOverdue: true,
                onToggle: () => unawaited(
                  ref
                      .read(todoActionsControllerProvider.notifier)
                      .toggleTodo(todo),
                ),
              ),
            const SizedBox(height: PlanBPrimitives.spacing3),
          ],
          if (todayItems.isNotEmpty) ...[
            Text(
              'TODAY',
              style: PlanBTypography.captionsSmBold.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            for (final todo in todayItems.take(5))
              _CompactTodoRow(
                todo: todo,
                isOverdue: false,
                onToggle: () => unawaited(
                  ref
                      .read(todoActionsControllerProvider.notifier)
                      .toggleTodo(todo),
                ),
              ),
          ] else if (overdueItems.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing2,
              ),
              child: Text(
                'No todos for today yet.',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing1,
            ),
            decoration: BoxDecoration(
              color: theme.isDark
                  ? colors.surfaceDefault
                  : colors.surfaceTertiaryLight2,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.add_rounded,
                  size: PlanBPrimitives.size8,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
                Expanded(
                  child: TextField(
                    key: const Key('home_quick_todo_input'),
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => unawaited(_submit()),
                    style: PlanBTypography.captionsRegular.copyWith(
                      color: colors.textDefault,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Add a todo',
                      hintStyle: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing2,
                    vertical: PlanBPrimitives.spacing1,
                  ),
                  decoration: BoxDecoration(
                    color: planBResponsiveCardSurface(theme),
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border100,
                    ),
                    border: Border.all(color: colors.borderInvert),
                  ),
                  child: Text(
                    'Today',
                    style: PlanBTypography.captionsSmBold.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactTodoRow extends StatelessWidget {
  const _CompactTodoRow({
    required this.todo,
    required this.isOverdue,
    required this.onToggle,
  });

  final TodoModel todo;
  final bool isOverdue;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final done = todo.isDone;
    return Semantics(
      checked: done,
      label: todo.title,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: PlanBPrimitives.spacing1,
            ),
            child: Row(
              children: [
                Container(
                  width: PlanBPrimitives.size9,
                  height: PlanBPrimitives.size9,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? colors.surfaceBrand : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border7,
                    ),
                    border: Border.all(
                      color: done
                          ? colors.surfaceBrand
                          : isOverdue
                          ? colors.colorsError
                          : colors.borderInvert,
                      width: PlanBPrimitives.border3,
                    ),
                  ),
                  child: done
                      ? Icon(
                          Icons.check_rounded,
                          size: PlanBPrimitives.size6,
                          color: colors.textOnBrand,
                        )
                      : null,
                ),
                const SizedBox(width: PlanBPrimitives.spacing3),
                Expanded(
                  child: Text(
                    todo.title,
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: done ? colors.textSecondary : colors.textDefault,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isOverdue) ...[
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing2,
                      vertical: PlanBPrimitives.border4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.colorsErrorLight,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                    ),
                    child: Text(
                      formatShortDateLabel(todo.date),
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: colors.colorsError,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Formats short weekday + day + month like `"Mon, 8 Dec"`.
String formatShortDateLabel(DateTime date) {
  const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} '
      '${months[date.month - 1]}';
}
