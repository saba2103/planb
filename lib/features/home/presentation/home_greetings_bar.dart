import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';

/// Top greeting (`"Hello, <name>!"`) paired with the isolated ticking
/// countdown (`"16.78631 hours left today"`), respecting `countdown_format`
/// and wind-down quiet styling (R1 Home revamp, D03).
class HomeGreetingsBar extends StatelessWidget {
  const HomeGreetingsBar({
    required this.displayName,
    required this.clock,
    required this.policy,
    super.key,
    this.countdownFormat = CountdownFormat.decimal,
    this.isWindDown = false,
    this.tickEnabled = true,
    this.onMidnightCrossed,
  });

  final String displayName;
  final Clock clock;
  final DayPolicy policy;
  final CountdownFormat countdownFormat;
  final bool isWindDown;
  final bool tickEnabled;
  final VoidCallback? onMidnightCrossed;

  /// Subtitle displayed directly beneath the countdown value.
  static String subtitleFor({
    required CountdownFormat format,
    required bool isWindDown,
  }) {
    return switch (format) {
      CountdownFormat.decimal =>
        isWindDown ? 'hours left \u00B7 day is done' : 'hours left today',
      CountdownFormat.hm =>
        isWindDown ? 'left \u00B7 day is done' : 'left today',
      CountdownFormat.off => '',
    };
  }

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

    if (countdownFormat == CountdownFormat.off) {
      return greeting;
    }

    final subtitle = subtitleFor(
      format: countdownFormat,
      isWindDown: isWindDown,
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
          format: countdownFormat,
          isWindDown: isWindDown,
          tickEnabled: tickEnabled,
          onMidnightCrossed: onMidnightCrossed,
          textAlign: stackVertically ? TextAlign.left : TextAlign.right,
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        Text(
          subtitle,
          key: const Key('home_countdown_subtitle'),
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
