import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/router/app_shortcuts_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/domain/calendar_week_snapshot.dart';
import 'package:planb/features/calendar/presentation/calendar_anytime_strip.dart';
import 'package:planb/features/calendar/presentation/calendar_date_strip.dart';
import 'package:planb/features/calendar/presentation/calendar_hour_grid.dart';
import 'package:planb/features/calendar/presentation/calendar_month_header.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_responsive_views.dart';
import 'package:planb/features/home/presentation/home_mini_timeline.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';

/// Calendar tab (`/calendar` and `/calendar/:date`): blue section header,
/// month switcher, horizontally scrolling date strip, 24h mini timeline,
/// Anytime strip for untimed tasks, and 24-hour vertical grid with red now
/// line.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialDateParam});

  /// Optional ISO date (`YYYY-MM-DD`) parsed from `/calendar/:date`.
  final String? initialDateParam;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  ScrollController? _gridScrollController;
  String? _scrolledForIsoDate;
  DateTime? _localSelectedDate;
  CalendarDesktopViewMode _desktopViewMode = CalendarDesktopViewMode.week;

  DateTime _resolveSelectedDate(DateTime today) {
    final paramDate = parseIsoDateOrNull(widget.initialDateParam);
    if (paramDate != null) return paramDate;
    return _localSelectedDate ?? today;
  }

  void _selectDate(DateTime nextDate) {
    final normalized = dateOnly(nextDate);
    final nextIso = formatIsoDate(normalized);
    setState(() {
      _localSelectedDate = normalized;
    });
    ref.read(activeCalendarDateProvider.notifier).dateIso = nextIso;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/calendar/$nextIso');
    }
  }

  ScrollController _ensureScrollController(
    String isoDate,
    CalendarDaySnapshot? snapshot,
    bool isToday,
    int nowMinuteOfDay,
  ) {
    final targetMinute =
        snapshot?.initialScrollMinute(
          isToday: isToday,
          nowMinuteOfDay: nowMinuteOfDay,
        ) ??
        (isToday ? (nowMinuteOfDay - 120).clamp(0, minutesPerDay - 180) : 420);
    final targetOffset =
        (targetMinute / minutesPerHour) * CalendarHourGrid.defaultHourHeight;

    final controller = _gridScrollController;
    if (controller == null) {
      _scrolledForIsoDate = isoDate;
      _gridScrollController = ScrollController(
        initialScrollOffset: targetOffset,
      );
      return _gridScrollController!;
    }

    if (_scrolledForIsoDate != isoDate) {
      _scrolledForIsoDate = isoDate;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        final pos = controller.position;
        if (!pos.hasViewportDimension || !pos.hasContentDimensions) return;
        final clamped = targetOffset.clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        controller.jumpTo(clamped);
      });
    }
    return controller;
  }

  @override
  void dispose() {
    _gridScrollController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final initials = _resolveInitials(
      profile?.displayName,
      authUser?.displayName,
      authUser?.email,
    );

    final clockSnapshot = ref.watch(homeClockProvider);
    final today = clockSnapshot.date;
    final nowMinute = clockSnapshot.minuteOfDay;
    final nowWallClock = wallClockDateTime(today, nowMinute);
    final selectedDate = _resolveSelectedDate(today);
    final isoDate = formatIsoDate(selectedDate);
    final isToday = isSameCalendarDate(selectedDate, today);
    final windowClass = context.planBWindowClass;

    final snapshotAsync = ref.watch(calendarDaySnapshotProvider(isoDate));
    final snapshot = snapshotAsync.asData?.value;
    final scrollController = _ensureScrollController(
      isoDate,
      snapshot,
      isToday,
      nowMinute,
    );

    if (windowClass != PlanBWindowClass.phone) {
      final weekStart = ref.watch(
        currentNudgeSettingsProvider.select((s) => s.weekStart),
      );
      final firstDay = calendarWeekStart(selectedDate, weekStart);
      final firstDayIso = formatIsoDate(firstDay);
      final weekAsync = ref.watch(calendarWeekSnapshotProvider(firstDayIso));
      return _buildWideCalendar(
        context: context,
        isDesktop: windowClass == PlanBWindowClass.desktop,
        today: today,
        selectedDate: selectedDate,
        isoDate: isoDate,
        firstDay: firstDay,
        firstDayIso: firstDayIso,
        isToday: isToday,
        nowMinute: nowMinute,
        nowWallClock: nowWallClock,
        daySnapshotAsync: snapshotAsync,
        weekSnapshotAsync: weekAsync,
        scrollController: scrollController,
      );
    }

    return ColoredBox(
      color: colors.surfaceDefault,
      child: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Calendar',
            tone: PlanBTitleBarTone.blue,
            showBackButton: false,
            avatarInitials: initials,
            trailingAction: _HeaderNewTaskButton(
              onPressed: () => _openCreateTask(context, selectedDate),
            ),
            onAvatarTap: () => unawaited(context.push('/settings')),
          ),
          // Pinned calendar controls: month header, date strip, mini 24h bar,
          // and optional Anytime strip.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: PlanBPrimitives.spacing1),
                  CalendarMonthHeader(
                    selectedDate: selectedDate,
                    isViewingToday: isToday,
                    onPreviousMonth: () =>
                        _selectDate(shiftMonthClampingDay(selectedDate, -1)),
                    onNextMonth: () =>
                        _selectDate(shiftMonthClampingDay(selectedDate, 1)),
                    onJumpToToday: () => _selectDate(today),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  CalendarDateStrip(
                    selectedDate: selectedDate,
                    today: today,
                    onSelectDate: _selectDate,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      PlanBPrimitives.spacing5,
                      PlanBPrimitives.spacing4,
                      PlanBPrimitives.spacing5,
                      PlanBPrimitives.spacing3,
                    ),
                    child: HomeMiniTimeline(
                      segments: snapshot?.timelineSegments ?? const [],
                      nowMinuteOfDay: isToday ? nowMinute : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (snapshot != null && snapshot.hasUntimedTasks)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: CalendarAnytimeStrip(
                  tasks: snapshot.untimedTasks,
                  untimedTotalMin: snapshot.budget.untimedMin,
                  onTaskTap: (task) => _openTaskDetail(context, task),
                ),
              ),
            ),
          if (snapshot != null && snapshot.isEmpty)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _EmptyCalendarBanner(
                  onAddTap: () => _openCreateTask(context, selectedDate),
                ),
              ),
            ),
          Expanded(
            child: snapshotAsync.when(
              data: (dayData) => SingleChildScrollView(
                key: const PageStorageKey<String>('calendar_tab_scroll'),
                controller: scrollController,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CalendarHourGrid(
                          blocks: dayData.gridBlocks,
                          nowMinuteOfDay: isToday ? nowMinute : null,
                          onEmptyHourTap: (hour) => _openCreateTask(
                            context,
                            selectedDate,
                            startMinute: hour * minutesPerHour,
                          ),
                          onTaskTap: (task) => _openTaskDetail(context, task),
                        ),
                        const PlanBFooter(tagline: PlanBFooter.calendarTagline),
                      ],
                    ),
                  ),
                ),
              ),
              loading: () => const _CalendarLoadingState(),
              error: (error, _) => _CalendarErrorState(
                onRetry: () =>
                    ref.invalidate(calendarDayTasksProvider(isoDate)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideCalendar({
    required BuildContext context,
    required bool isDesktop,
    required DateTime today,
    required DateTime selectedDate,
    required String isoDate,
    required DateTime firstDay,
    required String firstDayIso,
    required bool isToday,
    required int nowMinute,
    required DateTime nowWallClock,
    required AsyncValue<CalendarDaySnapshot> daySnapshotAsync,
    required AsyncValue<CalendarWeekSnapshot> weekSnapshotAsync,
    required ScrollController scrollController,
  }) {
    final theme = context.planB;
    final colors = theme.colors;
    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    void stepRange(int delta) {
      if (isDesktop && _desktopViewMode == CalendarDesktopViewMode.week) {
        _selectDate(addDays(selectedDate, delta * 7));
      } else if (isDesktop &&
          _desktopViewMode == CalendarDesktopViewMode.month) {
        _selectDate(shiftMonthClampingDay(selectedDate, delta));
      } else {
        _selectDate(addDays(selectedDate, delta));
      }
    }

    final subtitle =
        isDesktop && _desktopViewMode == CalendarDesktopViewMode.week
        ? formatCalendarWeekRange(firstDay)
        : formatCalendarMonthYear(selectedDate);

    return ColoredBox(
      color: planBResponsiveCanvasColor(theme),
      child: SafeArea(
        left: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isDesktop
                  ? PlanBContentWidth.desktopDashboard
                  : PlanBContentWidth.tabletContent,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                PlanBPrimitives.spacing6,
                horizontalPad,
                PlanBPrimitives.spacing5,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PlanBPageTopBar(
                    title: 'Calendar',
                    subtitle: subtitle,
                    primaryActionLabel: 'New Task',
                    onPrimaryAction: () =>
                        _openCreateTask(context, selectedDate),
                    onNotificationsTap: () =>
                        unawaited(context.push('/settings')),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  if (isDesktop) ...[
                    Row(
                      children: [
                        _DesktopViewModeSegmented(
                          selected: _desktopViewMode,
                          onChanged: (mode) => setState(() {
                            _desktopViewMode = mode;
                          }),
                        ),
                        const Spacer(),
                        _CalendarNavControls(
                          onJumpToday: () => _selectDate(today),
                          onPrevious: () => stepRange(-1),
                          onNext: () => stepRange(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    Expanded(
                      child: switch (_desktopViewMode) {
                        CalendarDesktopViewMode.week => weekSnapshotAsync.when(
                          loading: () => const _CalendarLoadingState(),
                          error: (_, _) => _CalendarErrorState(
                            onRetry: () => ref.invalidate(
                              calendarWeekTasksProvider(firstDayIso),
                            ),
                          ),
                          data: (week) => CalendarDesktopWeekGrid(
                            week: week,
                            selectedDate: selectedDate,
                            today: today,
                            nowMinuteOfDay: nowMinute,
                            nowLocalWallClock: nowWallClock,
                            scrollController: scrollController,
                            onSelectDate: _selectDate,
                            onEmptyHourTap: (date, hour) => _openCreateTask(
                              context,
                              date,
                              startMinute: hour * minutesPerHour,
                            ),
                            onTaskTap: (task) => _openTaskDetail(context, task),
                          ),
                        ),
                        CalendarDesktopViewMode.day => _buildDaySplitPane(
                          context: context,
                          daySnapshotAsync: daySnapshotAsync,
                          selectedDate: selectedDate,
                          isoDate: isoDate,
                          isToday: isToday,
                          nowMinute: nowMinute,
                          nowWallClock: nowWallClock,
                          scrollController: scrollController,
                        ),
                        CalendarDesktopViewMode.month =>
                          CalendarDesktopMonthGrid(
                            weekStart: ref.watch(
                              currentNudgeSettingsProvider.select(
                                (s) => s.weekStart,
                              ),
                            ),
                            selectedDate: selectedDate,
                            today: today,
                            onSelectDate: (date) {
                              _selectDate(date);
                              setState(() {
                                _desktopViewMode = CalendarDesktopViewMode.day;
                              });
                            },
                          ),
                      },
                    ),
                  ] else ...[
                    // Tablet: 7-day card strip + 2-column grid & agenda pane.
                    weekSnapshotAsync.when(
                      loading: () => const SizedBox(height: 76),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (week) => CalendarTabletWeekStrip(
                        week: week,
                        selectedDate: selectedDate,
                        today: today,
                        onSelectDate: _selectDate,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    Expanded(
                      child: _buildDaySplitPane(
                        context: context,
                        daySnapshotAsync: daySnapshotAsync,
                        selectedDate: selectedDate,
                        isoDate: isoDate,
                        isToday: isToday,
                        nowMinute: nowMinute,
                        nowWallClock: nowWallClock,
                        scrollController: scrollController,
                      ),
                    ),
                  ],
                  if (colors.surfaceDefault == Colors.transparent)
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDaySplitPane({
    required BuildContext context,
    required AsyncValue<CalendarDaySnapshot> daySnapshotAsync,
    required DateTime selectedDate,
    required String isoDate,
    required bool isToday,
    required int nowMinute,
    required DateTime nowWallClock,
    required ScrollController scrollController,
  }) {
    return daySnapshotAsync.when(
      loading: () => const _CalendarLoadingState(),
      error: (_, _) => _CalendarErrorState(
        onRetry: () => ref.invalidate(calendarDayTasksProvider(isoDate)),
      ),
      data: (dayData) => LayoutBuilder(
        builder: (context, constraints) {
          final showSideAgenda = constraints.maxWidth >= 560;
          final gridCard = PlanBResponsiveCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (dayData.hasUntimedTasks)
                  CalendarAnytimeStrip(
                    tasks: dayData.untimedTasks,
                    untimedTotalMin: dayData.budget.untimedMin,
                    onTaskTap: (task) => _openTaskDetail(context, task),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const PageStorageKey<String>('calendar_tab_scroll'),
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(
                      vertical: PlanBPrimitives.spacing3,
                    ),
                    child: CalendarHourGrid(
                      blocks: dayData.gridBlocks,
                      nowMinuteOfDay: isToday ? nowMinute : null,
                      onEmptyHourTap: (hour) => _openCreateTask(
                        context,
                        selectedDate,
                        startMinute: hour * minutesPerHour,
                      ),
                      onTaskTap: (task) => _openTaskDetail(context, task),
                    ),
                  ),
                ),
              ],
            ),
          );

          if (!showSideAgenda) {
            return gridCard;
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: gridCard),
              const SizedBox(width: PlanBPrimitives.spacing5),
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  child: CalendarDayAgendaCard(
                    snapshot: dayData,
                    nowLocalWallClock: nowWallClock,
                    onTaskTap: (task) => _openTaskDetail(context, task),
                    onCreateTask: () => _openCreateTask(context, selectedDate),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static void _openCreateTask(
    BuildContext context,
    DateTime date, {
    int? startMinute,
  }) {
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'date': formatIsoDate(date),
        if (startMinute != null) 'start': '$startMinute',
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

  static String _resolveInitials(
    String? profileName,
    String? authName,
    String? email,
  ) {
    for (final candidate in <String?>[profileName, authName, email]) {
      final trimmed = candidate?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed[0].toUpperCase();
      }
    }
    return 'S';
  }
}

class _HeaderNewTaskButton extends StatelessWidget {
  const _HeaderNewTaskButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: 'New Task',
      child: InkWell(
        key: const Key('calendar_new_task_button'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(PlanBMetrics.buttonBorderRadius),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: colors.textOnBrand,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.buttonBorderRadius,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_box_outlined,
                size: PlanBPrimitives.size8,
                color: colors.sectionCalendar,
              ),
              const SizedBox(width: PlanBPrimitives.spacing1),
              Text(
                'New Task',
                style: PlanBTypography.bodySemiBold.copyWith(
                  color: colors.sectionCalendar,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCalendarBanner extends StatelessWidget {
  const _EmptyCalendarBanner({required this.onAddTap});

  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('calendar_empty_banner'),
      margin: const EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing2,
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing2,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing4,
        vertical: PlanBPrimitives.spacing3,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight2,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        border: Border.all(color: colors.borderDefault),
      ),
      child: Row(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: PlanBPrimitives.size9,
            color: colors.textBrand,
          ),
          const SizedBox(width: PlanBPrimitives.spacing3),
          Expanded(
            child: Text(
              'No tasks planned yet. Tap any hour to add one.',
              style: PlanBTypography.paragraphSmMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Semantics(
            button: true,
            label: 'Add first task',
            child: InkWell(
              onTap: onAddTap,
              borderRadius: BorderRadius.circular(
                PlanBMetrics.buttonBorderRadius,
              ),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing3,
                ),
                child: Text(
                  'Add',
                  style: PlanBTypography.bodySemiBold.copyWith(
                    color: colors.textBrand,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarLoadingState extends StatelessWidget {
  const _CalendarLoadingState();

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Center(
      key: const Key('calendar_loading_state'),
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
            'Loading schedule...',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarErrorState extends StatelessWidget {
  const _CalendarErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
        child: Container(
          key: const Key('calendar_error_state'),
          constraints: const BoxConstraints(maxWidth: 420),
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
                "Couldn't load this day's schedule",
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
              PlanBButton(
                label: 'Try again',
                compact: true,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopViewModeSegmented extends StatelessWidget {
  const _DesktopViewModeSegmented({
    required this.selected,
    required this.onChanged,
  });

  final CalendarDesktopViewMode selected;
  final ValueChanged<CalendarDesktopViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mode in CalendarDesktopViewMode.values)
            _ModeSegmentButton(
              key: Key('calendar_mode_${mode.name}'),
              label: switch (mode) {
                CalendarDesktopViewMode.day => 'Day',
                CalendarDesktopViewMode.week => 'Week',
                CalendarDesktopViewMode.month => 'Month',
              },
              selected: mode == selected,
              onTap: () => onChanged(mode),
            ),
        ],
      ),
    );
  }
}

class _ModeSegmentButton extends StatelessWidget {
  const _ModeSegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label view',
      child: Material(
        color: selected
            ? planBResponsiveCardSurface(theme)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 80,
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing4,
                ),
                child: Text(
                  label,
                  style:
                      (selected
                              ? PlanBTypography.captionsMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                )
                              : PlanBTypography.captionsMedium)
                          .copyWith(
                            color: selected
                                ? colors.textDefault
                                : colors.textSecondary,
                          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarNavControls extends StatelessWidget {
  const _CalendarNavControls({
    required this.onJumpToday,
    required this.onPrevious,
    required this.onNext,
  });

  final VoidCallback onJumpToday;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Jump to today',
          child: Material(
            color: planBResponsiveCardSurface(theme),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
              side: BorderSide(color: colors.borderInvert),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('calendar_wide_today_button'),
              onTap: onJumpToday,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing4,
                  ),
                  child: Center(
                    child: Text(
                      'Today',
                      style: PlanBTypography.captionsMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.textDefault,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        _SmallSquareIconButton(
          key: const Key('calendar_wide_prev_button'),
          icon: Icons.chevron_left_rounded,
          semanticLabel: 'Previous',
          onTap: onPrevious,
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        _SmallSquareIconButton(
          key: const Key('calendar_wide_next_button'),
          icon: Icons.chevron_right_rounded,
          semanticLabel: 'Next',
          onTap: onNext,
        ),
      ],
    );
  }
}

class _SmallSquareIconButton extends StatelessWidget {
  const _SmallSquareIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: planBResponsiveCardSurface(theme),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
          side: BorderSide(color: planBResponsiveCardBorder(theme)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: PlanBMetrics.layoutMinTapTarget,
            height: PlanBMetrics.layoutMinTapTarget,
            child: Icon(
              icon,
              size: PlanBPrimitives.size9,
              color: colors.iconDefault,
            ),
          ),
        ),
      ),
    );
  }
}
