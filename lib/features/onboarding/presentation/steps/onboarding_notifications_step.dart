import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';

/// Step 8 of 9 — notifications permission ask after the routine step, matching
/// the R5 frame `Revamp/Onboarding-Notifications` (`2209:78716`).
///
/// The primary CTA ("Allow notifications") lives in the screen's bottom bar;
/// this body offers "Not now" to move on without asking.
class OnboardingNotificationsStep extends StatelessWidget {
  const OnboardingNotificationsStep({
    required this.onNotNow,
    this.webNote,
    super.key,
  });

  final VoidCallback? onNotNow;

  /// Browser limitation note shown on web only.
  final String? webNote;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlanBPrimitives.spacing2),
        Text(
          'Want a nudge at the right moments?',
          style: PlanBTypography.h5.copyWith(
            color: colors.textDefault,
            height: 1.2,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Your routine is in. PlanB can remind you when it matters, and stay '
          'quiet the rest of the time.',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Container(
          padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
          decoration: BoxDecoration(
            color: colors.surfaceDefault,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border10),
            border: Border.all(color: colors.borderDefault),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ReminderRow(
                icon: Icons.alarm_rounded,
                title: 'Before a task starts',
                subtitle: '10 min before Fixed tasks. Change it per task.',
              ),
              SizedBox(height: PlanBPrimitives.spacing4),
              _ReminderRow(
                icon: Icons.wb_sunny_outlined,
                title: '8:00 AM · your plan for today',
                subtitle: 'Fixed, Flexible and Available hours at a glance.',
              ),
              SizedBox(height: PlanBPrimitives.spacing4),
              _ReminderRow(
                icon: Icons.nightlight_outlined,
                title: '8:00 PM · open todos',
                subtitle: 'Only if something is still unticked.',
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        Text(
          'Works offline. You can change every reminder in Settings.',
          style: PlanBTypography.captionsRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        if (webNote != null) ...[
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            webNote!,
            key: const Key('onboarding_notifications_web_note'),
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: PlanBPrimitives.spacing3),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: 'Not now',
            excludeSemantics: true,
            child: InkWell(
              key: const Key('onboarding_notifications_not_now'),
              onTap: onNotNow,
              borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: PlanBMetrics.layoutMinTapTarget,
                  minWidth: PlanBMetrics.layoutMinTapTarget,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: Text(
                    'Not now',
                    style: PlanBTypography.paragraphSmMedium.copyWith(
                      color: colors.textBrand,
                      fontWeight: FontWeight.w600,
                    ),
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

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: PlanBPrimitives.size8, color: colors.textBrand),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: PlanBTypography.paragraphSmMedium.copyWith(
                  color: colors.textDefault,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.border4),
              Text(
                subtitle,
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
