import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/router/app_shortcuts_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/home/presentation/home_responsive_views.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/task_dump/presentation/cleared_dump_section.dart';
import 'package:planb/features/task_dump/presentation/dump_input_bar.dart';
import 'package:planb/features/task_dump/presentation/dump_item_row.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_widgets.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/voice_dump_sheet.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Production Task Dump tab (`/dump`): fast title-only capture inbox, Voice
/// Dump (text only), drag-to-reorder, one-tap Add to Calendar, and a
/// collapsible Cleared history.
class TaskDumpScreen extends ConsumerStatefulWidget {
  const TaskDumpScreen({
    super.key,
    this.initialScrollOffset = 0,
    this.initialInputText,
    this.initialInputFocused = false,
    this.initialClearedExpanded = false,
    this.initialHighlightedVoiceDumpId,
    this.fromEveningNotification = false,
  });

  final double initialScrollOffset;
  final String? initialInputText;
  final bool initialInputFocused;
  final bool initialClearedExpanded;
  final String? initialHighlightedVoiceDumpId;

  /// Opened from the evening dump notification (`/dump?evening=1`).
  final bool fromEveningNotification;

  @override
  ConsumerState<TaskDumpScreen> createState() => _TaskDumpScreenState();
}

class _TaskDumpScreenState extends ConsumerState<TaskDumpScreen> {
  late final ScrollController _scrollController;
  late final TextEditingController _inputController;
  late final FocusNode _inputFocusNode;
  final GlobalKey _clearedSectionKey = GlobalKey(
    debugLabel: 'dump_cleared_section_key',
  );

  String? _editingDumpId;
  String? _selectedScheduleDumpId;
  bool _schedulePanelDismissed = false;
  late bool _isClearedExpanded;
  String? _highlightedVoiceDumpId;
  bool _isHeaderCollapsed = false;
  int _handledFocusSeq = 0;
  DumpCaptureHints _hints = DumpCaptureHints.empty;

  static const double _collapseThreshold = 156;
  static const double _maxContentWidth = 640;

  @override
  void initState() {
    super.initState();
    _isClearedExpanded = widget.initialClearedExpanded;
    _highlightedVoiceDumpId = widget.initialHighlightedVoiceDumpId;

    _scrollController = ScrollController(
      initialScrollOffset: widget.initialScrollOffset,
    );
    _isHeaderCollapsed = widget.initialScrollOffset >= _collapseThreshold;
    _scrollController.addListener(_handleScroll);

    _inputController = TextEditingController(
      text: widget.initialInputText ?? '',
    );
    _inputFocusNode = FocusNode()..addListener(_handleInputFocusChange);
    final pendingFocusSeq = ref.read(dumpFocusRequestProvider);
    if (widget.initialInputFocused || pendingFocusSeq > _handledFocusSeq) {
      _handledFocusSeq = pendingFocusSeq;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _inputFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _inputController.dispose();
    _inputFocusNode
      ..removeListener(_handleInputFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleInputFocusChange() {
    if (mounted) setState(() {});
  }

  bool get _showCapturePicker =>
      _inputFocusNode.hasFocus ||
      _inputController.text.trim().isNotEmpty ||
      !_hints.isEmpty;

  DateTime? _dueDateFor(DumpCaptureHints hints) => hints.dueDate(
    ref.read(homeClockProvider).date,
    ref.read(currentNudgeSettingsProvider).weekStart,
  );

  void _openReview() {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    unawaited(router.push('/dump/review'));
  }

  void _hideReviewUntilTomorrow() {
    unawaited(
      ref
          .read(dumpPromptPrefsProvider.notifier)
          .hideReviewUntilTomorrow(ref.read(homeClockProvider).date),
    );
  }

  void _dismissEvening(EveningDumpPrompt? prompt) {
    unawaited(
      ref
          .read(dumpPromptPrefsProvider.notifier)
          .dismissEvening(
            prompt?.eveningDate ?? ref.read(homeClockProvider).date,
          ),
    );
  }

  /// Evening dump card and review card, newest-first, when they apply.
  List<Widget> _buildTopCards() {
    final eveningVisible = ref.watch(
      eveningDumpCardVisibleProvider(
        fromNotification: widget.fromEveningNotification,
      ),
    );
    final prompt = ref.watch(upcomingEveningDumpPromptProvider);
    final reviewVisible = ref.watch(dumpReviewCardVisibleProvider);
    final summary = ref.watch(dumpReviewSummaryProvider(DumpReviewScope.today));
    return [
      if (eveningVisible)
        EveningDumpPromptCard(
          prompt: prompt,
          onSpeak: () => unawaited(_handleOpenVoiceDump()),
          onNotTonight: () => _dismissEvening(prompt),
        ),
      if (reviewVisible && summary != null)
        DumpReviewCard(
          summary: summary,
          onReview: _openReview,
          onLater: _hideReviewUntilTomorrow,
        ),
    ];
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final collapsed = _scrollController.offset >= _collapseThreshold;
    if (collapsed != _isHeaderCollapsed) {
      setState(() {
        _isHeaderCollapsed = collapsed;
      });
    }
  }

  void _focusInput() {
    _inputFocusNode.requestFocus();
  }

  Future<void> _handleAddTypedDump() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    try {
      final created = await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .addDumpTask(
            title: text,
            whenSlot: _hints.whenSlot,
            dueDate: _dueDateFor(_hints),
            durationMin: _hints.durationMin,
          );
      if (!mounted || created == null) return;
      _inputController.clear();
      setState(() {
        _highlightedVoiceDumpId = null;
        _hints = DumpCaptureHints.empty;
      });
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't save dump task. Try again.");
    }
  }

  Future<void> _handleOpenVoiceDump() async {
    final outcome = await showPlanBAdaptiveSheet<VoiceDumpSheetOutcome>(
      context: context,
      builder: (_) => VoiceDumpSheet(today: ref.read(homeClockProvider).date),
    );
    if (!mounted || outcome == null) return;

    switch (outcome) {
      case VoiceDumpTypeInsteadOutcome():
        _focusInput();
      case VoiceDumpSavedOutcome(:final title, :final hints):
        try {
          final created = await ref
              .read(taskDumpActionsControllerProvider.notifier)
              .addDumpTask(
                title: title,
                source: DumpTaskSource.voice,
                whenSlot: hints.whenSlot,
                dueDate: _dueDateFor(hints),
                durationMin: hints.durationMin,
              );
          if (!mounted || created == null) return;
          setState(() {
            _highlightedVoiceDumpId = created.id;
          });
          _showToastSnackBar(
            message: 'Saved to Task Dump',
            actionLabel: 'Undo',
            onAction: () {
              if (_highlightedVoiceDumpId == created.id && mounted) {
                setState(() {
                  _highlightedVoiceDumpId = null;
                });
              }
              unawaited(
                ref
                    .read(taskDumpActionsControllerProvider.notifier)
                    .deleteDumpTask(created),
              );
            },
          );
        } on Object {
          if (!mounted) return;
          _showCalmSnackBar("Couldn't save voice dump. Try again.");
        }
    }
  }

  Future<void> _handleAddToCalendar(DumpTaskModel item) async {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final scheduledDate = await router.push<DateTime?>(
      dumpToTaskLocation(item),
    );
    if (!mounted || scheduledDate == null) return;

    if (_highlightedVoiceDumpId == item.id) {
      setState(() {
        _highlightedVoiceDumpId = null;
      });
    }

    final dateLabel = formatDumpShortWeekdayDate(scheduledDate);
    _showToastSnackBar(
      message: 'Added to $dateLabel · moved to Cleared',
      actionLabel: 'View',
      onAction: _expandAndScrollToCleared,
    );
  }

  void _expandAndScrollToCleared() {
    if (!mounted) return;
    if (!_isClearedExpanded) {
      setState(() {
        _isClearedExpanded = true;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _clearedSectionKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.1,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  /// Sets or changes a dump task's optional duration (Q38).
  Future<void> _handleSetDuration(DumpTaskModel item) async {
    final picked = await showDumpDurationPicker(
      context,
      initialMin: item.durationMin,
    );
    if (!mounted || picked == null) return;
    await _saveDuration(item, picked);
  }

  Future<void> _saveDuration(DumpTaskModel item, int? minutes) async {
    try {
      await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .setDumpTaskDuration(item, minutes);
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't update dump task. Try again.");
    }
  }

  Future<void> _handleCommitEdit(DumpTaskModel item, String nextTitle) async {
    setState(() {
      _editingDumpId = null;
    });
    try {
      await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .editDumpTaskTitle(item, nextTitle);
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't update dump task. Try again.");
    }
  }

  Future<void> _handleDelete(DumpTaskModel item) async {
    if (_editingDumpId == item.id) {
      setState(() {
        _editingDumpId = null;
      });
    }
    if (_highlightedVoiceDumpId == item.id) {
      setState(() {
        _highlightedVoiceDumpId = null;
      });
    }
    try {
      await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .deleteDumpTask(item);
      if (!mounted) return;
      _showToastSnackBar(
        message: 'Dump task deleted',
        actionLabel: 'Undo',
        onAction: () {
          unawaited(
            ref
                .read(taskDumpActionsControllerProvider.notifier)
                .restoreDumpTask(item.id),
          );
        },
      );
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't delete dump task. Try again.");
    }
  }

  Future<void> _handleReorder(
    List<DumpTaskModel> activeItems,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;
    final reordered = List<DumpTaskModel>.from(activeItems);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    try {
      await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .reorderActiveDumpTasks(
            reordered.map((item) => item.id).toList(growable: false),
          );
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't reorder dump tasks. Try again.");
    }
  }

  void _handleOpenClearedTarget(ClearedDumpEntry entry) {
    final targetId = entry.linkedTargetId;
    if (targetId == null) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final occDate = entry.linkedOccurrenceDate;
    final query = occDate == null
        ? ''
        : '?date=${Uri.encodeQueryComponent(formatIsoDate(occDate))}';
    unawaited(router.push('/task/$targetId$query'));
  }

  void _showCalmSnackBar(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showToastSnackBar({
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final colors = context.planBColors;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: PlanBPrimitives.primaryNeutral950,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              PlanBMetrics.taskListBorderRadius,
            ),
          ),
          content: Row(
            children: [
              Icon(
                Icons.check_rounded,
                size: PlanBPrimitives.size8,
                color: colors.sectionTodo,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  message,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: PlanBPrimitives.primaryNeutral0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: actionLabel,
            textColor: colors.sectionTaskDump,
            onPressed: onAction,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(dumpFocusRequestProvider, (_, next) {
      if (next > _handledFocusSeq) {
        _handledFocusSeq = next;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusInput();
        });
      }
    });

    final theme = context.planB;
    final colors = theme.colors;
    final windowClass = context.planBWindowClass;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final initials = _resolveInitials(
      profile?.displayName,
      authUser?.displayName,
      authUser?.email,
    );
    final timeZone = DayPolicy.fromProfile(profile).timeZone;
    final nowUtc = ref.watch(clockProvider).nowUtc();
    final today = ref.watch(homeClockProvider.select((s) => s.date));
    final snapshotAsync = ref.watch(dumpListSnapshotProvider);
    final voiceAvailable = ref.watch(voiceAvailableProvider);
    final canSubmit = _inputController.text.trim().isNotEmpty;
    final topCards = _buildTopCards();

    if (windowClass != PlanBWindowClass.phone) {
      return _buildWideDump(
        context: context,
        isDesktop: windowClass == PlanBWindowClass.desktop,
        today: today,
        nowUtc: nowUtc,
        timeZone: timeZone,
        voiceAvailable: voiceAvailable,
        snapshotAsync: snapshotAsync,
        topCards: topCards,
      );
    }

    return ColoredBox(
      color: colors.surfaceDefault,
      child: Column(
        children: [
          _TaskDumpPinnedTopBar(
            initials: initials,
            showCollapsedCountBadge:
                _isHeaderCollapsed &&
                (snapshotAsync.asData?.value.activeCount ?? 0) > 0,
            activeCount: snapshotAsync.asData?.value.activeCount ?? 0,
            onAvatarTap: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                unawaited(router.push('/settings'));
              }
            },
          ),
          Expanded(
            child: CustomScrollView(
              key: const PageStorageKey<String>('dump_tab_scroll'),
              controller: _scrollController,
              slivers: [
                const SliverToBoxAdapter(child: _TaskDumpHeroBanner()),
                if (topCards.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxContentWidth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            PlanBPrimitives.spacing5,
                            PlanBPrimitives.spacing6,
                            PlanBPrimitives.spacing5,
                            0,
                          ),
                          child: _spaced(topCards),
                        ),
                      ),
                    ),
                  ),
                ..._buildBodySlivers(
                  context: context,
                  snapshotAsync: snapshotAsync,
                  nowUtc: nowUtc,
                  timeZone: timeZone,
                ),
              ],
            ),
          ),
          if (_showCapturePicker)
            DumpWhenByWhenPicker(
              hints: _hints,
              today: today,
              onChanged: (next) => setState(() => _hints = next),
            ),
          DumpInputBar(
            controller: _inputController,
            focusNode: _inputFocusNode,
            canSubmit: canSubmit,
            showMicButton: voiceAvailable,
            onChanged: (_) => setState(() {}),
            onSubmit: () => unawaited(_handleAddTypedDump()),
            onTapMic: () => unawaited(_handleOpenVoiceDump()),
          ),
        ],
      ),
    );
  }

  Widget _buildWideDump({
    required BuildContext context,
    required bool isDesktop,
    required DateTime today,
    required DateTime nowUtc,
    required String timeZone,
    required bool voiceAvailable,
    required AsyncValue<DumpListSnapshot> snapshotAsync,
    required List<Widget> topCards,
  }) {
    final theme = context.planB;
    final colors = theme.colors;
    final recurrenceEngine = ref.watch(recurrenceEngineProvider);
    final snapshot = snapshotAsync.asData?.value;
    final activeItems = snapshot?.activeItems ?? const <DumpTaskModel>[];

    DumpTaskModel? selectedForSchedule;
    if (isDesktop && !_schedulePanelDismissed && activeItems.isNotEmpty) {
      if (_selectedScheduleDumpId != null) {
        for (final item in activeItems) {
          if (item.id == _selectedScheduleDumpId) {
            selectedForSchedule = item;
            break;
          }
        }
      }
      selectedForSchedule ??= activeItems.first;
    }

    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    final dumpCard = PlanBResponsiveCard(
      key: const Key('dump_wide_main_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isDesktop
                      ? 'Waiting \u00B7 ${snapshot?.activeCount ?? 0}'
                      : 'Task Dump',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              Text(
                '${snapshot?.activeCount ?? 0} waiting \u00B7 '
                '${snapshot?.clearedCount ?? 0} cleared',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          if (topCards.isNotEmpty) ...[
            _spaced(topCards),
            const SizedBox(height: PlanBPrimitives.spacing3),
          ],
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing3,
              vertical: PlanBPrimitives.spacing1,
            ),
            decoration: BoxDecoration(
              color: colors.sectionTaskDump.withValues(
                alpha: theme.isDark ? 0.16 : 0.12,
              ),
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('dump_input_field'),
                    controller: _inputController,
                    focusNode: _inputFocusNode,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => unawaited(_handleAddTypedDump()),
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: colors.textDefault,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Dump a task...',
                      hintStyle: PlanBTypography.bodyRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (voiceAvailable) ...[
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Semantics(
                    button: true,
                    label: 'Voice dump',
                    child: Material(
                      color: colors.sectionTaskDump,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const Key('dump_voice_button'),
                        onTap: () => unawaited(_handleOpenVoiceDump()),
                        child: SizedBox(
                          width: PlanBMetrics.layoutMinTapTarget,
                          height: PlanBMetrics.layoutMinTapTarget,
                          child: Icon(
                            Icons.mic_none_rounded,
                            size: PlanBPrimitives.size9,
                            color: colors.textOnBrand,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_showCapturePicker) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            DumpWhenByWhenPicker(
              hints: _hints,
              today: today,
              decorated: false,
              onChanged: (next) => setState(() => _hints = next),
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing4),
          snapshotAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(PlanBPrimitives.spacing8),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Couldn't load your Task Dump",
                    style: PlanBTypography.displayMedium.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  PlanBButton(
                    label: 'Retry',
                    variant: PlanBButtonVariant.secondary,
                    onPressed: () => ref.invalidate(dumpListSnapshotProvider),
                  ),
                ],
              ),
            ),
            data: (data) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.isActiveEmpty)
                    PlanBEmptyState(
                      message: 'Nothing logged yet',
                      actionLabel: 'Dump a task',
                      onAction: _focusInput,
                    )
                  else
                    for (var i = 0; i < data.activeItems.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: PlanBPrimitives.spacing2),
                      _WideDumpItemTile(
                        item: data.activeItems[i],
                        today: today,
                        subtitle: formatDumpAddedSubtitle(
                          data.activeItems[i],
                          nowUtc: nowUtc,
                          timeZone: timeZone,
                        ),
                        isSelected:
                            selectedForSchedule?.id == data.activeItems[i].id ||
                            _highlightedVoiceDumpId == data.activeItems[i].id,
                        onSchedule: () {
                          if (isDesktop) {
                            setState(() {
                              _selectedScheduleDumpId = data.activeItems[i].id;
                              _schedulePanelDismissed = false;
                            });
                          } else {
                            unawaited(
                              _handleAddToCalendar(data.activeItems[i]),
                            );
                          }
                        },
                        onDelete: () =>
                            unawaited(_handleDelete(data.activeItems[i])),
                        onSetDuration: () =>
                            unawaited(_handleSetDuration(data.activeItems[i])),
                        onClearDuration: () =>
                            unawaited(_saveDuration(data.activeItems[i], null)),
                      ),
                    ],
                  if (data.hasCleared) ...[
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    KeyedSubtree(
                      key: _clearedSectionKey,
                      child: ClearedDumpSection(
                        entries: data.clearedItems,
                        isExpanded: _isClearedExpanded,
                        recurrenceEngine: recurrenceEngine,
                        timeZone: timeZone,
                        onToggleExpanded: () {
                          setState(() {
                            _isClearedExpanded = !_isClearedExpanded;
                          });
                        },
                        onTapEntry: _handleOpenClearedTarget,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );

    final rightPane = isDesktop
        ? _DesktopScheduleDumpPanel(
            selectedItem: selectedForSchedule,
            onDismiss: () {
              setState(() {
                _schedulePanelDismissed = true;
              });
            },
            onScheduled: (scheduledDate) {
              setState(() {
                _selectedScheduleDumpId = null;
              });
              final dateLabel = formatDumpShortWeekdayDate(scheduledDate);
              _showToastSnackBar(
                message: 'Added to $dateLabel \u00B7 moved to Cleared',
                actionLabel: 'View',
                onAction: _expandAndScrollToCleared,
              );
            },
          )
        : HomeResponsiveTodosCard(
            today: today,
            onOpenTodosTab: () => context.go('/todo'),
          );

    return ColoredBox(
      color: planBResponsiveCanvasColor(theme),
      child: SafeArea(
        left: false,
        child: ListView(
          key: const PageStorageKey<String>('dump_tab_scroll'),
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
                      title: isDesktop ? 'Task Dump' : 'Todo & Task Dump',
                      subtitle: isDesktop
                          ? 'Your safe place for unplanned tasks'
                          : 'Quick checklists and unplanned tasks, '
                                'side by side',
                      onNotificationsTap: () =>
                          unawaited(context.push('/settings')),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumn = constraints.maxWidth >= 560;
                        if (!twoColumn) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              dumpCard,
                              const SizedBox(height: PlanBPrimitives.spacing5),
                              rightPane,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: isDesktop ? 6 : 1, child: dumpCard),
                            const SizedBox(width: PlanBPrimitives.spacing5),
                            Expanded(flex: isDesktop ? 5 : 1, child: rightPane),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    const PlanBFooter(tagline: PlanBFooter.taskDumpTagline),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBodySlivers({
    required BuildContext context,
    required AsyncValue<DumpListSnapshot> snapshotAsync,
    required DateTime nowUtc,
    required String timeZone,
  }) {
    final colors = context.planBColors;
    final recurrenceEngine = ref.watch(recurrenceEngineProvider);

    return snapshotAsync.when(
      loading: () => const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(PlanBPrimitives.spacing8),
              child: CircularProgressIndicator(),
            ),
          ),
        ),
      ],
      error: (_, _) => [
        SliverToBoxAdapter(
          child: _CenteredDumpBody(
            maxWidth: _maxContentWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Couldn't load your Task Dump",
                    textAlign: TextAlign.center,
                    style: PlanBTypography.displayMedium.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Text(
                    'Your saved thoughts will appear here once ready.',
                    textAlign: TextAlign.center,
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  PlanBButton(
                    label: 'Retry',
                    variant: PlanBButtonVariant.secondary,
                    onPressed: () => ref.invalidate(dumpListSnapshotProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      data: (snapshot) {
        if (snapshot.isCompletelyEmpty) {
          return [
            SliverToBoxAdapter(
              child: _CenteredDumpBody(
                maxWidth: _maxContentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlanBEmptyState(
                      message: 'Nothing logged yet',
                      actionLabel: 'Dump a task',
                      onAction: _focusInput,
                    ),
                    const PlanBFooter(tagline: PlanBFooter.taskDumpTagline),
                  ],
                ),
              ),
            ),
          ];
        }

        return [
          if (snapshot.isActiveEmpty)
            SliverToBoxAdapter(
              child: _CenteredDumpBody(
                maxWidth: _maxContentWidth,
                child: PlanBEmptyState(
                  message: 'Nothing logged yet',
                  actionLabel: 'Dump a task',
                  onAction: _focusInput,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(top: PlanBPrimitives.spacing6),
              sliver: SliverReorderableList(
                key: const Key('dump_active_list'),
                itemCount: snapshot.activeItems.length,
                onReorderItem: (oldIndex, newIndex) => unawaited(
                  _handleReorder(snapshot.activeItems, oldIndex, newIndex),
                ),
                proxyDecorator: (child, index, animation) {
                  return Material(
                    elevation: 4,
                    color: colors.surfaceDefault,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.taskListBorderRadius,
                    ),
                    child: child,
                  );
                },
                itemBuilder: (context, index) {
                  final item = snapshot.activeItems[index];
                  final subtitle = formatDumpAddedSubtitle(
                    item,
                    nowUtc: nowUtc,
                    timeZone: timeZone,
                  );
                  return ReorderableDelayedDragStartListener(
                    key: ValueKey<String>('dump_drag_${item.id}'),
                    index: index,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxContentWidth,
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            PlanBPrimitives.spacing5,
                            0,
                            PlanBPrimitives.spacing5,
                            index < snapshot.activeItems.length - 1
                                ? PlanBPrimitives.spacing2
                                : 0,
                          ),
                          child: DumpItemRow(
                            item: item,
                            addedSubtitle: subtitle,
                            isHighlighted: _highlightedVoiceDumpId == item.id,
                            today: ref.watch(
                              homeClockProvider.select((s) => s.date),
                            ),
                            isEditing: _editingDumpId == item.id,
                            onAddToCalendar: () =>
                                unawaited(_handleAddToCalendar(item)),
                            onStartEdit: () {
                              setState(() {
                                _editingDumpId = item.id;
                              });
                            },
                            onCommitEdit: (nextTitle) =>
                                unawaited(_handleCommitEdit(item, nextTitle)),
                            onCancelEdit: () {
                              setState(() {
                                _editingDumpId = null;
                              });
                            },
                            onDelete: () => unawaited(_handleDelete(item)),
                            onSetDuration: () =>
                                unawaited(_handleSetDuration(item)),
                            onClearDuration: () =>
                                unawaited(_saveDuration(item, null)),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          SliverToBoxAdapter(
            child: _CenteredDumpBody(
              maxWidth: _maxContentWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (snapshot.hasCleared) ...[
                    KeyedSubtree(
                      key: _clearedSectionKey,
                      child: ClearedDumpSection(
                        entries: snapshot.clearedItems,
                        isExpanded: _isClearedExpanded,
                        recurrenceEngine: recurrenceEngine,
                        timeZone: timeZone,
                        onToggleExpanded: () {
                          setState(() {
                            _isClearedExpanded = !_isClearedExpanded;
                          });
                        },
                        onTapEntry: _handleOpenClearedTarget,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing6),
                  ],
                  const PlanBFooter(tagline: PlanBFooter.taskDumpTagline),
                ],
              ),
            ),
          ),
        ];
      },
    );
  }
}

class _TaskDumpPinnedTopBar extends ConsumerWidget {
  const _TaskDumpPinnedTopBar({
    required this.initials,
    required this.showCollapsedCountBadge,
    required this.activeCount,
    required this.onAvatarTap,
  });

  final String initials;
  final bool showCollapsedCountBadge;
  final int activeCount;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final syncState = ref.watch(titleBarSyncIndicatorProvider);

    return ColoredBox(
      key: const Key('dump_pinned_top_bar'),
      color: colors.sectionTaskDump,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBMetrics.headerPaddingX,
            vertical: PlanBMetrics.headerPaddingY,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Task Dump',
                  style: PlanBTypography.h6.copyWith(color: colors.textOnBrand),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showCollapsedCountBadge) ...[
                Container(
                  key: const Key('dump_header_count_pill'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: PlanBPrimitives.spacing3,
                    vertical: PlanBPrimitives.spacing1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.textOnBrand.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.chipSmBorderRadius,
                    ),
                  ),
                  child: Text(
                    '$activeCount',
                    style: PlanBTypography.captionsMedium.copyWith(
                      color: colors.textOnBrand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: PlanBPrimitives.spacing2),
              ],
              PlanBAvatar(
                initials: initials,
                onTap: onAvatarTap,
                invertOnColorHeader: true,
                syncState: syncState,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskDumpHeroBanner extends StatelessWidget {
  const _TaskDumpHeroBanner();

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return ColoredBox(
      key: const Key('dump_hero_banner'),
      color: colors.sectionTaskDump,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing1,
          PlanBPrimitives.spacing5,
          PlanBPrimitives.spacing6,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'A Safehouse for your Unplanned Tasks',
                  style: PlanBTypography.h5.copyWith(
                    color: colors.textOnBrand,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Text(
                  'Save it now. Plan it later!',
                  style: PlanBTypography.bodyMedium.copyWith(
                    color: colors.textOnBrand.withValues(alpha: 0.92),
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

class _CenteredDumpBody extends StatelessWidget {
  const _CenteredDumpBody({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing5,
            vertical: PlanBPrimitives.spacing6,
          ),
          child: child,
        ),
      ),
    );
  }
}

String _resolveInitials(String? profileName, String? authName, String? email) {
  final raw = (profileName?.trim().isNotEmpty ?? false)
      ? profileName!.trim()
      : (authName?.trim().isNotEmpty ?? false)
      ? authName!.trim()
      : (email?.trim() ?? '');
  if (raw.isEmpty) return 'PB';
  final parts = raw
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList(growable: false);
  if (parts.length >= 2) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  final single = parts.first;
  return single.length >= 2
      ? single.substring(0, 2).toUpperCase()
      : single[0].toUpperCase();
}

/// Stacks [children] with the standard card gap.
Widget _spaced(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < children.length; i++) ...[
      if (i > 0) const SizedBox(height: PlanBPrimitives.spacing3),
      children[i],
    ],
  ],
);

class _WideDumpItemTile extends StatelessWidget {
  const _WideDumpItemTile({
    required this.item,
    required this.today,
    required this.subtitle,
    required this.isSelected,
    required this.onSchedule,
    required this.onDelete,
    required this.onSetDuration,
    required this.onClearDuration,
  });

  final DumpTaskModel item;
  final DateTime today;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onSchedule;
  final VoidCallback onDelete;
  final VoidCallback onSetDuration;
  final VoidCallback onClearDuration;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Material(
      color: isSelected
          ? colors.sectionTaskDump.withValues(alpha: theme.isDark ? 0.14 : 0.08)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        side: BorderSide(
          color: isSelected ? colors.sectionTaskDump : colors.borderDefault,
          width: isSelected ? PlanBPrimitives.border3 : PlanBPrimitives.border2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSchedule,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing3,
          ),
          child: Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: PlanBPrimitives.size9,
                color: colors.iconDefault,
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: colors.textDefault,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      dumpRowSubtitle(subtitle, item),
                      style: PlanBTypography.captionsSmRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (item.dueDate != null) ...[
                      const SizedBox(height: PlanBPrimitives.spacing1),
                      DumpByWhenTag(item: item, today: today),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Semantics(
                button: true,
                label: 'Schedule ${item.title}',
                child: Material(
                  color: planBResponsiveCardSurface(theme),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border8,
                    ),
                    side: BorderSide(color: planBResponsiveCardBorder(theme)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: Key('dump_schedule_${item.id}'),
                    onTap: onSchedule,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PlanBMetrics.layoutMinTapTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlanBPrimitives.spacing3,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: PlanBPrimitives.size6,
                              color: colors.iconDefault,
                            ),
                            const SizedBox(width: PlanBPrimitives.spacing1),
                            Text(
                              'Schedule',
                              style: PlanBTypography.captionsSmBold.copyWith(
                                color: colors.textDefault,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing1),
              PlanBOptionsMenu<String>(
                key: Key('dump_wide_menu_${item.id}'),
                items: [
                  PlanBOptionsMenuItem<String>(
                    value: 'duration',
                    label: item.durationMin == null
                        ? 'Set duration'
                        : 'Change duration',
                    icon: Icons.timer_outlined,
                  ),
                  if (item.durationMin != null)
                    const PlanBOptionsMenuItem<String>(
                      value: 'clearDuration',
                      label: 'Clear duration',
                      icon: Icons.timer_off_outlined,
                    ),
                  const PlanBOptionsMenuItem<String>(
                    value: 'delete',
                    label: 'Delete',
                    icon: Icons.delete_outline_rounded,
                    isDestructive: true,
                  ),
                ],
                onSelected: (value) {
                  switch (value) {
                    case 'duration':
                      onSetDuration();
                    case 'clearDuration':
                      onClearDuration();
                    case 'delete':
                      onDelete();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopScheduleDumpPanel extends StatelessWidget {
  const _DesktopScheduleDumpPanel({
    required this.selectedItem,
    required this.onDismiss,
    required this.onScheduled,
  });

  final DumpTaskModel? selectedItem;
  final VoidCallback onDismiss;
  final ValueChanged<DateTime> onScheduled;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    if (selectedItem == null) {
      return PlanBResponsiveCard(
        key: const Key('dump_desktop_schedule_empty_panel'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Schedule dump task',
              style: PlanBTypography.bodyBold.copyWith(
                color: colors.textDefault,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Select any waiting dump task on the left to pick a day, '
              'duration, and label. Once scheduled, it moves to Cleared and '
              'stays linked to the calendar task.',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    return PlanBResponsiveCard(
      key: const Key('dump_desktop_schedule_panel'),
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 740),
        child: CreateEditTaskSheet(
          key: ValueKey<String>('inline_dump_form_${selectedItem!.id}'),
          launchArgs: TaskFormLaunchArgs.create(
            title: selectedItem!.title,
            fromDumpId: selectedItem!.id,
          ),
          embeddedInPanel: true,
          onDismiss: onDismiss,
          onSavedWithDate: onScheduled,
        ),
      ),
    );
  }
}
