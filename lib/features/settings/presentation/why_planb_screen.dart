import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/settings/domain/why_planb_research.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// About › "Why PlanB works" (`/settings/why-planb`, R7 / D09): the research
/// behind PlanB in plain words, one short paragraph per idea with its source.
class WhyPlanBScreen extends ConsumerWidget {
  const WhyPlanBScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final initial = ref.watch(currentAvatarInitialProvider);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Why PlanB works',
            avatarInitials: initial,
            onBackPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/settings');
              }
            },
          ),
          Expanded(
            child: SettingsScrollBody(
              children: [
                Text(
                  'The research behind it, in plain words.',
                  style: PlanBTypography.bodyRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                for (final idea in whyPlanBIdeas) ...[
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  Container(
                    key: Key('why_planb_${idea.id}'),
                    padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
                    decoration: BoxDecoration(
                      color: settingsCardSurface(theme),
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border10,
                      ),
                      border: Border.all(color: settingsCardBorder(theme)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            idea.title,
                            style: PlanBTypography.bodySemiBold.copyWith(
                              color: colors.textDefault,
                            ),
                          ),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing2),
                        Text(
                          idea.body,
                          style: PlanBTypography.bodyRegular.copyWith(
                            color: colors.textDefault,
                          ),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing2),
                        Text(
                          'Source: ${idea.source}',
                          style: PlanBTypography.captionsRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
