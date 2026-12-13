import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// P01 placeholder for the Home tab (`/home`).
class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      children: [
        PlanBTitleBar.brand(
          onCtaPressed: () {},
          onAvatarTap: () {
            if (kDebugMode) {
              unawaited(context.push('/dev/sync'));
            }
          },
        ),
        Expanded(
          child: ListView(
            key: const PageStorageKey<String>('home_tab_scroll'),
            padding: const EdgeInsets.symmetric(
              horizontal: PlanBPrimitives.spacing6,
              vertical: PlanBPrimitives.spacing4,
            ),
            children: [
              Text(
                'Home',
                style: PlanBTypography.h4.copyWith(color: colors.textDefault),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              Text(
                'Your daily 24-hour time console will live here.',
                style: PlanBTypography.bodyRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing5),
              ClipRRect(
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                child: SizedBox(
                  height: PlanBPrimitives.size10,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 8,
                        child: ColoredBox(color: colors.semanticFixed),
                      ),
                      Expanded(
                        flex: 5,
                        child: ColoredBox(color: colors.semanticFlexible),
                      ),
                      const Expanded(flex: 11, child: HatchedFill()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing4),
              for (var i = 0; i < 6; i++) ...[
                PlanBTaskListItem(
                  title: i.isEven
                      ? 'Fixed commitment ${i + 1}'
                      : 'Flexible block ${i + 1}',
                  kind: i.isEven ? TaskKind.fixed : TaskKind.flexible,
                  labelColour:
                      LabelColour.values[i % LabelColour.values.length],
                  durationLabel: i.isEven ? '2 Hours' : '1 Hour',
                  timeRangeLabel: '${8 + i * 2}:00 - ${9 + i * 2}:00',
                  onTap: () {},
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
              ],
              if (kDebugMode) ...[
                const SizedBox(height: PlanBPrimitives.spacing4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PlanBButton(
                    label: 'Open Component Gallery',
                    variant: PlanBButtonVariant.outline,
                    compact: true,
                    onPressed: () => context.push('/dev/gallery'),
                  ),
                ),
              ],
              const PlanBFooter(tagline: PlanBFooter.homeTagline),
            ],
          ),
        ),
      ],
    );
  }
}
