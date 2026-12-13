import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/presentation/calendar_anytime_strip.dart';
import 'package:planb/features/calendar/presentation/calendar_date_strip.dart';
import 'package:planb/features/calendar/presentation/calendar_hour_grid.dart';
import 'package:planb/features/calendar/presentation/calendar_month_header.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/home/presentation/home_mini_timeline.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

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

  DateTime _resolveSelectedDate(DateTime today) {
    final paramDate = parseIsoDateOrNull(widget.initialDateParam);
    if (paramDate != null) return paramDate;
    return _localSelectedDate ?? today;
  }

  void _selectDate(DateTime nextDate) {
    final normalized = dateOnly(nextDate);
    setState(() {
      _localSelectedDate = normalized;
    });
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/calendar/${formatIsoDate(normalized)}');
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
    final selectedDate = _resolveSelectedDate(today);
    final isoDate = formatIsoDate(selectedDate);
    final isToday = isSameCalendarDate(selectedDate, today);

    final snapshotAsync = ref.watch(calendarDaySnapshotProvider(isoDate));
    final snapshot = snapshotAsync.asData?.value;
    final scrollController = _ensureScrollController(
      isoDate,
      snapshot,
      isToday,
      nowMinute,
    );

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
            onAvatarTap: () {
              if (kDebugMode) {
                unawaited(context.push('/dev/sync'));
              }
            },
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
