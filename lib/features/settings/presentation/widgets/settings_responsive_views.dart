import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_empty_state.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';
import 'package:planb/core/widgets/planb_options_menu.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/label_editor_sheet.dart';
import 'package:planb/features/settings/presentation/widgets/notifications_settings_card.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';

/// Active right-hand detail panel in Tablet & Desktop Settings master-detail.
enum SettingsDetailSection {
  labels,
  routine,
  appearance,
  notifications,
  nudges,
}

/// Wraps Settings on Tablet & Desktop (`>= 600 px`) with [PlanBNavRail] or
/// [PlanBSideNav] (with `Settings` highlighted) so navigation chrome stays
/// consistent with Figma `PlanB/Tablet-Settings` (`2184:76313`) and
/// `PlanB/Desktop-Settings` (`2186:75550`).
class SettingsResponsiveChrome extends ConsumerWidget {
  const SettingsResponsiveChrome({
    required this.profile,
    required this.child,
    super.key,
  });

  final SettingsProfileSummary profile;
  final Widget child;

  void _goToTab(BuildContext context, int index) {
    final tab = PlanBNavTab.values[index];
    context.go(tab.route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowClass = context.planBWindowClass;
    final todoOverdueCount =
        ref.watch(todoListSnapshotProvider).asData?.value.overdueCount ?? 0;
    final dumpActiveCount =
        ref.watch(activeDumpTaskCountProvider).asData?.value ?? 0;

    Widget sideNav;
    if (windowClass == PlanBWindowClass.desktop) {
      final clock = ref.watch(clockProvider);
      final policy = ref.watch(homeDayPolicyProvider);
      final tickEnabled = ref.watch(homeLiveTickerEnabledProvider);

      sideNav = PlanBSideNav(
        currentIndex: -1,
        isSettingsSelected: true,
        onSelect: (index) => _goToTab(context, index),
        onSettingsTap: () {},
        onNewTask: () => unawaited(context.push('/task/new')),
        onProfileTap: () {},
        userName: profile.displayName,
        accountSubtitle: profile.providerLabel,
        avatarInitials: profile.initial,
        todoOverdueCount: todoOverdueCount,
        dumpActiveCount: dumpActiveCount,
        countdownWidget: HomeCountdownClock(
          clock: clock,
          policy: policy,
          tickEnabled: tickEnabled,
          textAlign: TextAlign.left,
          textColor: PlanBPrimitives.primaryNeutral0,
          boundaryKey: const Key('side_nav_countdown_repaint_boundary'),
          valueKey: const Key('side_nav_countdown_value'),
          onMidnightCrossed: () {
            ref.read(homeClockProvider.notifier).syncWithClock();
          },
        ),
      );
    } else {
      sideNav = PlanBNavRail(
        currentIndex: -1,
        isSettingsSelected: true,
        onSelect: (index) => _goToTab(context, index),
        onSettingsTap: () {},
        onNewTask: () => unawaited(context.push('/task/new')),
        onAvatarTap: () {},
        avatarInitials: profile.initial,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          sideNav,
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Inline Labels management card for Tablet & Desktop Settings detail pane,
/// matching Figma `PlanB/Desktop-Settings` (`2186:75550`).
class SettingsLabelsDetailCard extends ConsumerWidget {
  const SettingsLabelsDetailCard({super.key});

  Future<void> _openCreateLabel(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(settingsActionsControllerProvider.notifier);
    await showLabelEditorSheet(
      context,
      onSave: ({required name, required colour}) async {
        final result = await actions.createLabel(name: name, colour: colour);
        return result.error;
      },
    );
  }

  Future<void> _openEditLabel(
    BuildContext context,
    WidgetRef ref,
    LabelWithCount item,
  ) async {
    final actions = ref.read(settingsActionsControllerProvider.notifier);
    await showLabelEditorSheet(
      context,
      existingLabel: item.label,
      onSave: ({required name, required colour}) async {
        final result = await actions.updateLabel(
          existingLabel: item.label,
          name: name,
          colour: colour,
        );
        return result.error;
      },
    );
  }

  Future<void> _confirmDeleteLabel(
    BuildContext context,
    WidgetRef ref,
    LabelWithCount item,
  ) async {
    final confirmed = await showDeleteLabelConfirmDialog(
      context,
      labelName: item.label.name,
      taskCount: item.taskCount,
    );
    if (!confirmed || !context.mounted) return;
    final error = await ref
        .read(settingsActionsControllerProvider.notifier)
        .deleteLabel(item.label.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final labelsAsync = ref.watch(labelsWithCountsProvider);

    return PlanBResponsiveCard(
      key: const Key('settings_detail_labels_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Labels',
                      style: PlanBTypography.h6.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      'Each label owns its colour. Tasks pick a label, '
                      'never a colour.',
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              PlanBButton(
                label: 'New label',
                leadingIcon: Icons.add_rounded,
                compact: true,
                onPressed: () => unawaited(_openCreateLabel(context, ref)),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing5),
          labelsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(PlanBPrimitives.spacing6),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => PlanBEmptyState(
              message: 'Could not load labels right now.',
              actionLabel: 'New label',
              onAction: () => unawaited(_openCreateLabel(context, ref)),
            ),
            data: (items) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SettingsDivider(),
                    _DetailLabelRow(
                      item: items[i],
                      onEdit: () =>
                          unawaited(_openEditLabel(context, ref, items[i])),
                      onDelete: () => unawaited(
                        _confirmDeleteLabel(context, ref, items[i]),
                      ),
                    ),
                  ],
                  if (items.isNotEmpty) const SettingsDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: PlanBPrimitives.spacing3,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: PlanBPrimitives.size11,
                          height: PlanBPrimitives.size11,
                          decoration: BoxDecoration(
                            color: colors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(
                              PlanBPrimitives.border8,
                            ),
                          ),
                        ),
                        const SizedBox(width: PlanBPrimitives.spacing3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'No label',
                                style: PlanBTypography.bodyMedium.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                              Text(
                                'Subtle grey \u00B7 default',
                                style: PlanBTypography.captionsSmRegular
                                    .copyWith(color: colors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DetailLabelRow extends StatelessWidget {
  const _DetailLabelRow({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final LabelWithCount item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final swatchColor = LabelColour.resolveOrNoLabel(
      item.label.colourKey,
      theme.brightness,
    );
    final countLabel = item.taskCount == 1
        ? '1 task'
        : '${item.taskCount} tasks';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PlanBPrimitives.spacing3),
      child: Row(
        children: [
          Container(
            width: PlanBPrimitives.size11,
            height: PlanBPrimitives.size11,
            decoration: BoxDecoration(
              color: swatchColor,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label.name,
                  style: PlanBTypography.bodySemiBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
                Text(
                  countLabel,
                  style: PlanBTypography.captionsSmRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Edit ${item.label.name}',
            child: IconButton(
              onPressed: onEdit,
              icon: Icon(
                Icons.edit_outlined,
                size: PlanBPrimitives.size8,
                color: colors.textSecondary,
              ),
            ),
          ),
          PlanBOptionsMenu<String>(
            items: const [
              PlanBOptionsMenuItem<String>(
                value: 'edit',
                label: 'Edit',
                icon: Icons.edit_outlined,
              ),
              PlanBOptionsMenuItem<String>(
                value: 'delete',
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                isDestructive: true,
              ),
            ],
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
          ),
        ],
      ),
    );
  }
}

/// Inline Appearance card with Light & Dark visual previews for Tablet &
/// Desktop Settings, matching Figma `PlanB/Tablet-Settings` (`2184:76313`).
class SettingsAppearanceDetailCard extends ConsumerWidget {
  const SettingsAppearanceDetailCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final selected = ref.watch(activeThemePreferenceProvider);
    final actions = ref.read(settingsActionsControllerProvider.notifier);

    return PlanBResponsiveCard(
      key: const Key('settings_detail_appearance_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Appearance',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Text(
            'Theme',
            style: PlanBTypography.bodySemiBold.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Container(
            padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
            decoration: BoxDecoration(
              color: theme.isDark
                  ? colors.surfaceDefault
                  : colors.surfaceTertiaryLight,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
            ),
            child: Row(
              children: [
                for (final pref in ThemePreference.values)
                  Expanded(
                    child: _AppearanceSegment(
                      preference: pref,
                      selected: pref == selected,
                      onTap: () => unawaited(actions.setThemePreference(pref)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Row(
            children: [
              Expanded(
                child: _MiniThemePreviewCard(
                  label: 'Light',
                  darkCanvas: false,
                  selected: selected == ThemePreference.light,
                  onTap: () => unawaited(
                    actions.setThemePreference(ThemePreference.light),
                  ),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing4),
              Expanded(
                child: _MiniThemePreviewCard(
                  label: 'Dark',
                  darkCanvas: true,
                  selected: selected == ThemePreference.dark,
                  onTap: () => unawaited(
                    actions.setThemePreference(ThemePreference.dark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          Text(
            'Labels keep their colours in both themes. System follows your '
            'device.',
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceSegment extends StatelessWidget {
  const _AppearanceSegment({
    required this.preference,
    required this.selected,
    required this.onTap,
  });

  final ThemePreference preference;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final icon = switch (preference) {
      ThemePreference.light => Icons.wb_sunny_outlined,
      ThemePreference.dark => Icons.dark_mode_outlined,
      ThemePreference.system => Icons.smartphone_rounded,
    };

    return Semantics(
      button: true,
      selected: selected,
      label: '${preference.label} theme',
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
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: PlanBPrimitives.size7,
                  color: selected ? colors.textDefault : colors.textSecondary,
                ),
                const SizedBox(width: PlanBPrimitives.spacing1),
                Flexible(
                  child: Text(
                    preference.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlanBTypography.captionsMedium.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? colors.textDefault
                          : colors.textSecondary,
                    ),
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

class _MiniThemePreviewCard extends StatelessWidget {
  const _MiniThemePreviewCard({
    required this.label,
    required this.darkCanvas,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool darkCanvas;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final bg = darkCanvas
        ? PlanBPrimitives.primaryNeutral1000
        : PlanBPrimitives.primaryNeutral0;
    final fg = darkCanvas
        ? PlanBPrimitives.primaryNeutral0
        : PlanBPrimitives.primaryNeutral1000;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme preview',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          side: BorderSide(
            color: selected ? colors.surfaceBrand : colors.borderTertiaryLight,
            width: selected ? PlanBPrimitives.border4 : PlanBPrimitives.border2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan B',
                  style: PlanBTypography.captionsMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                for (final barColor in const <Color>[
                  PlanBPrimitives.secondaryBlue500,
                  PlanBPrimitives.secondaryRed400,
                  PlanBPrimitives.secondaryOrange400,
                ]) ...[
                  Container(
                    height: PlanBPrimitives.size1,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                ],
                Text(
                  label,
                  style: PlanBTypography.captionsSmBold.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline Daily Routine detail card for Tablet & Desktop Settings.
class SettingsRoutineDetailCard extends ConsumerWidget {
  const SettingsRoutineDetailCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final routineAsync = ref.watch(routineOverviewProvider);

    return PlanBResponsiveCard(
      key: const Key('settings_detail_routine_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily routine',
                      style: PlanBTypography.h6.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      'Repeating Fixed tasks that pre-fill your day.',
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              PlanBButton(
                label: 'Add Routine',
                leadingIcon: Icons.add_rounded,
                compact: true,
                onPressed: () =>
                    unawaited(context.push('/task/new?repeat=daily')),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          routineAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(PlanBPrimitives.spacing6),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const Text('Could not load routine right now.'),
            data: (snapshot) {
              if (snapshot.isEmpty) {
                return PlanBEmptyState(
                  message: 'No repeating Fixed tasks yet.',
                  actionLabel: 'Add Routine Task',
                  onAction: () =>
                      unawaited(context.push('/task/new?repeat=daily')),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < snapshot.items.length; i++) ...[
                    if (i > 0) const SettingsDivider(),
                    SettingsRowTile(
                      leading: Container(
                        width: PlanBPrimitives.size7,
                        height: PlanBPrimitives.size7,
                        decoration: BoxDecoration(
                          color: LabelColour.resolveOrNoLabel(
                            snapshot.items[i].label?.colourKey,
                            theme.brightness,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      title: snapshot.items[i].series.title,
                      subtitle: snapshot.items[i].timeAndRepeatSubtitle,
                      showChevron: true,
                      onTap: () => unawaited(
                        context.push(
                          '/task/${snapshot.items[i].series.id}'
                          '/edit?scope=allTasks',
                        ),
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
  }
}

/// Inline Notifications detail panel wrapper for Tablet & Desktop Settings.
class SettingsNotificationsDetailCard extends StatelessWidget {
  const SettingsNotificationsDetailCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const KeyedSubtree(
      key: Key('settings_detail_notifications_card'),
      child: NotificationsSettingsCard(),
    );
  }
}
