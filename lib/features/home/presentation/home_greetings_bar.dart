import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';

/// Top greeting (`"Hello, <name>!"`) paired with the isolated ticking decimal
/// countdown (`"16.78631 hours left today"`), matching Figma
/// Molecules/Greetings Bar.
class HomeGreetingsBar extends StatelessWidget {
  const HomeGreetingsBar({
    required this.displayName,
    required this.clock,
    required this.policy,
    super.key,
    this.tickEnabled = true,
    this.onMidnightCrossed,
  });

  final String displayName;
  final Clock clock;
  final DayPolicy policy;
  final bool tickEnabled;
  final VoidCallback? onMidnightCrossed;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final trimmed = displayName.trim();
    final name = trimmed.isEmpty ? 'there' : trimmed;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackVertically = textScale >= 1.5;

    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Hello,',
          style: PlanBTypography.displayRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        Text(
          '$name!',
          style: PlanBTypography.h4.copyWith(color: colors.textDefault),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final countdown = Column(
      crossAxisAlignment: stackVertically
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        HomeCountdownClock(
          clock: clock,
          policy: policy,
          tickEnabled: tickEnabled,
          onMidnightCrossed: onMidnightCrossed,
          textAlign: stackVertically ? TextAlign.left : TextAlign.right,
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        Text(
          'hours left today',
          style: PlanBTypography.bodyRegular.copyWith(
            color: colors.textSecondary,
          ),
          textAlign: stackVertically ? TextAlign.left : TextAlign.right,
        ),
      ],
    );

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          greeting,
          const SizedBox(height: PlanBPrimitives.spacing3),
          countdown,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: greeting),
        const SizedBox(width: PlanBPrimitives.spacing3),
        countdown,
      ],
    );
  }
}
