import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/router/app_shortcuts_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/task_dump/presentation/task_dump_responsive_views.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_filter.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_date_section.dart';
import 'package:planb/features/todo/presentation/todo_input_bar.dart';
import 'package:planb/features/todo/presentation/todo_overdue_banner.dart';
import 'package:planb/features/todo/presentation/todo_progress_card.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';
import 'package:planb/features/todo/presentation/todo_responsive_views.dart';

/// Production Todo tab (`/todo`): quick dated checklists that never count
/// against the 24-hour budget and never appear on Home or Calendar.
class TodoScreen extends ConsumerStatefulWidget {
  const TodoScreen({
    super.key,
    this.initialScrollOffset = 0,
    this.initialInputText,
    this.initialInputFocused = false,
  });

  /// Optional initial scroll offset (used in golden tests for the collapsed
  /// header state).
  final double initialScrollOffset;

  /// Optional pre-filled draft text (used in golden tests for input-filled
  /// state).
  final String? initialInputText;

  /// Whether to focus the bottom input bar on initial mount (used in golden
  /// tests for input-open state).
  final bool initialInputFocused;

  @override
  ConsumerState<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends ConsumerState<TodoScreen>
    with WidgetsBindingObserver {
  late final ScrollController _scrollController;
  late final TextEditingController _inputController;
  late final FocusNode _inputFocusNode;

  final Set<String> _collapsedDates = <String>{};
  final Map<String, GlobalKey> _groupKeys = <String, GlobalKey>{};

  DateTime? _customSelectedDate;
  TodoWhenSlot? _newTodoWhen;
  String? _editingTodoId;
  bool _isHeaderCollapsed = false;
  bool _isDraggingTodo = false;
  TodoDesktopFilter _desktopFilter = TodoDesktopFilter.all;
  int _handledFocusSeq = 0;

  static const double _collapseThreshold = 156;
  static const double _maxContentWidth = 640;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController = ScrollController(
      initialScrollOffset: widget.initialScrollOffset,
    );
    _isHeaderCollapsed = widget.initialScrollOffset >= _collapseThreshold;
    _scrollController.addListener(_handleScroll);

    _inputController = TextEditingController(
      text: widget.initialInputText ?? '',
    );
    _inputFocusNode = FocusNode()..addListener(_handleInputFocusChange);
    final pendingFocusSeq = ref.read(todoFocusRequestProvider);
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
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _inputController.dispose();
    _inputFocusNode
      ..removeListener(_handleInputFocusChange)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(homeClockProvider.notifier).syncWithClock();
    }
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

  void _handleInputFocusChange() {
    if (mounted) setState(() {});
  }

  /// R3 when chips show while the user is adding a todo.
  bool get _showWhenChips =>
      _inputFocusNode.hasFocus ||
      _inputController.text.trim().isNotEmpty ||
      _newTodoWhen != null;

  GlobalKey _keyForGroup(String dateKey) {
    return _groupKeys.putIfAbsent(
      dateKey,
      () => GlobalKey(debugLabel: 'todo_group_$dateKey'),
    );
  }

  DateTime _effectiveSelectedDate(DateTime today) {
    return _customSelectedDate ?? dateOnly(today);
  }

  void _focusInput() {
    _inputFocusNode.requestFocus();
  }

  Future<void> _handleAddTodo(DateTime today) async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final targetDate = _effectiveSelectedDate(today);
    try {
      final created = await ref
          .read(todoActionsControllerProvider.notifier)
          .addTodo(title: text, date: targetDate, whenSlot: _newTodoWhen);
      if (!mounted || created == null) return;
      _inputController.clear();
      setState(() {
        _newTodoWhen = null;
        // Expand the target date group if the user had collapsed it.
        _collapsedDates.remove(formatIsoDate(targetDate));
      });
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't save todo. Try again.");
    }
  }

  Future<void> _handlePickDate(DateTime today) async {
    final current = _effectiveSelectedDate(today);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(current.year, current.month, current.day),
      currentDate: DateTime(today.year, today.month, today.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040, 12, 31),
    );
    if (picked != null && mounted) {
      final normalized = DateTime.utc(picked.year, picked.month, picked.day);
      setState(() {
        _customSelectedDate = isSameCalendarDate(normalized, today)
            ? null
            : normalized;
      });
    }
  }

  Future<void> _handleToggleTodo(TodoModel todo) async {
    try {
      await ref.read(todoActionsControllerProvider.notifier).toggleTodo(todo);
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't update todo. Try again.");
    }
  }

  Future<void> _handleCommitEdit(
    TodoModel todo,
    String nextTitle,
    TodoWhenSlot? whenSlot,
  ) async {
    setState(() {
      _editingTodoId = null;
    });
    try {
      await ref
          .read(todoActionsControllerProvider.notifier)
          .editTodo(todo, title: nextTitle, whenSlot: whenSlot);
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't update todo. Try again.");
    }
  }

  Future<void> _handleDeleteTodo(TodoModel todo) async {
    if (_editingTodoId == todo.id) {
      setState(() {
        _editingTodoId = null;
      });
    }
    try {
      await ref.read(todoActionsControllerProvider.notifier).deleteTodo(todo);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text('Todo deleted'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  unawaited(
                    ref
                        .read(todoActionsControllerProvider.notifier)
                        .restoreTodo(todo.id),
                  );
                },
              ),
            ),
          );
      }
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't delete todo. Try again.");
    }
  }

  Future<void> _handleMoveTodoToDate(
    TodoModel todo,
    DateTime targetDate,
  ) async {
    setState(() {
      _isDraggingTodo = false;
      _collapsedDates.remove(formatIsoDate(targetDate));
    });
    try {
      await ref
          .read(todoActionsControllerProvider.notifier)
          .moveTodoToDate(todo, targetDate);
    } on Object {
      if (!mounted) return;
      _showCalmSnackBar("Couldn't move todo. Try again.");
    }
  }

  void _scrollToOldestOverdue(TodoListSnapshot snapshot) {
    final oldestKeyStr = snapshot.oldestOverdueDateKey;
    if (oldestKeyStr == null) return;

    void scrollNow() {
      if (!mounted) return;
      final groupContext = _groupKeys[oldestKeyStr]?.currentContext;
      if (groupContext != null && groupContext.mounted) {
        Scrollable.ensureVisible(
          groupContext,
          alignment: 0.08,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      } else if (_scrollController.hasClients) {
        unawaited(
          _scrollController
              .animateTo(
                // Overdue groups are pinned at the top of the list.
                _scrollController.position.minScrollExtent,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
              )
              .then((_) {
                if (!mounted) return;
                final retryCtx = _groupKeys[oldestKeyStr]?.currentContext;
                if (retryCtx != null && retryCtx.mounted) {
                  Scrollable.ensureVisible(
                    retryCtx,
                    alignment: 0.08,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                  );
                }
              }),
        );
      }
    }

    if (_collapsedDates.contains(oldestKeyStr)) {
      setState(() {
        _collapsedDates.remove(oldestKeyStr);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollNow());
    } else {
      scrollNow();
    }
  }

  void _showCalmSnackBar(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(todoFocusRequestProvider, (_, next) {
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

    final today = ref.watch(homeClockProvider.select((s) => s.date));
    final snapshotAsync = ref.watch(todoListSnapshotProvider);
    final snapshot = snapshotAsync.asData?.value;
    final selectedDate = _effectiveSelectedDate(today);
    final canSubmit = _inputController.text.trim().isNotEmpty;

    if (windowClass != PlanBWindowClass.phone) {
      return _buildWideTodo(
        context: context,
        isDesktop: windowClass == PlanBWindowClass.desktop,
        today: today,
        selectedDate: selectedDate,
        canSubmit: canSubmit,
        snapshotAsync: snapshotAsync,
      );
    }

    return ColoredBox(
      color: colors.surfaceDefault,
      child: Column(
        children: [
          _TodoPinnedTopBar(
            initials: initials,
            overdueCount: snapshot?.overdueCount ?? 0,
            showCollapsedOverduePill:
                _isHeaderCollapsed && (snapshot?.hasOverdue ?? false),
            onTapOverduePill: snapshot == null
                ? null
                : () => _scrollToOldestOverdue(snapshot),
            onAvatarTap: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                unawaited(router.push('/settings'));
              }
            },
          ),
          Expanded(
            child: CustomScrollView(
              key: const PageStorageKey<String>('todo_tab_scroll'),
              controller: _scrollController,
              slivers: [
                const SliverToBoxAdapter(child: _TodoHeroBanner()),
                ..._buildBodySlivers(context, snapshotAsync, today),
              ],
            ),
          ),
          if (_isDraggingTodo && snapshot != null)
            _QuickDateDropBar(
              today: today,
              tomorrow: addDays(today, 1),
              showToday: !snapshot.groups.any((g) => g.isToday),
              showTomorrow: !snapshot.groups.any((g) => g.isTomorrow),
              onDropToDate: (todo, targetDate) =>
                  unawaited(_handleMoveTodoToDate(todo, targetDate)),
            ),
          TodoInputBar(
            controller: _inputController,
            focusNode: _inputFocusNode,
            today: today,
            selectedDate: selectedDate,
            canSubmit: canSubmit,
            onChanged: (_) => setState(() {}),
            onSelectDate: (nextDate) {
              setState(() {
                _customSelectedDate = isSameCalendarDate(nextDate, today)
                    ? null
                    : dateOnly(nextDate);
              });
            },
            onPickDate: () => unawaited(_handlePickDate(today)),
            onSubmit: () => unawaited(_handleAddTodo(today)),
            whenSlot: _newTodoWhen,
            showWhenChips: _showWhenChips,
            onWhenChanged: (next) => setState(() => _newTodoWhen = next),
          ),
        ],
      ),
    );
  }

  Widget _buildWideTodo({
    required BuildContext context,
    required bool isDesktop,
    required DateTime today,
    required DateTime selectedDate,
    required bool canSubmit,
    required AsyncValue<TodoListSnapshot> snapshotAsync,
  }) {
    final theme = context.planB;
    final colors = theme.colors;
    final snapshot = snapshotAsync.asData?.value;
    final summary = snapshot != null
        ? TodoWeekSummary.fromSnapshot(
            snapshot,
            today: today,
            weekStart: ref.watch(
              currentNudgeSettingsProvider.select((s) => s.weekStart),
            ),
          )
        : const TodoWeekSummary(
            doneCount: 0,
            openCount: 0,
            overdueCount: 0,
            todayDoneCount: 0,
            todayTotalCount: 0,
          );
    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    final desktopSubtitle = summary.overdueCount > 0
        ? '${summary.todayDoneCount} of ${summary.todayTotalCount} done today'
              ' \u00B7 ${summary.overdueCount} overdue'
        : '${summary.todayDoneCount} of ${summary.todayTotalCount} done today';

    final todosCard = PlanBResponsiveCard(
      key: const Key('todo_wide_main_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isDesktop ? 'All todos' : 'Todos',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              Text(
                isDesktop
                    ? 'Grouped by date'
                    : 'Today \u00B7 ${summary.todayDoneCount} of '
                          '${summary.todayTotalCount} done',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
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
                    "Couldn't load your todos",
                    style: PlanBTypography.displayMedium.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing3),
                  PlanBButton(
                    label: 'Retry',
                    variant: PlanBButtonVariant.secondary,
                    onPressed: () => ref.invalidate(todoStreamProvider),
                  ),
                ],
              ),
            ),
            data: (data) {
              final groups = isDesktop
                  ? filterTodoGroups(data, filter: _desktopFilter, today: today)
                  : data.groups;
              if (groups.isEmpty) {
                return PlanBEmptyState(
                  message: _desktopFilter == TodoDesktopFilter.all
                      ? 'Nothing logged yet'
                      : 'No matching todos',
                  actionLabel: 'Add a Todo',
                  onAction: _focusInput,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.todayProgress != null) ...[
                    TodoProgressCard(progress: data.todayProgress!),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                  ],
                  if (!isDesktop &&
                      data.hasOverdue &&
                      data.oldestOverdueDate != null) ...[
                    TodoOverdueBanner(
                      overdueCount: data.overdueCount,
                      oldestOverdueDate: data.oldestOverdueDate!,
                      today: today,
                      onTapShow: () => _scrollToOldestOverdue(data),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                  ],
                  for (var i = 0; i < groups.length; i++) ...[
                    if (i > 0) const SizedBox(height: PlanBPrimitives.spacing5),
                    KeyedSubtree(
                      key: _keyForGroup(groups[i].dateKey),
                      child: TodoDateSection(
                        group: groups[i],
                        today: today,
                        isCollapsed: _collapsedDates.contains(
                          groups[i].dateKey,
                        ),
                        editingTodoId: _editingTodoId,
                        onToggleCollapse: () {
                          final key = groups[i].dateKey;
                          setState(() {
                            if (!_collapsedDates.add(key)) {
                              _collapsedDates.remove(key);
                            }
                          });
                        },
                        onToggleTodoDone: (todo) =>
                            unawaited(_handleToggleTodo(todo)),
                        onStartEditTodo: (todo) {
                          setState(() => _editingTodoId = todo.id);
                        },
                        onCommitEditTodo: (todo, nextTitle, whenSlot) =>
                            unawaited(
                              _handleCommitEdit(todo, nextTitle, whenSlot),
                            ),
                        onCancelEditTodo: () {
                          setState(() => _editingTodoId = null);
                        },
                        onDeleteTodo: (todo) =>
                            unawaited(_handleDeleteTodo(todo)),
                        onDropTodo: (todo) => unawaited(
                          _handleMoveTodoToDate(todo, groups[i].date),
                        ),
                        onDragStarted: () {
                          if (!_isDraggingTodo) {
                            setState(() => _isDraggingTodo = true);
                          }
                        },
                        onDragEnded: () {
                          if (_isDraggingTodo) {
                            setState(() => _isDraggingTodo = false);
                          }
                        },
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          TodoInputBar(
            controller: _inputController,
            focusNode: _inputFocusNode,
            today: today,
            selectedDate: selectedDate,
            canSubmit: canSubmit,
            onChanged: (_) => setState(() {}),
            onSelectDate: (nextDate) {
              setState(() {
                _customSelectedDate = isSameCalendarDate(nextDate, today)
                    ? null
                    : dateOnly(nextDate);
              });
            },
            onPickDate: () => unawaited(_handlePickDate(today)),
            onSubmit: () => unawaited(_handleAddTodo(today)),
            whenSlot: _newTodoWhen,
            showWhenChips: _showWhenChips,
            onWhenChanged: (next) => setState(() => _newTodoWhen = next),
          ),
        ],
      ),
    );

    return ColoredBox(
      color: planBResponsiveCanvasColor(theme),
      child: SafeArea(
        left: false,
        child: ListView(
          key: const PageStorageKey<String>('todo_tab_scroll'),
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
                      title: isDesktop ? 'Todo' : 'Todo & Task Dump',
                      subtitle: isDesktop
                          ? desktopSubtitle
                          : 'Quick checklists and unplanned tasks, '
                                'side by side',
                      primaryActionLabel: isDesktop ? 'Add Todo' : null,
                      onPrimaryAction: isDesktop ? _focusInput : null,
                      onNotificationsTap: () =>
                          unawaited(context.push('/settings')),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumn = constraints.maxWidth >= 560;
                        final rightPane = isDesktop
                            ? TodoDesktopSideRail(
                                selectedFilter: _desktopFilter,
                                summary: summary,
                                onSelectFilter: (next) => setState(() {
                                  _desktopFilter = next;
                                }),
                              )
                            : const TabletCompanionDumpCard();

                        if (!twoColumn) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              todosCard,
                              const SizedBox(height: PlanBPrimitives.spacing5),
                              rightPane,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: isDesktop ? 7 : 1, child: todosCard),
                            const SizedBox(width: PlanBPrimitives.spacing5),
                            Expanded(flex: isDesktop ? 4 : 1, child: rightPane),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing4),
                    const PlanBFooter(tagline: PlanBFooter.todoTagline),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBodySlivers(
    BuildContext context,
    AsyncValue<TodoListSnapshot> snapshotAsync,
    DateTime today,
  ) {
    final colors = context.planBColors;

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
          child: _CenteredTodoBody(
            maxWidth: _maxContentWidth,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Couldn't load your todos",
                    textAlign: TextAlign.center,
                    style: PlanBTypography.displayMedium.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Text(
                    'Your local checklist will appear here once ready.',
                    textAlign: TextAlign.center,
                    style: PlanBTypography.bodyRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  PlanBButton(
                    label: 'Retry',
                    variant: PlanBButtonVariant.secondary,
                    onPressed: () => ref.invalidate(todoStreamProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      data: (snapshot) {
        if (snapshot.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: _CenteredTodoBody(
                maxWidth: _maxContentWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlanBEmptyState(
                      message: 'Nothing logged yet',
                      actionLabel: 'Add a Todo',
                      onAction: _focusInput,
                    ),
                    const PlanBFooter(tagline: PlanBFooter.todoTagline),
                  ],
                ),
              ),
            ),
          ];
        }

        return [
          SliverToBoxAdapter(
            child: _CenteredTodoBody(
              maxWidth: _maxContentWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (snapshot.todayProgress != null) ...[
                    TodoProgressCard(progress: snapshot.todayProgress!),
                    const SizedBox(height: PlanBPrimitives.spacing6),
                  ],
                  if (snapshot.hasOverdue &&
                      snapshot.oldestOverdueDate != null) ...[
                    TodoOverdueBanner(
                      overdueCount: snapshot.overdueCount,
                      oldestOverdueDate: snapshot.oldestOverdueDate!,
                      today: today,
                      onTapShow: () => _scrollToOldestOverdue(snapshot),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing6),
                  ],
                  for (var i = 0; i < snapshot.groups.length; i++) ...[
                    if (i > 0) const SizedBox(height: PlanBPrimitives.spacing6),
                    KeyedSubtree(
                      key: _keyForGroup(snapshot.groups[i].dateKey),
                      child: TodoDateSection(
                        group: snapshot.groups[i],
                        today: today,
                        isCollapsed: _collapsedDates.contains(
                          snapshot.groups[i].dateKey,
                        ),
                        editingTodoId: _editingTodoId,
                        onToggleCollapse: () {
                          final key = snapshot.groups[i].dateKey;
                          setState(() {
                            if (!_collapsedDates.add(key)) {
                              _collapsedDates.remove(key);
                            }
                          });
                        },
                        onToggleTodoDone: (todo) =>
                            unawaited(_handleToggleTodo(todo)),
                        onStartEditTodo: (todo) {
                          setState(() {
                            _editingTodoId = todo.id;
                          });
                        },
                        onCommitEditTodo: (todo, nextTitle, whenSlot) =>
                            unawaited(
                              _handleCommitEdit(todo, nextTitle, whenSlot),
                            ),
                        onCancelEditTodo: () {
                          setState(() {
                            _editingTodoId = null;
                          });
                        },
                        onDeleteTodo: (todo) =>
                            unawaited(_handleDeleteTodo(todo)),
                        onDropTodo: (todo) => unawaited(
                          _handleMoveTodoToDate(todo, snapshot.groups[i].date),
                        ),
                        onDragStarted: () {
                          if (!_isDraggingTodo) {
                            setState(() {
                              _isDraggingTodo = true;
                            });
                          }
                        },
                        onDragEnded: () {
                          if (_isDraggingTodo) {
                            setState(() {
                              _isDraggingTodo = false;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: PlanBPrimitives.spacing6),
                  const PlanBFooter(tagline: PlanBFooter.todoTagline),
                ],
              ),
            ),
          ),
        ];
      },
    );
  }
}

class _TodoPinnedTopBar extends ConsumerWidget {
  const _TodoPinnedTopBar({
    required this.initials,
    required this.overdueCount,
    required this.showCollapsedOverduePill,
    required this.onTapOverduePill,
    required this.onAvatarTap,
  });

  final String initials;
  final int overdueCount;
  final bool showCollapsedOverduePill;
  final VoidCallback? onTapOverduePill;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final syncState = ref.watch(titleBarSyncIndicatorProvider);

    return ColoredBox(
      key: const Key('todo_pinned_top_bar'),
      color: colors.sectionTodo,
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
                  'Todo',
                  style: PlanBTypography.h6.copyWith(color: colors.textOnBrand),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showCollapsedOverduePill &&
                  overdueCount > 0 &&
                  onTapOverduePill != null) ...[
                Semantics(
                  button: true,
                  label: '$overdueCount overdue. Tap to view.',
                  child: InkWell(
                    key: const Key('todo_header_overdue_pill'),
                    onTap: onTapOverduePill,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.chipSmBorderRadius,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PlanBMetrics.layoutMinTapTarget,
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: PlanBPrimitives.spacing3,
                            vertical: PlanBPrimitives.spacing1,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceError,
                            borderRadius: BorderRadius.circular(
                              PlanBMetrics.chipSmBorderRadius,
                            ),
                          ),
                          child: Text(
                            '$overdueCount overdue',
                            style: PlanBTypography.captionsMedium.copyWith(
                              color: colors.textOnBrand,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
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

class _TodoHeroBanner extends StatelessWidget {
  const _TodoHeroBanner();

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return ColoredBox(
      key: const Key('todo_hero_banner'),
      color: colors.sectionTodo,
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
            constraints: const BoxConstraints(maxWidth: 310),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'All Your Simple Todos In One Place',
                  style: PlanBTypography.h5.copyWith(
                    color: colors.textOnBrand,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Text(
                  'Quick checklists to lighten your day!',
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

class _QuickDateDropBar extends StatelessWidget {
  const _QuickDateDropBar({
    required this.today,
    required this.tomorrow,
    required this.showToday,
    required this.showTomorrow,
    required this.onDropToDate,
  });

  final DateTime today;
  final DateTime tomorrow;
  final bool showToday;
  final bool showTomorrow;
  final void Function(TodoModel todo, DateTime targetDate) onDropToDate;

  @override
  Widget build(BuildContext context) {
    if (!showToday && !showTomorrow) return const SizedBox.shrink();
    final colors = context.planBColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border(top: BorderSide(color: colors.borderDefault)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PlanBPrimitives.spacing5,
          vertical: PlanBPrimitives.spacing2,
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: PlanBPrimitives.spacing2,
          runSpacing: PlanBPrimitives.spacing2,
          children: [
            if (showToday)
              _QuickDropChip(
                key: const Key('todo_quick_drop_today'),
                label: 'Move to Today',
                targetDate: today,
                onDrop: (todo) => onDropToDate(todo, today),
              ),
            if (showTomorrow)
              _QuickDropChip(
                key: const Key('todo_quick_drop_tomorrow'),
                label: 'Move to Tomorrow',
                targetDate: tomorrow,
                onDrop: (todo) => onDropToDate(todo, tomorrow),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickDropChip extends StatelessWidget {
  const _QuickDropChip({
    required this.label,
    required this.targetDate,
    required this.onDrop,
    super.key,
  });

  final String label;
  final DateTime targetDate;
  final ValueChanged<TodoModel> onDrop;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return DragTarget<TodoModel>(
      onWillAcceptWithDetails: (details) =>
          !isSameCalendarDate(details.data.date, targetDate),
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidateData, _) {
        final hovered = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBPrimitives.spacing3,
            vertical: PlanBPrimitives.spacing2,
          ),
          decoration: BoxDecoration(
            color: hovered
                ? colors.sectionTodo.withValues(alpha: 0.16)
                : colors.surfaceTertiaryLight,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.chipSmBorderRadius,
            ),
            border: Border.all(
              color: hovered ? colors.sectionTodo : colors.borderTertiaryLight,
            ),
          ),
          child: Text(
            label,
            style: PlanBTypography.captionsMedium.copyWith(
              color: hovered ? colors.sectionTodo : colors.textDefault,
            ),
          ),
        );
      },
    );
  }
}

class _CenteredTodoBody extends StatelessWidget {
  const _CenteredTodoBody({required this.maxWidth, required this.child});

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

String _resolveInitials(
  String? profileName,
  String? authName,
  String? authEmail,
) {
  final raw = (profileName ?? authName ?? authEmail ?? 'S').trim();
  if (raw.isEmpty) return 'S';
  final parts = raw.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return raw[0].toUpperCase();
}
