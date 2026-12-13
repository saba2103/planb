import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_footer.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/core/widgets/planb_toggle.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/edit_profile_name_sheet.dart';
import 'package:planb/features/settings/presentation/widgets/legal_placeholder_dialog.dart';
import 'package:planb/features/settings/presentation/widgets/notifications_settings_card.dart';
import 'package:planb/features/settings/presentation/widgets/settings_responsive_views.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:planb/features/settings/presentation/widgets/sign_out_sheet.dart';

/// Main Profile & Settings screen (`/settings`) adapted from Figma
/// `PlanB/Settings` (`2177:70406`), `PlanB/Dark-Settings` (`2183:75370`),
/// `PlanB/Tablet-Settings` (`2184:76313`), and `PlanB/Desktop-Settings`
/// (`2186:75550`), plus the Notifications section wired to P08b providers.
///
/// Deferred D09 (Revamp R7 Science settings) is intentionally excluded.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  SettingsDetailSection? _selectedDetail;

  SettingsDetailSection _resolveDetail(PlanBWindowClass windowClass) {
    if (_selectedDetail != null) return _selectedDetail!;
    return windowClass == PlanBWindowClass.desktop
        ? SettingsDetailSection.labels
        : SettingsDetailSection.appearance;
  }

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showSignOutConfirmSheet(context);
    if (!confirmed || !context.mounted) return;
    await ref.read(authControllerProvider.notifier).signOut();
    if (context.mounted) {
      context.go('/auth');
    }
  }

  Future<void> _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    final colors = context.planBColors;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surfaceDefault,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
          side: BorderSide(color: colors.borderDefault),
        ),
        title: Text(
          title,
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        content: Text(
          body,
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Got it',
              style: PlanBTypography.bodySemiBold.copyWith(
                color: colors.textBrand,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final windowClass = context.planBWindowClass;
    final profile = ref.watch(settingsProfileSummaryProvider);
    final labels = ref.watch(labelsStreamProvider).asData?.value;
    final routine =
        ref.watch(routineOverviewProvider).asData?.value ??
        const RoutineOverviewSnapshot.empty();
    final activeTheme = ref.watch(activeThemePreferenceProvider);
    final shareUsageData = ref.watch(analyticsConsentControllerProvider);
    final actions = ref.read(settingsActionsControllerProvider.notifier);

    final labelCount = labels?.length ?? 0;
    final labelsSubtitle = labelCount == 1
        ? '1 label \u00B7 each owns its colour'
        : '$labelCount labels \u00B7 each owns its colour';

    if (windowClass != PlanBWindowClass.phone) {
      return _buildWideSettings(
        context: context,
        windowClass: windowClass,
        profile: profile,
        labelsSubtitle: labelsSubtitle,
        routine: routine,
        activeTheme: activeTheme,
        shareUsageData: shareUsageData,
        actions: actions,
      );
    }

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Profile & Settings',
            avatarInitials: profile.initial,
            onBackPressed: () => _navigateBack(context),
          ),
          Expanded(
            child: SettingsScrollBody(
              children: [
                _ProfileHeaderCard(
                  profile: profile,
                  onEditTap: () => showEditProfileNameSheet(
                    context,
                    initialName: profile.displayName,
                    onSave: actions.updateDisplayName,
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                SettingsSectionGroup(
                  title: 'Planning',
                  children: [
                    SettingsRowTile(
                      key: const Key('settings_row_labels'),
                      leading: const SettingsIconBadge(
                        icon: Icons.sell_outlined,
                      ),
                      title: 'Labels',
                      subtitle: labelsSubtitle,
                      showChevron: true,
                      onTap: () => unawaited(context.push('/settings/labels')),
                    ),
                    const SettingsDivider(),
                    SettingsRowTile(
                      key: const Key('settings_row_routine'),
                      leading: const SettingsIconBadge(
                        icon: Icons.repeat_rounded,
                      ),
                      title: 'Daily routine',
                      subtitle: routine.settingsSubtitle,
                      showChevron: true,
                      onTap: () => unawaited(context.push('/settings/routine')),
                    ),
                    const SettingsDivider(),
                    // PRODUCT-QUESTION: Confirm whether "Week starts on"
                    // (Monday vs Sunday) should become a persisted user
                    // preference on `profiles` in a future migration.
                    SettingsRowTile(
                      key: const Key('settings_row_week_starts'),
                      leading: const SettingsIconBadge(
                        icon: Icons.calendar_today_outlined,
                      ),
                      title: 'Week starts on',
                      trailingValue: 'Monday',
                      showChevron: true,
                      onTap: () => _showInfoDialog(
                        context,
                        title: 'Week starts on Monday',
                        body:
                            'Plan B currently starts weekly charts and '
                            'summaries on Monday.',
                      ),
                    ),
                    const SettingsDivider(),
                    SettingsRowTile(
                      key: const Key('settings_row_midnight_rule'),
                      leading: const SettingsIconBadge(
                        icon: Icons.bed_outlined,
                      ),
                      title: 'Tasks crossing midnight',
                      subtitle: 'Count fully on the next day',
                      trailingValue: 'Next day',
                      showChevron: true,
                      onTap: () => _showInfoDialog(
                        context,
                        title: 'Tasks crossing midnight',
                        body:
                            'A task that crosses midnight (like Sleep 11 PM '
                            '\u2013 7 AM) counts entirely against the day it '
                            'ends, while still showing faded on the evening '
                            'before.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const NotificationsSettingsCard(),
                const SizedBox(height: PlanBPrimitives.spacing6),
                SettingsSectionGroup(
                  title: 'Appearance',
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Theme',
                                  style: PlanBTypography.bodySemiBold.copyWith(
                                    color: colors.textDefault,
                                  ),
                                ),
                              ),
                              Semantics(
                                button: true,
                                label: 'Open Appearance previews',
                                child: InkWell(
                                  key: const Key('settings_appearance_preview'),
                                  onTap: () => unawaited(
                                    context.push('/settings/appearance'),
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    PlanBPrimitives.border8,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight:
                                          PlanBMetrics.layoutMinTapTarget,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: PlanBPrimitives.spacing2,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Previews',
                                            style: PlanBTypography
                                                .captionsMedium
                                                .copyWith(
                                                  color: colors.textBrand,
                                                ),
                                          ),
                                          const SizedBox(
                                            width: PlanBPrimitives.border4,
                                          ),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            size: PlanBPrimitives.size8,
                                            color: colors.textBrand,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: PlanBPrimitives.spacing2),
                          _ThemeSegmentedControl(
                            selected: activeTheme,
                            onSelected: (pref) =>
                                unawaited(actions.setThemePreference(pref)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                SettingsSectionGroup(
                  title: 'About',
                  children: [
                    SettingsRowTile(
                      key: const Key('settings_row_share_usage_data'),
                      leading: const SettingsIconBadge(
                        icon: Icons.bar_chart_rounded,
                      ),
                      title: 'Share usage data',
                      subtitle:
                          'Anonymous feature counts only. Never task, todo, '
                          'or dump titles.',
                      trailing: PlanBToggle(
                        key: const Key('settings_toggle_share_usage_data'),
                        value: shareUsageData,
                        semanticLabel: 'Share usage data',
                        onChanged: (enabled) => unawaited(
                          ref
                              .read(analyticsConsentControllerProvider.notifier)
                              .setShareUsageData(enabled: enabled),
                        ),
                      ),
                    ),
                    const SettingsDivider(),
                    SettingsRowTile(
                      key: const Key('settings_row_terms'),
                      leading: const SettingsIconBadge(
                        icon: Icons.description_outlined,
                      ),
                      title: 'Terms of Service',
                      showChevron: true,
                      onTap: () => showPlanBLegalPlaceholderDialog(
                        context,
                        title: 'Terms of Service',
                      ),
                    ),
                    const SettingsDivider(),
                    SettingsRowTile(
                      key: const Key('settings_row_privacy'),
                      leading: const SettingsIconBadge(
                        icon: Icons.shield_outlined,
                      ),
                      title: 'Privacy Policy',
                      showChevron: true,
                      onTap: () => showPlanBLegalPlaceholderDialog(
                        context,
                        title: 'Privacy Policy',
                      ),
                    ),
                    const SettingsDivider(),
                    const SettingsRowTile(
                      key: Key('settings_row_version'),
                      leading: SettingsIconBadge(
                        icon: Icons.info_outline_rounded,
                      ),
                      title: 'App version',
                      trailingValue: kPlanBAppVersion,
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                SettingsSectionGroup(
                  title: 'Account',
                  children: [
                    SettingsRowTile(
                      key: const Key('settings_row_sign_out'),
                      leading: const SettingsIconBadge(
                        icon: Icons.logout_rounded,
                        destructive: true,
                      ),
                      title: 'Sign out',
                      destructive: true,
                      onTap: () => _handleSignOut(context, ref),
                    ),
                    const SettingsDivider(),
                    SettingsRowTile(
                      key: const Key('settings_row_delete_account'),
                      leading: const SettingsIconBadge(
                        icon: Icons.delete_outline_rounded,
                        destructive: true,
                      ),
                      title: 'Delete account',
                      subtitle: 'Removes all your tasks, todos and dump tasks',
                      destructive: true,
                      onTap: () =>
                          unawaited(context.push('/settings/delete-account')),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                const PlanBFooter(tagline: PlanBFooter.calendarTagline),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideSettings({
    required BuildContext context,
    required PlanBWindowClass windowClass,
    required SettingsProfileSummary profile,
    required String labelsSubtitle,
    required RoutineOverviewSnapshot routine,
    required ThemePreference activeTheme,
    required bool shareUsageData,
    required SettingsActionsController actions,
  }) {
    final theme = context.planB;
    final colors = theme.colors;
    final isDesktop = windowClass == PlanBWindowClass.desktop;
    final activeDetail = _resolveDetail(windowClass);
    final horizontalPad = isDesktop
        ? PlanBPrimitives.spacing8
        : PlanBPrimitives.spacing7;

    Widget wrapMasterRow({required bool selected, required Widget child}) {
      return ColoredBox(
        color: selected ? colors.surfaceBrandTint : Colors.transparent,
        child: child,
      );
    }

    final masterColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeaderCard(
          profile: profile,
          onEditTap: () => showEditProfileNameSheet(
            context,
            initialName: profile.displayName,
            onSave: actions.updateDisplayName,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        SettingsSectionGroup(
          title: 'Planning',
          children: [
            wrapMasterRow(
              selected: activeDetail == SettingsDetailSection.labels,
              child: SettingsRowTile(
                key: const Key('settings_row_labels'),
                leading: const SettingsIconBadge(icon: Icons.sell_outlined),
                title: 'Labels',
                subtitle: labelsSubtitle,
                showChevron: true,
                onTap: () => setState(() {
                  _selectedDetail = SettingsDetailSection.labels;
                }),
              ),
            ),
            const SettingsDivider(),
            wrapMasterRow(
              selected: activeDetail == SettingsDetailSection.routine,
              child: SettingsRowTile(
                key: const Key('settings_row_routine'),
                leading: const SettingsIconBadge(icon: Icons.repeat_rounded),
                title: 'Daily routine',
                subtitle: routine.settingsSubtitle,
                showChevron: true,
                onTap: () => setState(() {
                  _selectedDetail = SettingsDetailSection.routine;
                }),
              ),
            ),
            const SettingsDivider(),
            SettingsRowTile(
              key: const Key('settings_row_week_starts'),
              leading: const SettingsIconBadge(
                icon: Icons.calendar_today_outlined,
              ),
              title: 'Week starts on',
              trailingValue: 'Monday',
              showChevron: true,
              onTap: () => _showInfoDialog(
                context,
                title: 'Week starts on Monday',
                body:
                    'Plan B currently starts weekly charts and summaries on '
                    'Monday.',
              ),
            ),
            const SettingsDivider(),
            SettingsRowTile(
              key: const Key('settings_row_midnight_rule'),
              leading: const SettingsIconBadge(icon: Icons.bed_outlined),
              title: 'Tasks crossing midnight',
              subtitle: 'Count fully on the next day',
              showChevron: true,
              onTap: () => _showInfoDialog(
                context,
                title: 'Tasks crossing midnight',
                body:
                    'A task that crosses midnight (like Sleep 11 PM '
                    '\u2013 7 AM) counts entirely against the day it '
                    'ends, while still showing faded on the evening before.',
              ),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        SettingsSectionGroup(
          title: 'App',
          children: [
            wrapMasterRow(
              selected: activeDetail == SettingsDetailSection.appearance,
              child: SettingsRowTile(
                key: const Key('settings_row_appearance'),
                leading: const SettingsIconBadge(
                  icon: Icons.dark_mode_outlined,
                ),
                title: 'Appearance',
                trailingValue: activeTheme.label,
                showChevron: true,
                onTap: () => setState(() {
                  _selectedDetail = SettingsDetailSection.appearance;
                }),
              ),
            ),
            const SettingsDivider(),
            wrapMasterRow(
              selected: activeDetail == SettingsDetailSection.notifications,
              child: SettingsRowTile(
                key: const Key('settings_row_notifications'),
                leading: const SettingsIconBadge(
                  icon: Icons.notifications_none_rounded,
                ),
                title: 'Notifications',
                showChevron: true,
                onTap: () => setState(() {
                  _selectedDetail = SettingsDetailSection.notifications;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        SettingsSectionGroup(
          title: 'About',
          children: [
            SettingsRowTile(
              key: const Key('settings_row_share_usage_data'),
              leading: const SettingsIconBadge(icon: Icons.bar_chart_rounded),
              title: 'Share usage data',
              subtitle:
                  'Anonymous feature counts only. Never task, todo, or dump '
                  'titles.',
              trailing: PlanBToggle(
                key: const Key('settings_toggle_share_usage_data'),
                value: shareUsageData,
                semanticLabel: 'Share usage data',
                onChanged: (enabled) => unawaited(
                  ref
                      .read(analyticsConsentControllerProvider.notifier)
                      .setShareUsageData(enabled: enabled),
                ),
              ),
            ),
            const SettingsDivider(),
            SettingsRowTile(
              key: const Key('settings_row_terms'),
              leading: const SettingsIconBadge(
                icon: Icons.description_outlined,
              ),
              title: 'Terms of Service',
              showChevron: true,
              onTap: () => showPlanBLegalPlaceholderDialog(
                context,
                title: 'Terms of Service',
              ),
            ),
            const SettingsDivider(),
            SettingsRowTile(
              key: const Key('settings_row_privacy'),
              leading: const SettingsIconBadge(icon: Icons.shield_outlined),
              title: 'Privacy Policy',
              showChevron: true,
              onTap: () => showPlanBLegalPlaceholderDialog(
                context,
                title: 'Privacy Policy',
              ),
            ),
            const SettingsDivider(),
            const SettingsRowTile(
              key: Key('settings_row_version'),
              leading: SettingsIconBadge(icon: Icons.info_outline_rounded),
              title: 'App version',
              trailingValue: kPlanBAppVersion,
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        SettingsSectionGroup(
          title: 'Account',
          children: [
            SettingsRowTile(
              key: const Key('settings_row_sign_out'),
              leading: const SettingsIconBadge(
                icon: Icons.logout_rounded,
                destructive: true,
              ),
              title: 'Sign out',
              destructive: true,
              onTap: () => _handleSignOut(context, ref),
            ),
            const SettingsDivider(),
            SettingsRowTile(
              key: const Key('settings_row_delete_account'),
              leading: const SettingsIconBadge(
                icon: Icons.delete_outline_rounded,
                destructive: true,
              ),
              title: 'Delete account',
              subtitle: 'Removes all your tasks, todos and dump tasks',
              destructive: true,
              onTap: () => unawaited(context.push('/settings/delete-account')),
            ),
          ],
        ),
      ],
    );

    final detailPane = switch (activeDetail) {
      SettingsDetailSection.labels => const SettingsLabelsDetailCard(),
      SettingsDetailSection.routine => const SettingsRoutineDetailCard(),
      SettingsDetailSection.appearance => const SettingsAppearanceDetailCard(),
      SettingsDetailSection.notifications =>
        const SettingsNotificationsDetailCard(),
    };

    return SettingsResponsiveChrome(
      profile: profile,
      child: ColoredBox(
        color: planBResponsiveCanvasColor(theme),
        child: SafeArea(
          left: false,
          child: ListView(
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
                        title: 'Profile & Settings',
                        onNotificationsTap: () => setState(() {
                          _selectedDetail = SettingsDetailSection.notifications;
                        }),
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing5),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 560) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                masterColumn,
                                const SizedBox(
                                  height: PlanBPrimitives.spacing5,
                                ),
                                detailPane,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 4, child: masterColumn),
                              const SizedBox(width: PlanBPrimitives.spacing6),
                              Expanded(flex: 6, child: detailPane),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing4),
                      const PlanBFooter(tagline: PlanBFooter.calendarTagline),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.profile, required this.onEditTap});

  final SettingsProfileSummary profile;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    return Container(
      key: const Key('settings_profile_card'),
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: settingsCardSurface(theme),
        borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
        border: Border.all(color: settingsCardBorder(theme)),
      ),
      child: Row(
        children: [
          Container(
            width: PlanBPrimitives.size17,
            height: PlanBPrimitives.size17,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceBrand,
              shape: BoxShape.circle,
            ),
            child: Text(
              profile.initial,
              style: PlanBTypography.h5.copyWith(color: colors.textOnBrand),
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.displayName,
                  style: PlanBTypography.h6.copyWith(color: colors.textDefault),
                ),
                if (profile.email != null) ...[
                  const SizedBox(height: PlanBPrimitives.border4),
                  Text(
                    profile.email!,
                    style: PlanBTypography.captionsRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: PlanBPrimitives.border4),
                Text(
                  profile.providerLabel,
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Semantics(
            button: true,
            label: 'Edit profile name',
            child: InkWell(
              key: const Key('settings_edit_name_button'),
              onTap: onEditTap,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                  minWidth: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Align(
                  widthFactor: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing3,
                      vertical: PlanBPrimitives.border7,
                    ),
                    decoration: BoxDecoration(
                      color: settingsCardSurface(theme),
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border100,
                      ),
                      border: Border.all(color: colors.borderInvert),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: PlanBPrimitives.size6,
                          color: colors.iconDefault,
                        ),
                        const SizedBox(width: PlanBPrimitives.border7),
                        Text(
                          'Edit',
                          style: PlanBTypography.captionsMedium.copyWith(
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
      ),
    );
  }
}

class _ThemeSegmentedControl extends StatelessWidget {
  const _ThemeSegmentedControl({
    required this.selected,
    required this.onSelected,
  });

  final ThemePreference selected;
  final ValueChanged<ThemePreference> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final trackBg = theme.isDark
        ? colors.surfaceDefault
        : colors.surfaceTertiaryLight;
    final selectedBg = theme.isDark
        ? colors.surfaceTertiaryLight
        : colors.surfaceDefault;

    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing1),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(PlanBPrimitives.size2),
      ),
      child: Row(
        children: [
          for (final pref in ThemePreference.values)
            Expanded(
              child: _ThemeSegmentItem(
                key: Key('settings_theme_segment_${pref.key}'),
                preference: pref,
                selected: pref == selected,
                selectedBg: selectedBg,
                onTap: () => onSelected(pref),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeSegmentItem extends StatelessWidget {
  const _ThemeSegmentItem({
    required this.preference,
    required this.selected,
    required this.selectedBg,
    required this.onTap,
    super.key,
  });

  final ThemePreference preference;
  final bool selected;
  final Color selectedBg;
  final VoidCallback onTap;

  IconData get _icon => switch (preference) {
    ThemePreference.light => Icons.wb_sunny_outlined,
    ThemePreference.dark => Icons.dark_mode_outlined,
    ThemePreference.system => Icons.smartphone_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final fgColor = selected ? colors.textDefault : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${preference.label} theme',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing2,
              vertical: PlanBPrimitives.spacing2,
            ),
            decoration: BoxDecoration(
              color: selected ? selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_icon, size: PlanBPrimitives.size7, color: fgColor),
                const SizedBox(width: PlanBPrimitives.border7),
                Flexible(
                  child: Text(
                    preference.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (selected
                                ? PlanBTypography.captionsMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  )
                                : PlanBTypography.captionsMedium)
                            .copyWith(color: fgColor),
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
