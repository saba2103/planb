import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';

/// 24-hour vertical day grid with tappable empty hour rows, proportionally
/// sized task blocks (including side-by-side overlapping Flexible tasks and
/// faded dashed `countsTomorrow` blocks), and a red "now" indicator line.
class CalendarHourGrid extends StatelessWidget {
  const CalendarHourGrid({
    required this.blocks,
    required this.onEmptyHourTap,
    required this.onTaskTap,
    this.nowMinuteOfDay,
    this.hourHeight = defaultHourHeight,
    super.key,
  });

  /// Vertical pixels per hour (`72 px/hr` -> `1.2 px/min`, matching Figma's
  /// ~8-hour phone viewport and keeping every empty hour row `>= 44 px` tall).
  static const double defaultHourHeight = PlanBPrimitives.size19;

  /// Top padding inside the grid so the `12 AM` label isn't clipped at `y = 0`.
  static const double topInset = PlanBPrimitives.spacing3;

  final List<CalendarGridBlock> blocks;
  final ValueChanged<int> onEmptyHourTap;
  final ValueChanged<DayTask> onTaskTap;
  final int? nowMinuteOfDay;
  final double hourHeight;

  static const int _hoursInDay = 24;

  double get totalGridHeight => _hoursInDay * hourHeight;

  double _minuteToY(int minute) =>
      topInset + (minute / minutesPerHour) * hourHeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final gutterWidth = (PlanBPrimitives.size16 * textScale.clamp(1.0, 1.8))
        .roundToDouble();
    const gutterGap = PlanBPrimitives.spacing3;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlanBPrimitives.spacing4),
      child: SizedBox(
        key: const Key('calendar_hour_grid'),
        height: totalGridHeight + topInset + PlanBPrimitives.spacing5,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final trackLeft = gutterWidth + gutterGap;
            final trackWidth = math.max<double>(
              0,
              constraints.maxWidth - trackLeft,
            );

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 24 tappable hour rows + horizontal hairlines.
                for (var hour = 0; hour < _hoursInDay; hour++)
                  Positioned(
                    top: _minuteToY(hour * minutesPerHour),
                    left: 0,
                    right: 0,
                    height: hourHeight,
                    child: _HourSlotRow(
                      hour: hour,
                      gutterWidth: gutterWidth,
                      gutterGap: gutterGap,
                      onTap: () => onEmptyHourTap(hour),
                    ),
                  ),

                // Bottom 12 AM closing hairline.
                Positioned(
                  top: _minuteToY(minutesPerDay),
                  left: 0,
                  right: 0,
                  child: Row(
                    children: [
                      SizedBox(
                        width: gutterWidth,
                        child: Text(
                          formatMinuteOfDay(0),
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                        ),
                      ),
                      const SizedBox(width: gutterGap),
                      Expanded(
                        child: Divider(
                          height: PlanBPrimitives.border2,
                          thickness: PlanBPrimitives.border2,
                          color: colors.borderDefault,
                        ),
                      ),
                    ],
                  ),
                ),

                // Positioned task blocks (including overlapping &
                // countsTomorrow).
                for (final block in blocks)
                  _buildPositionedBlock(
                    context: context,
                    block: block,
                    trackLeft: trackLeft,
                    trackWidth: trackWidth,
                  ),

                // Red "now" line + time pill (today only).
                if (nowMinuteOfDay != null)
                  _RedNowLine(
                    top: _minuteToY(nowMinuteOfDay!),
                    nowMinuteOfDay: nowMinuteOfDay!,
                    gutterWidth: gutterWidth,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPositionedBlock({
    required BuildContext context,
    required CalendarGridBlock block,
    required double trackLeft,
    required double trackWidth,
  }) {
    const columnGap = PlanBPrimitives.spacing1;
    const verticalGap = PlanBPrimitives.border4;

    final colWidth =
        (trackWidth - columnGap * (block.columnCount - 1)) / block.columnCount;
    final left = trackLeft + block.columnIndex * (colWidth + columnGap);
    final width = math.max(
      PlanBPrimitives.size15,
      colWidth * block.columnSpan + columnGap * (block.columnSpan - 1),
    );
    final rawTop = _minuteToY(block.startMinute);
    final rawHeight = (block.spanMinutes / minutesPerHour) * hourHeight;
    final height = math.max(PlanBPrimitives.size12, rawHeight - verticalGap);

    return Positioned(
      top: rawTop + verticalGap / 2,
      left: left,
      width: width,
      height: height,
      child: _CalendarTaskBlock(
        block: block,
        blockHeight: height,
        blockWidth: width,
        onTap: () => onTaskTap(block.task),
      ),
    );
  }
}

class _HourSlotRow extends StatelessWidget {
  const _HourSlotRow({
    required this.hour,
    required this.gutterWidth,
    required this.gutterGap,
    required this.onTap,
  });

  final int hour;
  final double gutterWidth;
  final double gutterGap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final label = formatMinuteOfDay(hour * minutesPerHour);

    return Semantics(
      button: true,
      label: 'Add task at $label',
      child: InkWell(
        key: Key('calendar_hour_slot_$hour'),
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: -PlanBPrimitives.spacing2,
              left: 0,
              width: gutterWidth,
              child: Text(
                label,
                style: PlanBTypography.captionsMedium.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            ),
            Positioned(
              top: 0,
              left: gutterWidth + gutterGap,
              right: 0,
              child: Divider(
                height: PlanBPrimitives.border2,
                thickness: PlanBPrimitives.border2,
                color: colors.borderDefault,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarTaskBlock extends StatelessWidget {
  const _CalendarTaskBlock({
    required this.block,
    required this.blockHeight,
    required this.blockWidth,
    required this.onTap,
  });

  final CalendarGridBlock block;
  final double blockHeight;
  final double blockWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final task = block.task;
    final labelColour = LabelColour.fromKey(task.label?.colourKey);
    final fillColor = LabelColour.resolveOrNoLabel(
      task.label?.colourKey,
      theme.brightness,
    );
    final fgColor = labelColour != null
        ? labelColour.foregroundOn(theme.brightness)
        : colors.textDefault;
    final pillColor = fgColor.withValues(alpha: 0.16);

    final isCompactHeight = blockHeight < PlanBPrimitives.size18;
    final isNarrow = blockWidth < 170;
    final radius = isCompactHeight
        ? PlanBPrimitives.border9
        : PlanBMetrics.taskBlockBorderRadius;
    final timeRange = formatTaskTimeRange(task) ?? '';
    final durationLabel = formatDurationLower(task.durationMin);
    final tagLabel = block.isCountsTomorrow
        ? 'Counts tomorrow'
        : task.kind.label;

    final semanticLabel = block.isCountsTomorrow
        ? '${task.title}, $durationLabel, $timeRange, counts tomorrow'
        : '${task.title}, ${task.kind.label}, $durationLabel, $timeRange';

    Widget content = Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key(
          block.isCountsTomorrow
              ? 'calendar_tomorrow_block_${task.id}'
              : 'calendar_task_block_${task.id}',
        ),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow
                ? PlanBPrimitives.spacing3
                : PlanBPrimitives.spacing4,
            vertical: isCompactHeight
                ? PlanBPrimitives.spacing1
                : PlanBPrimitives.spacing3,
          ),
          child: isCompactHeight
              ? _buildCompactRow(
                  fgColor: fgColor,
                  pillColor: pillColor,
                  timeRange: timeRange,
                  tagLabel: tagLabel,
                  isNarrow: isNarrow,
                )
              : _buildRegularBody(
                  fgColor: fgColor,
                  pillColor: pillColor,
                  durationLabel: durationLabel,
                  timeRange: timeRange,
                  tagLabel: tagLabel,
                  isNarrow: isNarrow,
                ),
        ),
      ),
    );

    if (block.isCountsTomorrow) {
      content = CustomPaint(
        foregroundPainter: _DashedBlockBorderPainter(
          color: colors.borderDisabled,
          radius: radius,
        ),
        child: Opacity(opacity: 0.48, child: content),
      );
    }

    return Semantics(button: true, label: semanticLabel, child: content);
  }

  Widget _buildCompactRow({
    required Color fgColor,
    required Color pillColor,
    required String timeRange,
    required String tagLabel,
    required bool isNarrow,
  }) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  block.task.title,
                  style: PlanBTypography.bodySemiBold.copyWith(color: fgColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!isNarrow && timeRange.isNotEmpty) ...[
                const SizedBox(width: PlanBPrimitives.spacing1),
                Text(
                  '\u00b7 $timeRange',
                  style: PlanBTypography.captionsSmMedium.copyWith(
                    color: fgColor.withValues(alpha: 0.9),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        if (!isNarrow) ...[
          const SizedBox(width: PlanBPrimitives.spacing2),
          _BlockPill(
            text: tagLabel,
            background: pillColor,
            foreground: fgColor,
          ),
        ],
      ],
    );
  }

  Widget _buildRegularBody({
    required Color fgColor,
    required Color pillColor,
    required String durationLabel,
    required String timeRange,
    required String tagLabel,
    required bool isNarrow,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      block.task.title,
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: fgColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (block.task.isRepeating) ...[
                    const SizedBox(width: PlanBPrimitives.spacing1),
                    Icon(
                      Icons.repeat_rounded,
                      size: PlanBPrimitives.size4,
                      color: fgColor.withValues(alpha: 0.85),
                    ),
                  ],
                ],
              ),
            ),
            if (!isNarrow) ...[
              const SizedBox(width: PlanBPrimitives.spacing2),
              _BlockPill(
                text: tagLabel,
                background: pillColor,
                foreground: fgColor,
              ),
            ],
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        Row(
          children: [
            _BlockPill(
              text: durationLabel,
              background: pillColor,
              foreground: fgColor,
            ),
            if (timeRange.isNotEmpty) ...[
              const SizedBox(width: PlanBPrimitives.spacing1),
              Expanded(
                child: Text(
                  '\u00b7 $timeRange',
                  style: PlanBTypography.captionsSmMedium.copyWith(
                    color: fgColor.withValues(alpha: 0.92),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        if (isNarrow && blockHeight >= PlanBPrimitives.size21) ...[
          const SizedBox(height: PlanBPrimitives.spacing2),
          _BlockPill(
            text: tagLabel,
            background: pillColor,
            foreground: fgColor,
          ),
        ],
      ],
    );
  }
}

class _BlockPill extends StatelessWidget {
  const _BlockPill({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing1 / 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
      ),
      child: Text(
        text,
        style: PlanBTypography.captionsSmMedium.copyWith(color: foreground),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _RedNowLine extends StatelessWidget {
  const _RedNowLine({
    required this.top,
    required this.nowMinuteOfDay,
    required this.gutterWidth,
  });

  final double top;
  final int nowMinuteOfDay;
  final double gutterWidth;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final timeLabel = formatMinuteOfDay(nowMinuteOfDay);

    return Positioned(
      top: top - PlanBPrimitives.spacing3,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Semantics(
          label: 'Current time $timeLabel',
          child: Row(
            key: const Key('calendar_now_line'),
            children: [
              Container(
                constraints: BoxConstraints(minWidth: gutterWidth),
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing2,
                  vertical: PlanBPrimitives.spacing1,
                ),
                decoration: BoxDecoration(
                  color: colors.colorsError,
                  borderRadius: BorderRadius.circular(
                    PlanBMetrics.currentTimeBorderRadius,
                  ),
                ),
                child: Text(
                  timeLabel,
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: colors.textOnBrand,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
              Container(
                width: PlanBPrimitives.size1,
                height: PlanBPrimitives.size1,
                decoration: BoxDecoration(
                  color: colors.colorsError,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Container(
                  height: PlanBPrimitives.border4,
                  color: colors.colorsError,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBlockBorderPainter extends CustomPainter {
  const _DashedBlockBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(PlanBPrimitives.border1),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = PlanBPrimitives.border2;

    const dash = PlanBPrimitives.spacing1;
    const gap = PlanBPrimitives.spacing1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBlockBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
