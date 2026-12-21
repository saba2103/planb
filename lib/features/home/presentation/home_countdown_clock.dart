import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/countdown.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';

/// Isolated, [Ticker]-driven countdown to local midnight wrapped in a
/// [RepaintBoundary] so ticking frames repaint only this text.
///
/// Always computes directly from [clock] via [formatHoursLeftToday] (or
/// [formatHoursMinutesLeftToday] when [format] is [CountdownFormat.hm]),
/// pauses automatically when the app leaves [AppLifecycleState.resumed], and
/// notifies [onMidnightCrossed] the instant the local calendar date advances.
///
/// In wind-down ([isWindDown] = `true`), the countdown value and tick rate
/// remain unchanged while its colour softens to muted grey (`textSecondary`).
class HomeCountdownClock extends StatefulWidget {
  const HomeCountdownClock({
    required this.clock,
    required this.policy,
    super.key,
    this.format = CountdownFormat.decimal,
    this.isWindDown = false,
    this.tickEnabled = true,
    this.onMidnightCrossed,
    this.textAlign = TextAlign.right,
    this.textColor,
    this.textStyle,
    this.boundaryKey = const Key('home_countdown_repaint_boundary'),
    this.valueKey = const Key('home_countdown_value'),
  });

  final Clock clock;
  final DayPolicy policy;
  final CountdownFormat format;
  final bool isWindDown;
  final bool tickEnabled;
  final VoidCallback? onMidnightCrossed;
  final TextAlign textAlign;
  final Color? textColor;
  final TextStyle? textStyle;
  final Key boundaryKey;
  final Key valueKey;

  @override
  State<HomeCountdownClock> createState() => _HomeCountdownClockState();
}

class _HomeCountdownClockState extends State<HomeCountdownClock>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  late final ValueNotifier<String> _formattedValue;
  late DateTime _lastDate;
  bool _isResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastDate = widget.policy.today(widget.clock);
    _formattedValue = ValueNotifier<String>(_computeFormatted());
    _ticker = createTicker(_onTick);
    _syncTickerState();
  }

  @override
  void didUpdateWidget(covariant HomeCountdownClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clock != widget.clock ||
        oldWidget.policy != widget.policy ||
        oldWidget.format != widget.format) {
      _lastDate = widget.policy.today(widget.clock);
      _updateValue();
    }
    if (oldWidget.tickEnabled != widget.tickEnabled ||
        oldWidget.format != widget.format) {
      _syncTickerState();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isResumed == resumed) return;
    _isResumed = resumed;
    if (_isResumed) {
      _updateValue(notifyMidnight: true);
    }
    _syncTickerState();
  }

  String _computeFormatted() {
    final now = widget.clock.now();
    return switch (widget.format) {
      CountdownFormat.decimal => formatHoursLeftToday(
        now,
        policy: widget.policy,
      ),
      CountdownFormat.hm => formatHoursMinutesLeftToday(
        now,
        policy: widget.policy,
      ),
      CountdownFormat.off => '',
    };
  }

  void _updateValue({bool notifyMidnight = false}) {
    final nextText = _computeFormatted();
    if (nextText != _formattedValue.value) {
      _formattedValue.value = nextText;
    }
    final currentDate = widget.policy.today(widget.clock);
    if (currentDate != _lastDate) {
      _lastDate = currentDate;
      if (notifyMidnight) {
        widget.onMidnightCrossed?.call();
      }
    }
  }

  void _onTick(Duration _) {
    _updateValue(notifyMidnight: true);
  }

  void _syncTickerState() {
    final shouldRun =
        widget.tickEnabled &&
        _isResumed &&
        widget.format != CountdownFormat.off;
    if (shouldRun && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _formattedValue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.format == CountdownFormat.off) {
      return const SizedBox.shrink();
    }

    final colors = context.planBColors;
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final resolvedColor =
        widget.textColor ??
        (widget.isWindDown ? colors.textSecondary : colors.textDefault);
    final style = (widget.textStyle ?? PlanBTypography.h5).copyWith(
      color: resolvedColor,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    // Measure the widest possible value so the RepaintBoundary receives tight
    // constraints and acts as both a repaint boundary AND a relayout boundary:
    // ticks never trigger layout or repaints on any sibling widget.
    final probeText = widget.format == CountdownFormat.hm
        ? '25h 59m'
        : '88.88888';
    final probe = TextPainter(
      text: TextSpan(text: probeText, style: style),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final tightWidth = probe.width.ceilToDouble() + PlanBPrimitives.spacing1;
    final tightHeight = probe.height.ceilToDouble();
    probe.dispose();

    return SizedBox(
      width: tightWidth,
      height: tightHeight,
      child: RepaintBoundary(
        key: widget.boundaryKey,
        child: ValueListenableBuilder<String>(
          valueListenable: _formattedValue,
          builder: (context, value, _) {
            final semanticSuffix = widget.format == CountdownFormat.hm
                ? (widget.isWindDown ? 'left, day is done' : 'left today')
                : (widget.isWindDown
                      ? 'hours left, day is done'
                      : 'hours left today');
            return Semantics(
              liveRegion: false,
              label: '$value $semanticSuffix',
              child: Align(
                alignment: widget.textAlign == TextAlign.left
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: Text(
                  value,
                  key: widget.valueKey,
                  style: style,
                  textAlign: widget.textAlign,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
