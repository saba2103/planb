import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/presentation/cleared_dump_section.dart';
import 'package:planb/features/task_dump/presentation/dump_input_bar.dart';
import 'package:planb/features/task_dump/presentation/dump_item_row.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/voice_dump_sheet.dart';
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
  });

  final double initialScrollOffset;
  final String? initialInputText;
  final bool initialInputFocused;
  final bool initialClearedExpanded;
  final String? initialHighlightedVoiceDumpId;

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
  late bool _isClearedExpanded;
  String? _highlightedVoiceDumpId;
  bool _isHeaderCollapsed = false;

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
    _inputFocusNode = FocusNode();
    if (widget.initialInputFocused) {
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
    _inputFocusNode.dispose();
    super.dispose();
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
          .addDumpTask(title: text);
      if (!mounted || created == null) return;
      _inputController.clear();
      setState(() {
        _highlightedVoiceDumpId = null;
      });
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't save dump task. Try again.");
    }
  }

  Future<void> _handleOpenVoiceDump() async {
    final outcome = await showPlanBAdaptiveSheet<VoiceDumpSheetOutcome>(
      context: context,
      builder: (_) => const VoiceDumpSheet(),
    );
    if (!mounted || outcome == null) return;

    switch (outcome) {
      case VoiceDumpTypeInsteadOutcome():
        _focusInput();
      case VoiceDumpSavedOutcome(:final title):
        try {
          final created = await ref
              .read(taskDumpActionsControllerProvider.notifier)
              .addDumpTask(title: title, source: DumpTaskSource.voice);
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
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'title': item.title,
        'fromDump': item.id,
      },
    );
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final scheduledDate = await router.push<DateTime?>(uri.toString());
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
    final colors = context.planBColors;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final initials = _resolveInitials(
      profile?.displayName,
      authUser?.displayName,
      authUser?.email,
    );
    final timeZone = DayPolicy.fromProfile(profile).timeZone;
    final nowUtc = ref.watch(clockProvider).nowUtc();
    final snapshotAsync = ref.watch(dumpListSnapshotProvider);
    final voiceAvailable = ref.watch(voiceAvailableProvider);
    final canSubmit = _inputController.text.trim().isNotEmpty;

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
                ..._buildBodySlivers(
                  context: context,
                  snapshotAsync: snapshotAsync,
                  nowUtc: nowUtc,
                  timeZone: timeZone,
                ),
              ],
            ),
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
