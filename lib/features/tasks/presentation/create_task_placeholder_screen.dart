import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P05a placeholder route for `/task/new` (full form built in P05b).
///
/// Accepts optional query parameters (`date`, `start`, `duration`, `title`,
/// `fromDump`) so free-slot taps on Home verify pre-fill wiring immediately.
class CreateTaskPlaceholderScreen extends StatelessWidget {
  const CreateTaskPlaceholderScreen({
    super.key,
    this.date,
    this.startMinute,
    this.durationMin,
    this.title,
    this.fromDumpId,
  });

  final String? date;
  final int? startMinute;
  final int? durationMin;
  final String? title;
  final String? fromDumpId;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final details = <String>[
      if (title != null && title!.isNotEmpty) 'Title: $title',
      if (date != null && date!.isNotEmpty) 'Date: $date',
      if (startMinute != null) 'Start: ${formatMinuteOfDay(startMinute!)}',
      if (durationMin != null && durationMin! > 0)
        'Duration: ${formatDurationLower(durationMin!)}',
      if (fromDumpId != null && fromDumpId!.isNotEmpty)
        'From Task Dump: $fromDumpId',
    ];

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Create Task',
            onBackPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Create Task sheet coming in P05b',
                        style: PlanBTypography.h6.copyWith(
                          color: colors.textDefault,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing3),
                      if (details.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(
                            PlanBPrimitives.spacing4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceTertiaryLight2,
                            borderRadius: BorderRadius.circular(
                              PlanBPrimitives.border9,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pre-filled slot',
                                style: PlanBTypography.bodySemiBold.copyWith(
                                  color: colors.textDefault,
                                ),
                              ),
                              const SizedBox(height: PlanBPrimitives.spacing2),
                              for (final line in details)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: PlanBPrimitives.spacing1,
                                  ),
                                  child: Text(
                                    line,
                                    style: PlanBTypography.bodyRegular.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: PlanBPrimitives.spacing5),
                      ],
                      PlanBButton(
                        label: 'Back to Home',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/home');
                          }
                        },
                      ),
                    ],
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
