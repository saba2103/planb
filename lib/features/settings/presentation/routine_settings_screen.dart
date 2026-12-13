import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_empty_state.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// Daily Routine screen (`/settings/routine`) adapted from Figma
/// `PlanB/Settings-Routine` (`2177:70974`).
///
/// Lists active repeating Fixed `task_series` (including Sleep and onboarding
/// routine items). Tapping any row opens Create/Edit Task in `"All tasks"`
/// scope (`/task/:id/edit?scope=allTasks`).
// PRODUCT-QUESTION: Figma Settings-Routine shows a toggle on each row;
// `task_series` currently has no `is_paused` column, so rows open the series
// editor in `"All tasks"` scope as specified by P09b. Confirm whether a
// persisted pause toggle should be added in a future migration.
class RoutineSettingsScreen extends ConsumerWidget {
  const RoutineSettingsScreen({super.key});

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  void _openEditRoutine(BuildContext context, RoutineSeriesItem item) {
    unawaited(context.push('/task/${item.series.id}/edit?scope=allTasks'));
  }

  void _openAddRoutineTask(BuildContext context) {
    unawaited(context.push('/task/new?repeat=daily'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final initial = ref.watch(currentAvatarInitialProvider);
    final routineAsync = ref.watch(routineOverviewProvider);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Daily Routine',
            avatarInitials: initial,
            onBackPressed: () => _navigateBack(context),
          ),
          Expanded(
            child: routineAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => SettingsScrollBody(
                children: [
                  PlanBEmptyState(
                    message: 'Could not load your daily routine right now.',
                    actionLabel: 'Add Routine Task',
                    onAction: () => _openAddRoutineTask(context),
                  ),
                ],
              ),
              data: (snapshot) {
                return SettingsScrollBody(
                  children: [
                    Text(
                      'These repeat as Fixed tasks and fill your day before '
                      'you plan anything else. Tap any item to edit its '
                      'schedule.',
                      style: PlanBTypography.paragraphSmRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    if (snapshot.isEmpty)
                      PlanBEmptyState(
                        message:
                            'No repeating Fixed tasks yet. Add your sleep, '
                            'meals, or work blocks so every day starts '
                            'pre-filled.',
                        actionLabel: 'Add Routine Task',
                        onAction: () => _openAddRoutineTask(context),
                      )
                    else ...[
                      SettingsSectionGroup(
                        children: [
                          for (var i = 0; i < snapshot.items.length; i++) ...[
                            if (i > 0) const SettingsDivider(),
                            _RoutineSeriesRow(
                              item: snapshot.items[i],
                              onTap: () =>
                                  _openEditRoutine(context, snapshot.items[i]),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing5),
                      Container(
                        key: const Key('routine_weekday_summary_card'),
                        padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                        decoration: BoxDecoration(
                          color: theme.isDark
                              ? colors.surfaceTertiaryLight
                              : colors.surfaceTertiaryLight,
                          borderRadius: BorderRadius.circular(
                            PlanBPrimitives.border10,
                          ),
                          border: Border.all(color: settingsCardBorder(theme)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Routine per weekday',
                                style: PlanBTypography.paragraphSmMedium
                                    .copyWith(color: colors.textSecondary),
                              ),
                            ),
                            const SizedBox(width: PlanBPrimitives.spacing2),
                            Text(
                              snapshot.formattedWeekdayFixed,
                              style: PlanBTypography.bodyBold.copyWith(
                                color: colors.semanticFixed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing3,
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing5,
                  ),
                  child: PlanBButton(
                    key: const Key('routine_add_task_button'),
                    label: 'Add Routine Task',
                    expand: true,
                    onPressed: () => _openAddRoutineTask(context),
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

class _RoutineSeriesRow extends StatelessWidget {
  const _RoutineSeriesRow({required this.item, required this.onTap});

  final RoutineSeriesItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final swatch = LabelColour.resolveOrNoLabel(
      item.label?.colourKey,
      theme.brightness,
    );
    final subtitle = item.crossesMidnight
        ? '${item.timeAndRepeatSubtitle}\nCounts on the next day'
        : item.timeAndRepeatSubtitle;

    return SettingsRowTile(
      key: Key('routine_row_${item.series.id}'),
      leading: Container(
        width: PlanBPrimitives.size6,
        height: PlanBPrimitives.size6,
        decoration: BoxDecoration(
          color: swatch,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
        ),
      ),
      title: item.series.title,
      subtitle: subtitle,
      showChevron: true,
      semanticLabel: 'Edit routine task ${item.series.title}',
      onTap: onTap,
    );
  }
}
