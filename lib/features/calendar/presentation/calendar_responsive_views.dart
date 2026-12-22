import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/completion.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/domain/calendar_week_snapshot.dart';
import 'package:planb/features/calendar/presentation/calendar_hour_grid.dart';
import 'package:planb/features/home/presentation/home_responsive_views.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// 7-day Mon–Sun horizontal card strip matching Figma `PlanB/Tablet-Calendar`
/// (`2184:75381`).
class CalendarTabletWeekStrip extends StatelessWidget {
  const CalendarTabletWeekStrip({
    required this.week,
    required this.selectedDate,
    required this.today,
    required this.onSelectDate,
    super.key,
  });

  final CalendarWeekSnapshot week;
  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<DateTime> onSelectDate;

  static const _shortWeekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    return Row(
      key: const Key('calendar_tablet_week_strip'),
      children: [
        for (var i = 0; i < week.days.length; i++) ...[
          if (i > 0) const SizedBox(width: PlanBPrimitives.spacing2),
          Expanded(
            child: _WeekStripDayCard(
              weekdayLabel: _shortWeekdays[week.days[i].date.weekday - 1],
              dayNumber: week.days[i].date.day,
              dotColourKeys: week.days[i].dotColourKeys,
              isSelected: isSameCalendarDate(week.days[i].date, selectedDate),
              isToday: isSameCalendarDate(week.days[i].date, today),
              onTap: () => onSelectDate(week.days[i].date),
              cardSurface: planBResponsiveCardSurface(theme),
              cardBorder: planBResponsiveCardBorder(theme),
              brandColor: colors.surfaceBrand,
              onBrandColor: colors.textOnBrand,
              textColor: colors.textDefault,
              secondaryTextColor: colors.textSecondary,
              brightness: theme.brightness,
            ),
          ),
        ],
      ],
    );
  }
}

class _WeekStripDayCard extends StatelessWidget {
  const _WeekStripDayCard({
    required this.weekdayLabel,
    required this.dayNumber,
    required this.dotColourKeys,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
    required this.cardSurface,
    required this.cardBorder,
    required this.brandColor,
    required this.onBrandColor,
    required this.textColor,
    required this.secondaryTextColor,
    required this.brightness,
  });

  final String weekdayLabel;
  final int dayNumber;
  final List<String?> dotColourKeys;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;
  final Color cardSurface;
  final Color cardBorder;
  final Color brandColor;
  final Color onBrandColor;
  final Color textColor;
  final Color secondaryTextColor;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final bg = isSelected ? brandColor : cardSurface;
    final borderColor = isSelected
        ? brandColor
        : isToday
        ? brandColor
        : cardBorder;
    final dayFg = isSelected ? onBrandColor : textColor;
    final weekdayFg = isSelected
        ? onBrandColor.withValues(alpha: 0.85)
        : secondaryTextColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$weekdayLabel $dayNumber',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          side: BorderSide(
            color: borderColor,
            width: isToday && !isSelected
                ? PlanBPrimitives.border3
                : PlanBPrimitives.border2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: PlanBPrimitives.spacing3,
              horizontal: PlanBPrimitives.spacing1,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  weekdayLabel,
                  style: PlanBTypography.captionsSmMedium.copyWith(
                    color: weekdayFg,
                  ),
                  maxLines: 1,
                ),
                const SizedBox(height: PlanBPrimitives.spacing1),
                Text(
                  '$dayNumber',
                  style: PlanBTypography.displayBold.copyWith(color: dayFg),
                  maxLines: 1,
                ),
                const SizedBox(height: PlanBPrimitives.spacing1),
                SizedBox(
                  height: PlanBPrimitives.border7,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < dotColourKeys.length; i++) ...[
                        if (i > 0)
                          const SizedBox(width: PlanBPrimitives.spacing1),
                        Container(
                          width: PlanBPrimitives.border7,
                          height: PlanBPrimitives.border7,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? onBrandColor
                                : LabelColour.resolveOrNoLabel(
                                    dotColourKeys[i],
                                    brightness,
                                  ),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected-day agenda list card paired beside the 24h hour grid on Tablet &
/// Desktop Day view, matching Figma `PlanB/Tablet-Calendar` (`2184:75557`).
class CalendarDayAgendaCard extends StatelessWidget {
  const CalendarDayAgendaCard({
    required this.snapshot,
    required this.nowLocalWallClock,
    required this.onTaskTap,
    required this.onCreateTask,
    super.key,
  });

  final CalendarDaySnapshot snapshot;
  final DateTime nowLocalWallClock;
  final ValueChanged<DayTask> onTaskTap;
  final VoidCallback onCreateTask;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final tasks = <DayTask>[
      ...snapshot.daySnapshot.timedTasks,
      ...snapshot.daySnapshot.untimedTasks,
    ];
    final taskCountLabel = tasks.length == 1
        ? '1 task'
        : '${tasks.length} tasks';
    final nextWeekday = formatShortDateLabel(addDays(snapshot.date, 1))
        .split(',')
        .first;

    return PlanBResponsiveCard(
      key: const Key('calendar_day_agenda_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  formatShortDateLabel(snapshot.date),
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
          const SizedBox(height: PlanBPrimitives.spacing3),
          if (tasks.isEmpty)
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
                  'No tasks planned for this day. Tap + New Task to plan.',
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            for (var i = 0; i < tasks.length; i++) ...[
              if (i > 0) const SizedBox(height: PlanBPrimitives.spacing2),
              _AgendaTaskRow(
                task: tasks[i],
                isCompleted: isTaskCompleted(tasks[i], nowLocalWallClock),
                onTap: () => onTaskTap(tasks[i]),
              ),
            ],
          if (snapshot.countsTomorrow.isNotEmpty) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            for (final evening in snapshot.countsTomorrow)
              Padding(
                padding: const EdgeInsets.only(top: PlanBPrimitives.spacing1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: PlanBPrimitives.size7,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Expanded(
                      child: Text(
                        '${evening.title} from '
                        '${formatMinuteOfDay(evening.startMinute ?? 0)} '
                        'counts toward $nextWeekday',
                        style: PlanBTypography.captionsSmRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _AgendaTaskRow extends StatelessWidget {
  const _AgendaTaskRow({
    required this.task,
    required this.isCompleted,
    required this.onTap,
  });

  final DayTask task;
  final bool isCompleted;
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
                          color: isCompleted
                              ? colors.textSecondary
                              : colors.textDefault,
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
                if (isCompleted)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: PlanBPrimitives.size6,
                        color: colors.sectionTodo,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing1),
                      Text(
                        'Completed',
                        style: PlanBTypography.captionsSmBold.copyWith(
                          color: colors.sectionTodo,
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing2,
                      vertical: PlanBPrimitives.spacing1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          task.kind == TaskKind.fixed
                              ? Icons.lock_outline_rounded
                              : Icons.swap_horiz_rounded,
                          size: PlanBPrimitives.size4,
                          color: colors.textDefault,
                        ),
                        const SizedBox(width: PlanBPrimitives.spacing1),
                        Text(
                          task.kind.label,
                          style: PlanBTypography.captionsSmBold.copyWith(
                            color: colors.textDefault,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 7-column Mon–Sun 24-hour week grid for Desktop Calendar (`> 1024 px`),
/// matching Figma `PlanB/Desktop-CalendarWeek` (`2185:75481`).
class CalendarDesktopWeekGrid extends StatelessWidget {
  const CalendarDesktopWeekGrid({
    required this.week,
    required this.selectedDate,
    required this.today,
    required this.nowMinuteOfDay,
    required this.nowLocalWallClock,
    required this.scrollController,
    required this.onSelectDate,
    required this.onEmptyHourTap,
    required this.onTaskTap,
    super.key,
  });

  final CalendarWeekSnapshot week;
  final DateTime selectedDate;
  final DateTime today;
  final int nowMinuteOfDay;
  final DateTime nowLocalWallClock;
  final ScrollController scrollController;
  final ValueChanged<DateTime> onSelectDate;
  final void Function(DateTime date, int hour) onEmptyHourTap;
  final ValueChanged<DayTask> onTaskTap;

  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const double _hourHeight = CalendarHourGrid.defaultHourHeight;
  static const double _gutterWidth = 56;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    return PlanBResponsiveCard(
      key: const Key('calendar_desktop_week_grid'),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // Sticky Mon..Sun header row.
          Container(
            padding: const EdgeInsets.symmetric(
              vertical: PlanBPrimitives.spacing3,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.borderDefault)),
            ),
            child: Row(
              children: [
                const SizedBox(width: _gutterWidth),
                for (final col in week.days)
                  Expanded(
                    child: _WeekColumnHeader(
                      weekday: _weekdays[col.date.weekday - 1],
                      day: col.date.day,
                      isToday: isSameCalendarDate(col.date, today),
                      isSelected: isSameCalendarDate(col.date, selectedDate),
                      onTap: () => onSelectDate(col.date),
                    ),
                  ),
              ],
            ),
          ),
          // Scrollable 24h grid across 7 day columns.
          Expanded(
            child: SingleChildScrollView(
              key: const PageStorageKey<String>('calendar_tab_scroll'),
              controller: scrollController,
              child: SizedBox(
                height: 24 * _hourHeight + PlanBPrimitives.spacing5,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left time gutter.
                    SizedBox(
                      width: _gutterWidth,
                      child: Stack(
                        children: [
                          for (var hour = 0; hour < 24; hour++)
                            Positioned(
                              top: hour * _hourHeight + 4,
                              left: 0,
                              right: PlanBPrimitives.spacing2,
                              child: Text(
                                formatMinuteOfDay(hour * minutesPerHour),
                                textAlign: TextAlign.right,
                                style: PlanBTypography.captionsSmMedium
                                    .copyWith(color: colors.textSecondary),
                                maxLines: 1,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // 7 day columns.
                    for (final col in week.days)
                      Expanded(
                        child: _WeekDayColumnTrack(
                          column: col,
                          isToday: isSameCalendarDate(col.date, today),
                          nowMinuteOfDay: nowMinuteOfDay,
                          nowLocalWallClock: nowLocalWallClock,
                          hourHeight: _hourHeight,
                          onEmptyHourTap: (hour) =>
                              onEmptyHourTap(col.date, hour),
                          onTaskTap: onTaskTap,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekColumnHeader extends StatelessWidget {
  const _WeekColumnHeader({
    required this.weekday,
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final String weekday;
  final int day;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final highlighted = isToday || isSelected;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$weekday $day',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: PlanBPrimitives.spacing1,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                weekday,
                style: PlanBTypography.captionsSmMedium.copyWith(
                  color: highlighted ? colors.textBrand : colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing1),
              Container(
                width: PlanBPrimitives.size11,
                height: PlanBPrimitives.size11,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.surfaceBrand
                      : isToday
                      ? colors.surfaceBrandTint
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$day',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: isSelected
                        ? colors.textOnBrand
                        : isToday
                        ? colors.textBrand
                        : colors.textDefault,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekDayColumnTrack extends StatelessWidget {
  const _WeekDayColumnTrack({
    required this.column,
    required this.isToday,
    required this.nowMinuteOfDay,
    required this.nowLocalWallClock,
    required this.hourHeight,
    required this.onEmptyHourTap,
    required this.onTaskTap,
  });

  final CalendarWeekDayColumn column;
  final bool isToday;
  final int nowMinuteOfDay;
  final DateTime nowLocalWallClock;
  final double hourHeight;
  final ValueChanged<int> onEmptyHourTap;
  final ValueChanged<DayTask> onTaskTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final blocks = column.snapshot.gridBlocks;

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.borderDefault)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth = math.max<double>(0, constraints.maxWidth - 6);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var hour = 0; hour < 24; hour++)
                Positioned(
                  top: hour * hourHeight,
                  left: 0,
                  right: 0,
                  height: hourHeight,
                  child: InkWell(
                    onTap: () => onEmptyHourTap(hour),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Divider(
                        height: PlanBPrimitives.border2,
                        thickness: PlanBPrimitives.border2,
                        color: colors.borderDefault,
                      ),
                    ),
                  ),
                ),
              for (final block in blocks)
                _buildBlock(theme: theme, block: block, trackWidth: trackWidth),
              if (isToday)
                Positioned(
                  top: (nowMinuteOfDay / minutesPerHour) * hourHeight - 3,
                  left: -3,
                  right: 0,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: PlanBPrimitives.size1,
                          height: PlanBPrimitives.size1,
                          decoration: BoxDecoration(
                            color: colors.colorsError,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: PlanBPrimitives.border4,
                            color: colors.colorsError,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBlock({
    required PlanBTheme theme,
    required CalendarGridBlock block,
    required double trackWidth,
  }) {
    final colors = theme.colors;
    final task = block.task;
    final labelColour = LabelColour.fromKey(task.label?.colourKey);
    final fillColor = LabelColour.resolveOrNoLabel(
      task.label?.colourKey,
      theme.brightness,
    );
    final fgColor = labelColour != null
        ? labelColour.foregroundOn(theme.brightness)
        : colors.textDefault;
    final completed =
        !block.isCountsTomorrow && isTaskCompleted(task, nowLocalWallClock);

    const gap = 2.0;
    final colWidth =
        (trackWidth - gap * (block.columnCount - 1)) / block.columnCount;
    final left = 3 + block.columnIndex * (colWidth + gap);
    final width = math.max<double>(
      20,
      colWidth * block.columnSpan + gap * (block.columnSpan - 1),
    );
    final top = (block.startMinute / minutesPerHour) * hourHeight + 1;
    final height = math.max<double>(
      28,
      (block.spanMinutes / minutesPerHour) * hourHeight - 2,
    );
    final timeRange = formatTaskTimeRange(task) ?? '';

    return Positioned(
      top: top,
      left: left,
      width: width,
      height: height,
      child: Opacity(
        opacity: block.isCountsTomorrow
            ? 0.42
            : completed
            ? 0.62
            : 1,
        child: Material(
          color: fillColor,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onTaskTap(task),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing2,
                vertical: PlanBPrimitives.spacing1,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    task.title,
                    style: PlanBTypography.captionsSmBold.copyWith(
                      color: fgColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (height >= 42 && timeRange.isNotEmpty)
                    Text(
                      timeRange,
                      style: PlanBTypography.captionsSmRegular.copyWith(
                        color: fgColor.withValues(alpha: 0.9),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive 7-column Mon–Sun month grid for Desktop Calendar Month view.
class CalendarDesktopMonthGrid extends StatelessWidget {
  const CalendarDesktopMonthGrid({
    required this.selectedDate,
    required this.today,
    required this.onSelectDate,
    this.weekStart = WeekStart.monday,
    super.key,
  });

  /// First column of the grid (Settings › Week starts on).
  final WeekStart weekStart;

  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<DateTime> onSelectDate;

  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final firstOfMonth = DateTime.utc(selectedDate.year, selectedDate.month);
    final gridStart = calendarWeekStart(firstOfMonth, weekStart);
    final cells = List<DateTime>.generate(42, (i) => addDays(gridStart, i));

    return PlanBResponsiveCard(
      key: const Key('calendar_desktop_month_grid'),
      child: Column(
        children: [
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      bottom: PlanBPrimitives.spacing3,
                    ),
                    child: Text(
                      _weekdays[cells[col].weekday - 1],
                      textAlign: TextAlign.center,
                      style: PlanBTypography.captionsSmBold.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (var weekRow = 0; weekRow < 6; weekRow++)
            Expanded(
              child: Row(
                children: [
                  for (var dayCol = 0; dayCol < 7; dayCol++) ...[
                    Expanded(
                      child: _MonthDayCell(
                        date: cells[weekRow * 7 + dayCol],
                        inMonth:
                            cells[weekRow * 7 + dayCol].month ==
                            selectedDate.month,
                        isSelected: isSameCalendarDate(
                          cells[weekRow * 7 + dayCol],
                          selectedDate,
                        ),
                        isToday: isSameCalendarDate(
                          cells[weekRow * 7 + dayCol],
                          today,
                        ),
                        onTap: () => onSelectDate(cells[weekRow * 7 + dayCol]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthDayCell extends StatelessWidget {
  const _MonthDayCell({
    required this.date,
    required this.inMonth,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime date;
  final bool inMonth;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
      child: Container(
        margin: const EdgeInsets.all(PlanBPrimitives.border4),
        padding: const EdgeInsets.all(PlanBPrimitives.spacing2),
        decoration: BoxDecoration(
          color: isSelected ? colors.surfaceBrandTint : Colors.transparent,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          border: Border.all(
            color: isSelected || isToday
                ? colors.surfaceBrand
                : colors.borderDefault,
          ),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            '${date.day}',
            style: PlanBTypography.bodySemiBold.copyWith(
              color: isSelected || isToday
                  ? colors.textBrand
                  : inMonth
                  ? colors.textDefault
                  : colors.textSecondary.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
