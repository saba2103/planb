import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';

/// P05a placeholder route for `/task/:id` (full Task Detail built in P06).
class TaskDetailPlaceholderScreen extends StatelessWidget {
  const TaskDetailPlaceholderScreen({
    required this.taskId,
    super.key,
    this.occurrenceDate,
  });

  final String taskId;
  final String? occurrenceDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Task Detail',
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
                        'Task Detail coming in P06',
                        style: PlanBTypography.h6.copyWith(
                          color: colors.textDefault,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing3),
                      Text(
                        'Task ID: $taskId',
                        style: PlanBTypography.bodyRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (occurrenceDate != null &&
                          occurrenceDate!.isNotEmpty) ...[
                        const SizedBox(height: PlanBPrimitives.spacing1),
                        Text(
                          'Date: $occurrenceDate',
                          style: PlanBTypography.bodyRegular.copyWith(
                            color: colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: PlanBPrimitives.spacing5),
                      PlanBButton(
                        label: 'Edit Task',
                        onPressed: () {
                          final uri = Uri(
                            path: '/task/${Uri.encodeComponent(taskId)}/edit',
                            queryParameters:
                                occurrenceDate != null &&
                                    occurrenceDate!.isNotEmpty
                                ? <String, String>{'date': occurrenceDate!}
                                : null,
                          );
                          unawaited(context.push(uri.toString()));
                        },
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing3),
                      PlanBButton(
                        label: 'Back to Home',
                        variant: PlanBButtonVariant.outline,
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
