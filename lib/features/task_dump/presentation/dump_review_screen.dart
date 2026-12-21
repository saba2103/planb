import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_widgets.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';

/// Review & place flow (`/dump/review?scope=today|week`): steps through
/// waiting dump tasks, fitting ones first, then by due date. Each can be
/// placed (existing convert-to-task flow, which clears and links the dump
/// task), kept for later, or deleted.
///
/// The queue is fixed when the flow opens, so placing or deleting doesn't
/// reshuffle what's left.
class DumpReviewScreen extends ConsumerStatefulWidget {
  const DumpReviewScreen({this.scope = DumpReviewScope.today, super.key});

  final DumpReviewScope scope;

  @override
  ConsumerState<DumpReviewScreen> createState() => _DumpReviewScreenState();
}

class _DumpReviewScreenState extends ConsumerState<DumpReviewScreen> {
  List<String>? _queueIds;
  int _index = 0;
  int _placed = 0;
  int _kept = 0;
  int _deleted = 0;

  void _next() => setState(() => _index += 1);

  Future<void> _place(DumpTaskModel item, DumpReviewSummary summary) async {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final today = ref.read(homeClockProvider).date;
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'title': item.title,
        'fromDump': item.id,
        if (widget.scope == DumpReviewScope.today && summary.fits(item))
          'date': formatIsoDate(today),
      },
    );
    final scheduled = await router.push<DateTime?>(uri.toString());
    if (!mounted || scheduled == null) return;
    setState(() {
      _placed += 1;
      _index += 1;
    });
    _snack('Added to ${formatDumpShortWeekdayDate(scheduled)}');
  }

  void _keep() {
    _kept += 1;
    _next();
  }

  Future<void> _delete(DumpTaskModel item) async {
    final actions = ref.read(taskDumpActionsControllerProvider.notifier);
    try {
      await actions.deleteDumpTask(item);
    } on Object {
      _snack("Couldn't delete dump task. Try again.");
      return;
    }
    if (!mounted) return;
    setState(() {
      _deleted += 1;
      _index += 1;
    });
    _snack(
      'Dump task deleted',
      actionLabel: 'Undo',
      onAction: () => unawaited(actions.restoreDumpTask(item.id)),
    );
  }

  void _snack(String message, {String? actionLabel, VoidCallback? onAction}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: actionLabel == null || onAction == null
              ? null
              : SnackBarAction(label: actionLabel, onPressed: onAction),
        ),
      );
  }

  void _close() {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go('/dump');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final summary = ref.watch(dumpReviewSummaryProvider(widget.scope));
    final active = ref.watch(
      dumpListSnapshotProvider.select((s) => s.asData?.value.activeItems),
    );

    // Fix the queue only once task history has loaded, so fit order is real.
    final tasksLoading =
        ref.watch(dumpReviewTasksProvider).isLoading ||
        (widget.scope == DumpReviewScope.week &&
            ref.watch(homeWeekTasksProvider).isLoading);

    Widget body;
    if (summary == null ||
        active == null ||
        (_queueIds == null && tasksLoading)) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final ids = _queueIds ??= [for (final t in summary.queue) t.id];
      // Skip tasks placed or deleted elsewhere since the flow opened.
      var i = _index;
      while (i < ids.length && findWaitingDumpTask(active, ids[i]) == null) {
        i += 1;
      }
      _index = i;
      body = i >= ids.length
          ? _DoneView(
              placed: _placed,
              kept: _kept,
              deleted: _deleted,
              onClose: _close,
            )
          : _StepView(
              item: findWaitingDumpTask(active, ids[i])!,
              position: i + 1,
              total: ids.length,
              summary: summary,
              onPlace: (item) => unawaited(_place(item, summary)),
              onKeep: _keep,
              onDelete: (item) => unawaited(_delete(item)),
            );
    }

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: widget.scope == DumpReviewScope.week
                ? 'Plan my week'
                : 'Review & place',
            tone: PlanBTitleBarTone.orange,
            onBackPressed: _close,
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _StepView extends ConsumerWidget {
  const _StepView({
    required this.item,
    required this.position,
    required this.total,
    required this.summary,
    required this.onPlace,
    required this.onKeep,
    required this.onDelete,
  });

  final DumpTaskModel item;
  final int position;
  final int total;
  final DumpReviewSummary summary;
  final ValueChanged<DumpTaskModel> onPlace;
  final VoidCallback onKeep;
  final ValueChanged<DumpTaskModel> onDelete;

  String? _fitLine() {
    if (!summary.fits(item)) return null;
    final slot = summary.slot;
    if (summary.scope == DumpReviewScope.week) {
      return 'Fits into this week’s free time';
    }
    if (slot == null) return null;
    final range = formatTimeRange(slot.startMinute, slot.endMinute);
    return 'Fits today’s free slot ($range)';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final today = ref.watch(homeClockProvider.select((s) => s.date));
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final subtitle = formatDumpAddedSubtitle(
      item,
      nowUtc: ref.watch(clockProvider).nowUtc(),
      timeZone: DayPolicy.fromProfile(profile).timeZone,
    );
    final fitLine = _fitLine();
    final whenSlot = item.whenSlot;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          key: const Key('dump_review_step'),
          padding: const EdgeInsets.all(PlanBPrimitives.spacing5),
          children: [
            Text(
              'Dump task $position of $total',
              key: const Key('dump_review_progress'),
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            Container(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
              decoration: BoxDecoration(
                border: Border.all(color: colors.borderDefault),
                borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    key: const Key('dump_review_title'),
                    style: PlanBTypography.h6.copyWith(
                      color: colors.textDefault,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing1),
                  Text(
                    subtitle,
                    style: PlanBTypography.paragraphSmRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (whenSlot != null || item.dueDate != null) ...[
                    const SizedBox(height: PlanBPrimitives.spacing2),
                    Wrap(
                      spacing: PlanBPrimitives.spacing2,
                      runSpacing: PlanBPrimitives.spacing1,
                      children: [
                        if (whenSlot != null)
                          Text(
                            dumpWhenCaptureLabel(whenSlot),
                            style: PlanBTypography.captionsSmMedium.copyWith(
                              color: colors.textDefault,
                            ),
                          ),
                        DumpByWhenTag(item: item, today: today),
                      ],
                    ),
                  ],
                  if (fitLine != null) ...[
                    const SizedBox(height: PlanBPrimitives.spacing2),
                    Text(
                      fitLine,
                      key: const Key('dump_review_fit_line'),
                      style: PlanBTypography.captionsMedium.copyWith(
                        color: colors.textDefault,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PlanBButton(
              key: const Key('dump_review_place'),
              label: 'Place on a date',
              leadingIcon: Icons.edit_calendar_outlined,
              expand: true,
              onPressed: () => onPlace(item),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            PlanBButton(
              key: const Key('dump_review_keep'),
              label: 'Keep for later',
              variant: PlanBButtonVariant.secondary,
              expand: true,
              onPressed: onKeep,
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            PlanBButton(
              key: const Key('dump_review_delete'),
              label: 'Delete',
              variant: PlanBButtonVariant.ghost,
              expand: true,
              onPressed: () => onDelete(item),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneView extends StatelessWidget {
  const _DoneView({
    required this.placed,
    required this.kept,
    required this.deleted,
    required this.onClose,
  });

  final int placed;
  final int kept;
  final int deleted;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final parts = [
      if (placed > 0) '$placed placed',
      if (kept > 0) '$kept kept for later',
      if (deleted > 0) '$deleted deleted',
    ];
    return Center(
      child: Padding(
        key: const Key('dump_review_done'),
        padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'All reviewed',
              style: PlanBTypography.h6.copyWith(color: colors.textDefault),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              parts.isEmpty
                  ? 'No dump tasks are waiting.'
                  : '${parts.join(' · ')}.',
              textAlign: TextAlign.center,
              style: PlanBTypography.bodyRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing5),
            PlanBButton(
              key: const Key('dump_review_close'),
              label: 'Back to Task Dump',
              variant: PlanBButtonVariant.secondary,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
