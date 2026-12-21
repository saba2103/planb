import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/checkin_outcome.dart';
import 'package:planb/features/tasks/domain/task_detail_checkin.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/pickers/task_delete_scope_sheet.dart';
import 'package:planb/features/tasks/presentation/task_detail_checkin_block.dart';
import 'package:planb/features/tasks/presentation/task_detail_mini_timeline.dart';
import 'package:planb/features/tasks/presentation/task_detail_providers.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Task Detail sheet (`/task/:id?date=YYYY-MM-DD`) matching Figma
/// `PlanB/Task-Detail` (`2157:50561`) and `PlanB/Task-Detail-Repeating`
/// (`2179:72092`).
///
/// Hosted inside [PlanBTaskSheetPage] so it adapts cleanly across phone,
/// tablet, and desktop and closes naturally on browser back.
class TaskDetailSheet extends ConsumerStatefulWidget {
  const TaskDetailSheet({required this.taskId, super.key, this.occurrenceDate});

  final String taskId;
  final String? occurrenceDate;

  @override
  ConsumerState<TaskDetailSheet> createState() => _TaskDetailSheetState();
}

class _TaskDetailSheetState extends ConsumerState<TaskDetailSheet> {
  PageController? _pageController;
  String? _selectedTaskId;
  String? _selectedSeriesId;
  DateTime? _selectedOccurrenceDate;
  bool _isDeleting = false;

  /// Set after a saved edit, which can move the task to another day or give it
  /// a new id ("This and following tasks"). The sheet then closes instead of
  /// saying the task wasn't found.
  // PRODUCT-QUESTION: Close here (simplest), or stay open on the updated task?
  bool _closeWhenMissing = false;

  /// Ids currently in the carousel, in order. See [_syncCarousel].
  String _carouselIds = '';

  @override
  void initState() {
    super.initState();
    _selectedTaskId = widget.taskId;
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _dismiss() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/home');
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  /// Index of the selected task in [dayTasks], or -1 when it isn't there.
  ///
  /// Never falls back to a different task: Edit and Delete act on the result.
  int _resolveActiveIndex(List<DayTask> dayTasks) {
    final byId = dayTasks.indexWhere((t) => t.id == _selectedTaskId);
    if (byId >= 0) return byId;

    if (_selectedSeriesId != null) {
      final bySeries = dayTasks.indexWhere(
        (t) =>
            t.seriesId == _selectedSeriesId &&
            (_selectedOccurrenceDate == null ||
                (t.occurrenceDate != null &&
                    isSameCalendarDate(
                      t.occurrenceDate!,
                      _selectedOccurrenceDate!,
                    ))),
      );
      if (bySeries >= 0) return bySeries;
    }

    // Fallback: match virtual ID prefix `<seriesId>_YYYY-MM-DD` after an
    // occurrence edit turned a virtual occurrence into an exception row.
    final split = (_selectedTaskId ?? '').lastIndexOf('_');
    if (split > 0) {
      final prefixSeriesId = _selectedTaskId!.substring(0, split);
      final byPrefix = dayTasks.indexWhere((t) => t.seriesId == prefixSeriesId);
      if (byPrefix >= 0) return byPrefix;
    }

    return -1;
  }

  /// Starts a new carousel on the selected task when the day's tasks change.
  ///
  /// Keeping the old [PageView] would let it settle on whichever task now sits
  /// at its scroll position and select that task.
  void _syncCarousel(List<DayTask> dayTasks) {
    final ids = dayTasks.map((t) => t.id).join('|');
    if (ids == _carouselIds) return;
    _carouselIds = ids;
    final previous = _pageController;
    _pageController = null;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  Widget _buildMissing() {
    if (_isDeleting) return const _TaskDetailLoading();
    if (_closeWhenMissing) {
      _closeWhenMissing = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          _dismiss();
        }
      });
      return const _TaskDetailLoading();
    }
    return _TaskDetailNotFound(onClose: _dismiss);
  }

  PageController _ensurePageController(int targetIndex) {
    final controller = _pageController;
    if (controller == null) {
      _pageController = PageController(
        viewportFraction: 0.82,
        initialPage: targetIndex.clamp(0, 1000),
      );
      return _pageController!;
    }
    if (controller.hasClients && controller.page?.round() != targetIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        if (controller.page?.round() != targetIndex) {
          controller.jumpToPage(targetIndex);
        }
      });
    }
    return controller;
  }

  void _selectTask(DayTask task, int index) {
    setState(() {
      _selectedTaskId = task.id;
      _selectedSeriesId = task.seriesId;
      _selectedOccurrenceDate = task.occurrenceDate;
    });
    final controller = _pageController;
    if (controller != null &&
        controller.hasClients &&
        controller.page?.round() != index) {
      controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _handleEdit(DayTask task) async {
    final dateParam = formatIsoDate(task.occurrenceDate ?? task.date);
    final uri = Uri(
      path: '/task/${Uri.encodeComponent(task.id)}/edit',
      queryParameters: <String, String>{'date': dateParam},
    );
    final savedDate = await context.push<DateTime?>(uri.toString());
    if (savedDate == null || !mounted) return;
    setState(() => _closeWhenMissing = true);
  }

  Future<void> _handleDelete(DayTask task, TaskSeriesModel? series) async {
    if (_isDeleting) return;
    final actions = ref.read(taskDetailActionsProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);

    if (!task.isRepeating) {
      setState(() => _isDeleting = true);
      try {
        await actions.deleteOneOff(task);
        if (!mounted) return;
        _dismiss();
        messenger?.clearSnackBars();
        messenger?.showSnackBar(
          SnackBar(
            content: Text('Deleted \u201c${task.title}\u201d'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                unawaited(actions.undoDeleteOneOff(task.id));
              },
            ),
          ),
        );
      } on Object {
        if (!mounted) return;
        setState(() => _isDeleting = false);
        messenger?.showSnackBar(
          const SnackBar(content: Text("Couldn't delete task. Try again.")),
        );
      }
      return;
    }

    final engine = ref.read(recurrenceEngineProvider);
    final occDate = task.occurrenceDate ?? task.date;
    final repeatSummary = series != null
        ? TaskRepeatConfig.fromSeries(series, engine).sentenceSummary(occDate)
        : 'regularly';

    final chosenScope = await showPlanBAdaptiveSheet<SeriesEditScope>(
      context: context,
      builder: (_) => TaskDeleteScopeSheet(
        taskTitle: task.title,
        repeatSummary: repeatSummary,
        occurrenceDate: occDate,
      ),
    );
    if (chosenScope == null || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      final ok = await actions.deleteRepeating(task: task, scope: chosenScope);
      if (!mounted) return;
      if (ok) {
        _dismiss();
        final message = switch (chosenScope) {
          SeriesEditScope.thisTask => 'Deleted this occurrence',
          SeriesEditScope.thisAndFollowing =>
            'Deleted this and following tasks',
          SeriesEditScope.allTasks => 'Deleted repeating task',
        };
        messenger?.clearSnackBars();
        messenger?.showSnackBar(SnackBar(content: Text(message)));
      } else {
        setState(() => _isDeleting = false);
      }
    } on Object {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      messenger?.showSnackBar(
        const SnackBar(content: Text("Couldn't delete task. Try again.")),
      );
    }
  }

  String? _resolveUserId() {
    final authUser = ref.read(authUserStreamProvider).asData?.value;
    if (authUser != null && authUser.id.isNotEmpty) return authUser.id;
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile != null && profile.userId.isNotEmpty) return profile.userId;
    return null;
  }

  Future<void> _runCheckinAction(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      await action();
    } on Object {
      messenger?.showSnackBar(
        const SnackBar(content: Text("Couldn't save that. Try again.")),
      );
    }
  }

  void _recordCheckin(
    DayTask task,
    CheckinOutcome outcome, {
    int? actualDurationMin,
  }) {
    final userId = _resolveUserId();
    if (userId == null) return;
    final actions = ref.read(taskDetailActionsProvider);
    unawaited(
      _runCheckinAction(
        () => actions.recordCheckin(
          userId: userId,
          task: task,
          outcome: outcome,
          actualDurationMin: actualDurationMin,
        ),
      ),
    );
  }

  void _clearCheckin(DayTask task) {
    final actions = ref.read(taskDetailActionsProvider);
    unawaited(_runCheckinAction(() => actions.clearCheckin(task)));
  }

  Widget? _buildCheckin(DayTask task) {
    final settings = ref.watch(currentNudgeSettingsProvider);
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final now = DayPolicy(timeZone: profile?.timeZone ?? 'UTC')
        .toZoned(ref.watch(clockProvider).now());
    if (!showTaskDetailCheckin(
      task: task,
      now: now,
      checkinEnabled: settings.checkinEnabled,
    )) {
      return null;
    }
    final checkin = ref.watch(taskDetailCheckinProvider(task)).asData?.value;
    return TaskDetailCheckinBlock(
      checkin: checkin,
      plannedDurationMin: task.durationMin,
      onRecord: (outcome, {actualDurationMin}) =>
          _recordCheckin(task, outcome, actualDurationMin: actualDurationMin),
      onClear: () => _clearCheckin(task),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parsedParam = parseIsoDateOrNull(widget.occurrenceDate);
    if (parsedParam != null) {
      return _buildForDate(context, parsedParam);
    }

    final resolvedDateAsync = ref.watch(
      taskDetailResolvedDateProvider(widget.taskId, widget.occurrenceDate),
    );
    return resolvedDateAsync.when(
      data: (resolvedDate) {
        if (resolvedDate == null) {
          return _TaskDetailNotFound(onClose: _dismiss);
        }
        return _buildForDate(context, resolvedDate);
      },
      loading: () => const _TaskDetailLoading(),
      error: (error, _) => _TaskDetailNotFound(onClose: _dismiss),
    );
  }

  Widget _buildForDate(BuildContext context, DateTime date) {
    final isoDate = formatIsoDate(date);
    final snapshotAsync = ref.watch(calendarDaySnapshotProvider(isoDate));

    return snapshotAsync.when(
      data: (snapshot) {
        final dayTasks = <DayTask>[
          ...snapshot.timedTasks,
          ...snapshot.untimedTasks,
        ];
        final activeIndex = _resolveActiveIndex(dayTasks);
        if (activeIndex < 0) return _buildMissing();

        final activeTask = dayTasks[activeIndex];
        _selectedTaskId = activeTask.id;
        _selectedSeriesId = activeTask.seriesId;
        _selectedOccurrenceDate = activeTask.occurrenceDate;

        _syncCarousel(dayTasks);
        final pageController = _ensurePageController(activeIndex);
        final series = activeTask.seriesId != null
            ? ref
                  .watch(taskDetailSeriesProvider(activeTask.seriesId!))
                  .asData
                  ?.value
            : null;

        return _buildSheetContent(
          context: context,
          snapshot: snapshot,
          dayTasks: dayTasks,
          activeIndex: activeIndex,
          activeTask: activeTask,
          series: series,
          pageController: pageController,
        );
      },
      loading: () => const _TaskDetailLoading(),
      error: (error, _) => _TaskDetailNotFound(onClose: _dismiss),
    );
  }

  Widget _buildSheetContent({
    required BuildContext context,
    required CalendarDaySnapshot snapshot,
    required List<DayTask> dayTasks,
    required int activeIndex,
    required DayTask activeTask,
    required TaskSeriesModel? series,
    required PageController pageController,
  }) {
    final theme = context.planB;
    final colors = theme.colors;
    final engine = ref.read(recurrenceEngineProvider);
    final timeRange = formatTaskTimeRange(activeTask) ?? 'Anytime today';
    final durationLabel = formatDurationLong(activeTask.durationMin);
    final repeatBadge = activeTask.isRepeating && series != null
        ? TaskRepeatConfig.fromSeries(
            series,
            engine,
          ).detailSummary(activeTask.occurrenceDate ?? activeTask.date)
        : null;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final carouselHeight = (PlanBPrimitives.size16 * textScale.clamp(1.0, 1.8))
        .roundToDouble();
    final checkinBlock = _buildCheckin(activeTask);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const Key('task_detail_sheet'),
        padding: const EdgeInsets.fromLTRB(
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing2,
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top bar: Back/Close on left, Delete trash on right.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  button: true,
                  label: 'Close task details',
                  child: InkWell(
                    key: const Key('task_detail_close_button'),
                    onTap: _dismiss,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.buttonBorderRadius,
                    ),
                    child: SizedBox(
                      width: PlanBPrimitives.size16,
                      height: PlanBPrimitives.size16,
                      child: Icon(
                        Icons.chevron_left_rounded,
                        size: PlanBPrimitives.size10,
                        color: colors.iconDefault,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Delete task',
                  child: InkWell(
                    key: const Key('task_detail_delete_button'),
                    onTap: _isDeleting
                        ? null
                        : () => _handleDelete(activeTask, series),
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.buttonBorderRadius,
                    ),
                    child: SizedBox(
                      width: PlanBPrimitives.size16,
                      height: PlanBPrimitives.size16,
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: PlanBPrimitives.size10,
                        color: colors.colorsError,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),

            // Centered hero: duration pill, title, time range, metadata chips.
            Center(
              child: Container(
                key: const Key('task_detail_duration_pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing4,
                  vertical: PlanBPrimitives.spacing2,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceInvert,
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
                child: Text(
                  durationLabel,
                  style: PlanBTypography.bodySemiBold.copyWith(
                    color: colors.textInvert,
                  ),
                ),
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing4),
            Text(
              activeTask.title,
              key: const Key('task_detail_title'),
              style: PlanBTypography.h3.copyWith(color: colors.textDefault),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              timeRange,
              key: const Key('task_detail_time_range'),
              style: PlanBTypography.bodyRegular.copyWith(
                color: colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (activeTask.crossesMidnight) ...[
              const SizedBox(height: PlanBPrimitives.spacing1),
              Text(
                'Counts toward ${formatWeekdayDayMonth(activeTask.date)}',
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: PlanBPrimitives.spacing4),

            // Label, kind, and repeat chips.
            Wrap(
              alignment: WrapAlignment.center,
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                if (activeTask.label != null)
                  _DetailLabelChip(
                    labelName: activeTask.label!.name,
                    colourKey: activeTask.label!.colourKey,
                  ),
                _DetailKindChip(
                  kindLabel: activeTask.kind.label,
                  task: activeTask,
                ),
                if (repeatBadge != null && repeatBadge.isNotEmpty)
                  _DetailRepeatChip(summary: repeatBadge),
              ],
            ),

            const SizedBox(height: PlanBPrimitives.spacing7),

            // Swipeable carousel of the day's tasks.
            SizedBox(
              key: const Key('task_detail_carousel'),
              height: carouselHeight,
              child: PageView.builder(
                key: ValueKey<String>(_carouselIds),
                controller: pageController,
                itemCount: dayTasks.length,
                onPageChanged: (index) {
                  final item = dayTasks[index];
                  setState(() {
                    _selectedTaskId = item.id;
                    _selectedSeriesId = item.seriesId;
                    _selectedOccurrenceDate = item.occurrenceDate;
                  });
                },
                itemBuilder: (context, index) {
                  final item = dayTasks[index];
                  final labelColour = LabelColour.fromKey(
                    item.label?.colourKey,
                  );
                  final bgColor = LabelColour.resolveOrNoLabel(
                    item.label?.colourKey,
                    theme.brightness,
                  );
                  final fgColor = labelColour != null
                      ? labelColour.foregroundOn(theme.brightness)
                      : colors.textDefault;
                  final isCurrent = index == activeIndex;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing1,
                    ),
                    child: Semantics(
                      button: true,
                      selected: isCurrent,
                      label:
                          '${item.title}, '
                          '${formatDurationLong(item.durationMin)}',
                      child: Material(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(
                          PlanBPrimitives.border8,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key('task_detail_carousel_item_${item.id}'),
                          onTap: () => _selectTask(item, index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: PlanBPrimitives.spacing5,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${item.title} \u2013 '
                                '${formatDurationLong(item.durationMin)}',
                                style: PlanBTypography.paragraphSmMedium
                                    .copyWith(color: fgColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: PlanBPrimitives.spacing4),

            // 24h mini timeline with active task highlighted solid.
            TaskDetailMiniTimeline(
              segments: snapshot.timelineSegments,
              selectedTaskId: activeTask.id,
              onSegmentTap: (tappedTask) {
                final idx = dayTasks.indexWhere((t) => t.id == tappedTask.id);
                if (idx >= 0) {
                  _selectTask(dayTasks[idx], idx);
                }
              },
            ),

            // Optional "How did it go?" check-in (R2).
            if (checkinBlock != null) ...[
              const SizedBox(height: PlanBPrimitives.spacing7),
              checkinBlock,
            ],

            const SizedBox(height: PlanBPrimitives.spacing7),

            // Bottom full-width Edit CTA matching Figma.
            PlanBButton(
              key: const Key('task_detail_edit_button'),
              label: 'Edit',
              variant: PlanBButtonVariant.secondary,
              expand: true,
              onPressed: _isDeleting ? null : () => _handleEdit(activeTask),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailLabelChip extends StatelessWidget {
  const _DetailLabelChip({required this.labelName, required this.colourKey});

  final String labelName;
  final String colourKey;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final dotColor = LabelColour.resolveOrNoLabel(colourKey, theme.brightness);

    return Container(
      key: const Key('task_detail_label_chip'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBMetrics.labelPaddingX,
        vertical: PlanBMetrics.labelPaddingY,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(PlanBMetrics.labelBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: PlanBPrimitives.size1,
            height: PlanBPrimitives.size1,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Text(
            labelName,
            style: PlanBTypography.paragraphSmMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailKindChip extends StatelessWidget {
  const _DetailKindChip({required this.kindLabel, required this.task});

  final String kindLabel;
  final DayTask task;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('task_detail_kind_chip'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBMetrics.labelPaddingX,
        vertical: PlanBMetrics.labelPaddingY,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight,
        borderRadius: BorderRadius.circular(PlanBMetrics.labelBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlanBTaskTypeIcon(kind: task.kind, size: PlanBPrimitives.size7),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Text(
            kindLabel,
            style: PlanBTypography.paragraphSmMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRepeatChip extends StatelessWidget {
  const _DetailRepeatChip({required this.summary});

  final String summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      key: const Key('task_detail_repeat_chip'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBMetrics.labelPaddingY,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceBrandTint,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.repeat_rounded,
            size: PlanBPrimitives.size4,
            color: colors.textBrand,
          ),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Text(
            summary,
            style: PlanBTypography.captionsSmBold.copyWith(
              color: colors.textBrand,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskDetailLoading extends StatelessWidget {
  const _TaskDetailLoading();

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing12),
      child: Center(
        child: SizedBox(
          width: PlanBPrimitives.size10,
          height: PlanBPrimitives.size10,
          child: CircularProgressIndicator(
            strokeWidth: PlanBPrimitives.border4,
            color: colors.surfaceBrand,
          ),
        ),
      ),
    );
  }
}

class _TaskDetailNotFound extends StatelessWidget {
  const _TaskDetailNotFound({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      key: const Key('task_detail_not_found'),
      padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Task not found',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            'This task may have been deleted or moved to another day.',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: PlanBPrimitives.spacing5),
          PlanBButton(
            label: 'Close',
            variant: PlanBButtonVariant.secondary,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
