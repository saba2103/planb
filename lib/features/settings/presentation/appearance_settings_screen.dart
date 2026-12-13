import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';

/// Appearance screen (`/settings/appearance`) adapted from Figma
/// `PlanB/Settings-Appearance` (`2177:71102`) and `PlanB/Dark-Appearance`
/// (`2183:75576`).
///
/// Updates `ThemeModeController` immediately and persists `profiles.theme`
/// through `ProfileRepository`.
class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.planBColors;
    final initial = ref.watch(currentAvatarInitialProvider);
    final selected = ref.watch(activeThemePreferenceProvider);
    final actions = ref.read(settingsActionsControllerProvider.notifier);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Appearance',
            avatarInitials: initial,
            onBackPressed: () => _navigateBack(context),
          ),
          Expanded(
            child: SettingsScrollBody(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < ThemePreference.values.length; i++) ...[
                      if (i > 0)
                        const SizedBox(width: PlanBPrimitives.spacing3),
                      Expanded(
                        child: _AppearancePreviewOption(
                          key: Key(
                            'appearance_card_${ThemePreference.values[i].key}',
                          ),
                          preference: ThemePreference.values[i],
                          selected: ThemePreference.values[i] == selected,
                          onTap: () => unawaited(
                            actions.setThemePreference(
                              ThemePreference.values[i],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                Text(
                  'System follows your phone\u2019s setting. Task and label '
                  'colours stay the same in both themes.',
                  style: PlanBTypography.captionsRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearancePreviewOption extends StatelessWidget {
  const _AppearancePreviewOption({
    required this.preference,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ThemePreference preference;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final borderColor = selected ? colors.surfaceBrand : colors.borderDisabled;
    final borderWidth = selected
        ? PlanBPrimitives.border5
        : PlanBPrimitives.border2;

    return Semantics(
      button: true,
      selected: selected,
      label: '${preference.label} appearance',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: PlanBPrimitives.spacing1,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 96 / 170,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(PlanBPrimitives.size6),
                    border: Border.all(color: borderColor, width: borderWidth),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _ThemeMockupCanvas(preference: preference),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: PlanBPrimitives.border7,
                  runSpacing: PlanBPrimitives.spacing1,
                  children: [
                    PlanBRadioIndicator(selected: selected),
                    Text(
                      preference.label,
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeMockupCanvas extends StatelessWidget {
  const _ThemeMockupCanvas({required this.preference});

  final ThemePreference preference;

  @override
  Widget build(BuildContext context) {
    // Fixed light/dark preview palettes so the Light card stays genuinely white
    // even when viewing Appearance in Dark mode (correcting Figma's raw dark
    // variable swap on 2183:75576).
    final Widget background = switch (preference) {
      ThemePreference.light => const ColoredBox(
        color: PlanBPrimitives.primaryNeutral0,
      ),
      ThemePreference.dark => const ColoredBox(
        color: PlanBPrimitives.primaryNeutral850,
      ),
      ThemePreference.system => const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ColoredBox(color: PlanBPrimitives.primaryNeutral0)),
          Expanded(child: ColoredBox(color: PlanBPrimitives.primaryNeutral850)),
        ],
      ),
    };

    final headerBarColor = switch (preference) {
      ThemePreference.light ||
      ThemePreference.system => PlanBPrimitives.primaryNeutral1000,
      ThemePreference.dark => PlanBPrimitives.primaryNeutral0,
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        background,
        Padding(
          padding: const EdgeInsets.all(PlanBPrimitives.size2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: 0.62,
                child: Container(
                  height: PlanBPrimitives.size1,
                  decoration: BoxDecoration(
                    color: headerBarColor,
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.border7),
              const _PreviewBlock(color: PlanBPrimitives.secondaryRed400),
              const SizedBox(height: PlanBPrimitives.border7),
              const _PreviewBlock(color: PlanBPrimitives.secondaryYellow),
              const SizedBox(height: PlanBPrimitives.border7),
              const _PreviewBlock(color: PlanBPrimitives.secondaryBlue500),
              const SizedBox(height: PlanBPrimitives.border7),
              const _PreviewBlock(color: PlanBPrimitives.secondaryGreen),
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewBlock extends StatelessWidget {
  const _PreviewBlock({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: PlanBPrimitives.size7,
      width: double.infinity,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
      ),
    );
  }
}
