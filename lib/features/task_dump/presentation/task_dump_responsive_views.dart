import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/voice_dump_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Compact live Task Dump companion card paired beside Todos on Tablet
/// (`PlanB/Tablet-TodoDump` `2184:75690`).
class TabletCompanionDumpCard extends ConsumerStatefulWidget {
  const TabletCompanionDumpCard({super.key});

  @override
  ConsumerState<TabletCompanionDumpCard> createState() =>
      _TabletCompanionDumpCardState();
}

class _TabletCompanionDumpCardState
    extends ConsumerState<TabletCompanionDumpCard> {
  final TextEditingController _controller = TextEditingController();
  bool _clearedExpanded = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final created = await ref
        .read(taskDumpActionsControllerProvider.notifier)
        .addDumpTask(title: text);
    if (mounted && created != null) {
      _controller.clear();
      setState(() {});
    }
  }

  Future<void> _openVoice() async {
    final outcome = await showPlanBAdaptiveSheet<VoiceDumpSheetOutcome>(
      context: context,
      builder: (_) => const VoiceDumpSheet(),
    );
    if (!mounted || outcome == null) return;
    if (outcome is VoiceDumpSavedOutcome) {
      await ref
          .read(taskDumpActionsControllerProvider.notifier)
          .addDumpTask(title: outcome.title, source: DumpTaskSource.voice);
    }
  }

  void _scheduleItem(DumpTaskModel item) {
    final uri = Uri(
      path: '/task/new',
      queryParameters: <String, String>{
        'title': item.title,
        'fromDump': item.id,
      },
    );
    unawaited(context.push(uri.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final timeZone = DayPolicy.fromProfile(profile).timeZone;
    final nowUtc = ref.watch(clockProvider).nowUtc();
    final voiceAvailable = ref.watch(voiceAvailableProvider);
    final snapshot = ref.watch(dumpListSnapshotProvider).asData?.value;
    final activeCount = snapshot?.activeCount ?? 0;
    final clearedCount = snapshot?.clearedCount ?? 0;

    return PlanBResponsiveCard(
      key: const Key('tablet_companion_dump_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Task Dump',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              Text(
                '$activeCount waiting \u00B7 $clearedCount cleared',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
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
                    key: const Key('tablet_companion_dump_input'),
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => unawaited(_submit()),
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
                        onTap: () => unawaited(_openVoice()),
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
          const SizedBox(height: PlanBPrimitives.spacing4),
          if (snapshot == null || snapshot.activeItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing3,
              ),
              child: Text(
                'Nothing waiting in Task Dump.',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            for (var i = 0; i < snapshot.activeItems.length; i++) ...[
              if (i > 0)
                Divider(
                  height: PlanBPrimitives.spacing4,
                  color: colors.borderDefault,
                ),
              _CompanionDumpRow(
                item: snapshot.activeItems[i],
                subtitle: formatDumpAddedSubtitle(
                  snapshot.activeItems[i],
                  nowUtc: nowUtc,
                  timeZone: timeZone,
                ),
                onSchedule: () => _scheduleItem(snapshot.activeItems[i]),
              ),
            ],
          if (clearedCount > 0) ...[
            const SizedBox(height: PlanBPrimitives.spacing4),
            InkWell(
              onTap: () => setState(() => _clearedExpanded = !_clearedExpanded),
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: PlanBPrimitives.spacing2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'CLEARED \u00B7 $clearedCount',
                        style: PlanBTypography.captionsSmBold.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    Icon(
                      _clearedExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: PlanBPrimitives.size9,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (_clearedExpanded)
              for (final entry in snapshot!.clearedItems.take(5))
                Padding(
                  padding: const EdgeInsets.only(top: PlanBPrimitives.spacing2),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: PlanBPrimitives.size7,
                        color: colors.sectionTodo,
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Expanded(
                        child: Text(
                          entry.dumpTask.title,
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textSecondary,
                            decoration: TextDecoration.lineThrough,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

class _CompanionDumpRow extends StatelessWidget {
  const _CompanionDumpRow({
    required this.item,
    required this.subtitle,
    required this.onSchedule,
  });

  final DumpTaskModel item;
  final String subtitle;
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Row(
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
                subtitle,
                style: PlanBTypography.captionsSmRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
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
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              side: BorderSide(color: planBResponsiveCardBorder(theme)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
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
      ],
    );
  }
}
