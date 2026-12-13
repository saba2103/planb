import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';

/// Horizontally scrolling strip of date chips (`"21 Thu"`) matching Figma
/// Molecules/Date Strip (`1968:35037`) and Atoms/Calendar Strip (`1968:34970`).
///
/// - Today (unselected): outlined in Brand Blue.
/// - Selected day: filled Brand Blue with white text.
/// - Default day: subtle surface border.
class CalendarDateStrip extends StatefulWidget {
  const CalendarDateStrip({
    required this.selectedDate,
    required this.today,
    required this.onSelectDate,
    super.key,
  });

  final DateTime selectedDate;
  final DateTime today;
  final ValueChanged<DateTime> onSelectDate;

  @override
  State<CalendarDateStrip> createState() => _CalendarDateStripState();
}

class _CalendarDateStripState extends State<CalendarDateStrip> {
  static const double _chipWidth = PlanBPrimitives.size17;
  static const double _chipGap = PlanBPrimitives.spacing2;
  static const double _horizontalPadding = PlanBPrimitives.spacing5;

  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant CalendarDateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameCalendarDate(oldWidget.selectedDate, widget.selectedDate)) {
      final monthChanged =
          oldWidget.selectedDate.year != widget.selectedDate.year ||
          oldWidget.selectedDate.month != widget.selectedDate.month;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSelected(animate: !monthChanged);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected({required bool animate}) {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!position.hasViewportDimension || !position.hasContentDimensions) {
      return;
    }
    final viewportWidth = position.viewportDimension;
    final index = (widget.selectedDate.day - 1).clamp(0, 30);
    final chipCenter =
        _horizontalPadding + index * (_chipWidth + _chipGap) + _chipWidth / 2;
    final target = (chipCenter - viewportWidth / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = calendarDatesInMonth(widget.selectedDate);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final effectiveChipWidth = (_chipWidth * textScale.clamp(1.0, 1.5))
        .roundToDouble();

    return SingleChildScrollView(
      key: const Key('calendar_date_strip'),
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) const SizedBox(width: _chipGap),
            _DateChip(
              date: days[i],
              width: effectiveChipWidth,
              isToday: isSameCalendarDate(days[i], widget.today),
              isSelected: isSameCalendarDate(days[i], widget.selectedDate),
              onTap: () => widget.onSelectDate(days[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.date,
    required this.width,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime date;
  final double width;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final dayNumber = '${date.day}';
    final weekday = weekdayShortName(date.weekday);
    final iso = formatIsoDate(date);

    final bgColor = isSelected ? colors.surfaceBrand : colors.surfaceDefault;
    final borderColor = isSelected
        ? colors.surfaceBrand
        : isToday
        ? colors.borderBrand
        : colors.borderTertiaryLight;
    final borderWidth = isToday && !isSelected
        ? PlanBPrimitives.border3
        : PlanBMetrics.dateBlockBorderWidth;
    final fgColor = isSelected
        ? colors.textOnBrand
        : isToday
        ? colors.textBrand
        : colors.textDefault;

    final semanticLabel = isToday
        ? 'Today, ${formatWeekdayDayMonth(date)}'
        : formatWeekdayDayMonth(date);

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel,
      child: InkWell(
        key: Key('calendar_date_chip_$iso'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBMetrics.dateBlockBorderRadius),
        child: Container(
          width: width,
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: PlanBMetrics.dateBlockPaddingX,
            vertical: PlanBPrimitives.spacing3,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(
              PlanBMetrics.dateBlockBorderRadius,
            ),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                dayNumber,
                style: PlanBTypography.h6.copyWith(color: fgColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: PlanBPrimitives.spacing1),
              Text(
                weekday,
                style: PlanBTypography.bodySemiBold.copyWith(color: fgColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
