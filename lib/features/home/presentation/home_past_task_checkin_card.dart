import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/presentation/pickers/task_duration_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Optional one-tap check-in card for the most recent past Flexible task today
/// without a check-in (R1 Home revamp, Figma `2196:78745`).
///
/// Dismissing or ignoring changes nothing (the task still counts as completed).
/// Tapping `"Ran over +"` asks for the actual duration with quick picks
/// (`+15m`, `+30m`, `+1h`, `Custom`).
class HomePastTaskCheckinCard extends StatefulWidget {
  const HomePastTaskCheckinCard({
    required this.task,
    required this.onAsPlanned,
    required this.onSkipped,
    required this.onRanOver,
    required this.onDismiss,
    super.key,
  });

  final DayTask task;
  final VoidCallback onAsPlanned;
  final VoidCallback onSkipped;
  final ValueChanged<int> onRanOver;
  final VoidCallback onDismiss;

  @override
  State<HomePastTaskCheckinCard> createState() =>
      _HomePastTaskCheckinCardState();
}

class _HomePastTaskCheckinCardState extends State<HomePastTaskCheckinCard> {
  bool _showRanOverPicker = false;

  @override
  void didUpdateWidget(covariant HomePastTaskCheckinCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.id != widget.task.id ||
        oldWidget.task.date != widget.task.date) {
      _showRanOverPicker = false;
    }
  }

  Future<void> _openCustomDurationPicker() async {
    final suggested = (widget.task.durationMin + 15).clamp(
      1,
      kMaxTaskDurationMin,
    );
    final picked = await showPlanBAdaptiveSheet<int>(
      context: context,
      builder: (_) => TaskDurationPickerSheet(initialDurationMin: suggested),
    );
    if (!mounted || picked == null || picked <= 0) return;
    widget.onRanOver(picked);
  }

  void _selectExtraMinutes(int extraMin) {
    final actual = (widget.task.durationMin + extraMin).clamp(
      1,
      kMaxTaskDurationMin,
    );
    widget.onRanOver(actual);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final task = widget.task;
    final dotColor = task.label != null
        ? LabelColour.resolveOrNoLabel(task.label!.colourKey, theme.brightness)
        : colors.semanticFlexible;
    final endedText = task.endMinute == null
        ? ''
        : ' \u00B7 ended ${formatMinuteOfDay(task.endMinute!)}';
    final flexiblePillTextColor = theme.isDark
        ? colors.colorsYellow
        : PlanBPrimitives.primaryWarning700;

    return Container(
      key: const Key('home_checkin_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        border: Border.all(color: colors.borderTertiaryLight),
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: PlanBPrimitives.size2,
                height: PlanBPrimitives.size2,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  '${task.title}$endedText',
                  style: PlanBTypography.bodyBold.copyWith(
                    color: colors.textDefault,
                  ),
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlanBPrimitives.spacing3,
                  vertical: PlanBPrimitives.spacing1,
                ),
                decoration: BoxDecoration(
                  color: colors.colorsWarningLight,
                  borderRadius: BorderRadius.circular(
                    PlanBPrimitives.border100,
                  ),
                ),
                child: Text(
                  'Flexible',
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: flexiblePillTextColor,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Dismiss check-in',
                child: InkWell(
                  key: const Key('home_checkin_dismiss'),
                  onTap: widget.onDismiss,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: PlanBMetrics.layoutMinTapTarget,
                    height: PlanBMetrics.layoutMinTapTarget,
                    child: Icon(
                      Icons.close_rounded,
                      size: PlanBPrimitives.size8,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Text(
            'How did it go? Optional. If you skip this, it still counts as '
            'completed.',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              _CheckinChip(
                key: const Key('home_checkin_as_planned'),
                leadingIcon: Icons.check_rounded,
                label: 'As planned',
                backgroundColor: colors.surfaceSecondary,
                foregroundColor: colors.textDefault,
                onTap: widget.onAsPlanned,
              ),
              _CheckinChip(
                key: const Key('home_checkin_skipped'),
                label: 'Skipped',
                backgroundColor: colors.surfaceDefault,
                foregroundColor: colors.textDefault,
                borderColor: colors.borderTertiaryLight,
                onTap: widget.onSkipped,
              ),
              _CheckinChip(
                key: const Key('home_checkin_ran_over'),
                label: 'Ran over +',
                backgroundColor: _showRanOverPicker
                    ? colors.surfaceBrandTint
                    : colors.surfaceDefault,
                foregroundColor: _showRanOverPicker
                    ? colors.textBrand
                    : colors.textDefault,
                borderColor: _showRanOverPicker
                    ? colors.borderBrand
                    : colors.borderTertiaryLight,
                onTap: () {
                  setState(() {
                    _showRanOverPicker = !_showRanOverPicker;
                  });
                },
              ),
            ],
          ),
          if (_showRanOverPicker) ...[
            const SizedBox(height: PlanBPrimitives.spacing3),
            Text(
              'Actual duration '
              '(planned ${formatDurationLower(task.durationMin)}):',
              key: const Key('home_checkin_ran_over_prompt'),
              style: PlanBTypography.captionsMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Wrap(
              spacing: PlanBPrimitives.spacing2,
              runSpacing: PlanBPrimitives.spacing2,
              children: [
                _CheckinChip(
                  key: const Key('home_checkin_overrun_15'),
                  label: '+15m',
                  backgroundColor: colors.surfaceSecondary,
                  foregroundColor: colors.textDefault,
                  onTap: () => _selectExtraMinutes(15),
                ),
                _CheckinChip(
                  key: const Key('home_checkin_overrun_30'),
                  label: '+30m',
                  backgroundColor: colors.surfaceSecondary,
                  foregroundColor: colors.textDefault,
                  onTap: () => _selectExtraMinutes(30),
                ),
                _CheckinChip(
                  key: const Key('home_checkin_overrun_60'),
                  label: '+1h',
                  backgroundColor: colors.surfaceSecondary,
                  foregroundColor: colors.textDefault,
                  onTap: () => _selectExtraMinutes(60),
                ),
                _CheckinChip(
                  key: const Key('home_checkin_overrun_custom'),
                  label: 'Custom',
                  backgroundColor: colors.surfaceDefault,
                  foregroundColor: colors.textBrand,
                  borderColor: colors.borderBrand,
                  onTap: _openCustomDurationPicker,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckinChip extends StatelessWidget {
  const _CheckinChip({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    super.key,
    this.leadingIcon,
    this.borderColor,
  });

  final IconData? leadingIcon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: backgroundColor,
        shape: StadiumBorder(
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: PlanBPrimitives.size6,
                      color: foregroundColor,
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1),
                  ],
                  Text(
                    label,
                    style: PlanBTypography.captionsMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: foregroundColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
