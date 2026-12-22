import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/planb_chips.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_by_when.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/domain/evening_dump.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/presentation/pickers/task_duration_picker_sheet.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';

/// Small pill button used on the R4 cards (≥ 44 px tap target).
class DumpPillButton extends StatelessWidget {
  const DumpPillButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
    this.leadingIcon,
    this.onLongPress,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final IconData? leadingIcon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(PlanBPrimitives.border100);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing3,
                vertical: PlanBPrimitives.spacing2,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: radius,
                border: Border.all(color: borderColor ?? background),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: PlanBPrimitives.size7,
                      color: foreground,
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: PlanBTypography.captionsSmMedium.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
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

/// Card copy for the review card (Figma `2197:78721`).
({String title, String body}) dumpReviewCardCopy(DumpReviewSummary summary) {
  final waiting = summary.waitingCount;
  final title = waiting == 1
      ? '1 dump task is waiting'
      : '$waiting dump tasks are waiting';
  final slot = summary.slot;
  const nudge = 'Placing one now turns “someday” into a real plan.';
  if (slot == null) {
    return (title: title, body: 'No free time left today. $nudge');
  }
  final range = formatTimeRange(slot.startMinute, slot.endMinute);
  final fitting = summary.fittingCount;
  final fitPart = switch (fitting) {
    0 => 'Today’s free slot is $range.',
    _ when waiting == 1 => 'It fits into today’s free slot ($range).',
    1 => '1 of them fits into today’s free slot ($range).',
    _ => '$fitting of them fit into today’s free slot ($range).',
  };
  return (title: title, body: '$fitPart $nudge');
}

/// "4 dump tasks are waiting" review card at the top of Task Dump.
class DumpReviewCard extends StatelessWidget {
  const DumpReviewCard({
    required this.summary,
    required this.onReview,
    required this.onLater,
    super.key,
  });

  final DumpReviewSummary summary;
  final VoidCallback onReview;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final copy = dumpReviewCardCopy(summary);
    return Container(
      key: const Key('dump_review_card'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing4,
        PlanBPrimitives.spacing3,
        PlanBPrimitives.spacing4,
        PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: colors.sectionTaskDump.withValues(
          alpha: theme.isDark ? 0.16 : 0.1,
        ),
        border: Border.all(color: colors.sectionTaskDump),
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            copy.title,
            style: PlanBTypography.bodyBold.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            copy.body,
            key: const Key('dump_review_card_body'),
            style: PlanBTypography.captionsRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              DumpPillButton(
                key: const Key('dump_review_card_review'),
                label: 'Review & place',
                background: colors.sectionTaskDump,
                foreground: colors.textOnBrand,
                onTap: onReview,
              ),
              DumpPillButton(
                key: const Key('dump_review_card_later'),
                label: 'Later',
                background: colors.surfaceDefault,
                foreground: colors.textDefault,
                borderColor: colors.borderDefault,
                onTap: onLater,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Capture chip label for a when slot (Figma `2197:78733`).
String dumpWhenCaptureLabel(DumpWhenSlot slot) => switch (slot) {
  DumpWhenSlot.morning => 'This morning',
  DumpWhenSlot.afternoon => 'Afternoon',
  DumpWhenSlot.evening => 'Evening',
  DumpWhenSlot.later => 'Decide later',
};

/// Opens the existing duration picker for a dump task (Q38). Returns the
/// chosen minutes, or `null` when dismissed.
Future<int?> showDumpDurationPicker(BuildContext context, {int? initialMin}) {
  return showPlanBAdaptiveSheet<int>(
    context: context,
    builder: (_) => TaskDurationPickerSheet(
      initialDurationMin: initialMin ?? kDefaultTaskDurationMin,
    ),
  );
}

/// "When might you do this?" + "By when?" chips (Figma `2197:78729`), plus
/// the optional "How long?" chips (Q38, reusing the same chips).
///
/// Tapping a selected chip again clears it. Wrapped in a
/// [TextFieldTapRegion] so tapping a chip keeps the text field focused.
class DumpWhenByWhenPicker extends StatelessWidget {
  const DumpWhenByWhenPicker({
    required this.hints,
    required this.today,
    required this.onChanged,
    this.decorated = true,
    super.key,
  });

  final DumpCaptureHints hints;
  final DateTime today;
  final ValueChanged<DumpCaptureHints> onChanged;

  /// Draws the top border and padding used above the input bar.
  final bool decorated;

  Future<void> _pickDuration(BuildContext context) async {
    final picked = await showDumpDurationPicker(
      context,
      initialMin: hints.durationMin,
    );
    if (picked == null) return;
    onChanged(hints.withDuration(picked));
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: hints.pickedDate ?? today,
      firstDate: today,
      lastDate: addDays(today, 365 * 5),
    );
    if (picked == null) return;
    onChanged(
      hints.withByWhen(
        DumpByWhen.pickDate,
        pickedDate: DateTime.utc(picked.year, picked.month, picked.day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final picked = hints.byWhen == DumpByWhen.pickDate
        ? hints.pickedDate
        : null;
    final duration = hints.durationMin;
    final customDuration =
        duration != null && !kDumpDurationPresets.contains(duration)
        ? duration
        : null;

    Widget heading(String text, {bool optional = false}) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text,
            style: PlanBTypography.captionsMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.textDefault,
            ),
          ),
          if (optional) ...[
            const TextSpan(text: '  '),
            TextSpan(
              text: 'Optional',
              style: PlanBTypography.captionsSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        heading('When might you do this?', optional: true),
        Wrap(
          spacing: PlanBPrimitives.spacing2,
          children: [
            for (final slot in DumpWhenSlot.values)
              PlanBChipSm(
                key: Key('dump_when_chip_${slot.key}'),
                label: dumpWhenCaptureLabel(slot),
                selected: hints.whenSlot == slot,
                selectedColor: colors.sectionTaskDump,
                onTap: () => onChanged(
                  hints.withWhen(hints.whenSlot == slot ? null : slot),
                ),
              ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        heading('By when?'),
        Wrap(
          spacing: PlanBPrimitives.spacing2,
          children: [
            PlanBChipSm(
              key: const Key('dump_by_when_none'),
              label: 'No deadline',
              selected: hints.byWhen == DumpByWhen.none,
              onTap: () => onChanged(hints.withByWhen(DumpByWhen.none)),
            ),
            PlanBChipSm(
              key: const Key('dump_by_when_this_week'),
              label: 'This week',
              selected: hints.byWhen == DumpByWhen.thisWeek,
              onTap: () => onChanged(
                hints.withByWhen(
                  hints.byWhen == DumpByWhen.thisWeek
                      ? DumpByWhen.none
                      : DumpByWhen.thisWeek,
                ),
              ),
            ),
            PlanBChipSm(
              key: const Key('dump_by_when_pick_date'),
              label: picked == null
                  ? 'Pick a date'
                  : formatDumpShortWeekdayDate(picked),
              leadingIcon: Icons.calendar_today_outlined,
              selected: picked != null,
              onTap: () => _pickDate(context),
            ),
          ],
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        heading('How long?', optional: true),
        Wrap(
          spacing: PlanBPrimitives.spacing2,
          children: [
            for (final preset in kDumpDurationPresets)
              PlanBChipSm(
                key: Key('dump_duration_chip_$preset'),
                label: formatDurationLower(preset),
                selected: duration == preset,
                onTap: () => onChanged(
                  hints.withDuration(duration == preset ? null : preset),
                ),
              ),
            PlanBChipSm(
              key: const Key('dump_duration_other'),
              label: customDuration == null
                  ? 'Other'
                  : formatDurationLower(customDuration),
              leadingIcon: Icons.timer_outlined,
              selected: customDuration != null,
              onTap: () => customDuration != null
                  ? onChanged(hints.withDuration(null))
                  : _pickDuration(context),
            ),
          ],
        ),
      ],
    );

    return TextFieldTapRegion(
      child: decorated
          ? Container(
              key: const Key('dump_when_by_when_picker'),
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                PlanBPrimitives.spacing5,
                PlanBPrimitives.spacing3,
                PlanBPrimitives.spacing5,
                PlanBPrimitives.spacing2,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceDefault,
                border: Border(top: BorderSide(color: colors.borderDefault)),
              ),
              child: content,
            )
          : KeyedSubtree(
              key: const Key('dump_when_by_when_picker'),
              child: content,
            ),
    );
  }
}

/// By-when tag on a dump row. Overdue is calm: secondary text with a small
/// clock icon, never red.
class DumpByWhenTag extends StatelessWidget {
  const DumpByWhenTag({required this.item, required this.today, super.key});

  final DumpTaskModel item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final label = formatDumpByWhenTag(item, today);
    if (label == null) return const SizedBox.shrink();
    final colors = context.planBColors;
    final overdue = isDumpOverdue(item, today);
    return Container(
      key: Key('dump_by_when_tag_${item.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing1 / 2,
      ),
      decoration: BoxDecoration(
        color: overdue
            ? colors.surfaceSecondary
            : colors.sectionTaskDump.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(PlanBMetrics.chipSmBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            overdue ? Icons.schedule_rounded : Icons.flag_outlined,
            size: PlanBPrimitives.size6,
            color: colors.textSecondary,
          ),
          const SizedBox(width: PlanBPrimitives.spacing1),
          Flexible(
            child: Text(
              label,
              style: PlanBTypography.captionsSmMedium.copyWith(
                color: overdue ? colors.textSecondary : colors.textDefault,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eyebrow for the evening card: "9:30 PM · 30 MIN BEFORE SLEEP".
String eveningDumpEyebrow(EveningDumpPrompt? prompt) {
  if (prompt == null) return 'TONIGHT';
  return '${formatMinuteOfDay(prompt.fireMinute)} · '
      '$kEveningDumpLeadMin MIN BEFORE SLEEP';
}

/// Evening voice dump prompt (Figma `2197:78751`).
class EveningDumpPromptCard extends StatelessWidget {
  const EveningDumpPromptCard({
    required this.prompt,
    required this.onSpeak,
    required this.onNotTonight,
    super.key,
  });

  final EveningDumpPrompt? prompt;
  final VoidCallback onSpeak;
  final VoidCallback onNotTonight;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    // Fixed dark card in both themes, like the Figma frame.
    const background = PlanBPrimitives.primaryNeutral950;
    const foreground = PlanBPrimitives.primaryNeutral0;
    return Container(
      key: const Key('evening_dump_card'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing4,
        PlanBPrimitives.spacing3,
        PlanBPrimitives.spacing4,
        PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: colors.borderDefault),
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.nightlight_round,
                size: PlanBPrimitives.size6,
                color: foreground,
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Expanded(
                child: Text(
                  eveningDumpEyebrow(prompt),
                  style: PlanBTypography.captionsSmBold.copyWith(
                    color: foreground,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            kEveningDumpPromptTitle,
            style: PlanBTypography.h6.copyWith(color: foreground),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            'Say it once and let it go. It lands here in your Task Dump for '
            'the morning.',
            style: PlanBTypography.captionsRegular.copyWith(color: foreground),
          ),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            children: [
              DumpPillButton(
                key: const Key('evening_dump_speak'),
                label: 'Hold to speak',
                leadingIcon: Icons.mic_none_rounded,
                background: colors.sectionTaskDump,
                foreground: colors.textOnBrand,
                onTap: onSpeak,
                onLongPress: onSpeak,
              ),
              DumpPillButton(
                key: const Key('evening_dump_not_tonight'),
                label: 'Not tonight',
                background: background,
                foreground: foreground,
                borderColor: PlanBPrimitives.primaryNeutral700,
                onTap: onNotTonight,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
