import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// Day `"By label"` horizontal bar breakdown card matching Figma
/// `2175:70215` / `2183:75222`.
class DayByLabelCard extends StatefulWidget {
  const DayByLabelCard({
    required this.entries,
    required this.totalPlannedMin,
    super.key,
  });

  final List<LabelBreakdownEntry> entries;
  final int totalPlannedMin;

  @override
  State<DayByLabelCard> createState() => _DayByLabelCardState();
}

class _DayByLabelCardState extends State<DayByLabelCard> {
  String? _selectedKey;

  void _toggle(String key) {
    setState(() {
      _selectedKey = _selectedKey == key ? null : key;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final trackColor = chartsTrackColor(theme);

    final maxMinutes = widget.entries.fold<int>(
      1,
      (prev, e) => math.max(prev, e.minutes),
    );

    final summaryParts = widget.entries
        .map((e) => '${e.name} ${formatDurationLower(e.minutes)}')
        .join(', ');
    final summary =
        'Time by label, ${formatDurationLower(widget.totalPlannedMin)} '
        'planned: $summaryParts.';

    return ChartsCard(
      key: const Key('charts_day_by_label_card'),
      title: 'By label',
      subtitle: '${formatDurationLower(widget.totalPlannedMin)} planned',
      semanticsSummary: summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.entries.length; i++) ...[
            _LabelBarRow(
              entry: widget.entries[i],
              barColor: LabelColour.resolveOrNoLabel(
                widget.entries[i].colourKey,
                theme.brightness,
              ),
              trackColor: trackColor,
              fraction: (widget.entries[i].minutes / maxMinutes).clamp(
                0.04,
                1.0,
              ),
              selected: _selectedKey == widget.entries[i].selectionKey,
              dimmed:
                  _selectedKey != null &&
                  _selectedKey != widget.entries[i].selectionKey,
              onTap: () => _toggle(widget.entries[i].selectionKey),
            ),
            if (i < widget.entries.length - 1)
              const SizedBox(height: PlanBPrimitives.spacing1),
          ],
          if (_selectedKey != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Builder(
              builder: (context) {
                final entry = widget.entries.firstWhere(
                  (e) => e.selectionKey == _selectedKey,
                  orElse: () => widget.entries.first,
                );
                final taskWord = entry.taskCount == 1 ? 'task' : 'tasks';
                return ChartsSelectionReadout(
                  text:
                      '${entry.name}: ${formatDurationLower(entry.minutes)} '
                      '(${entry.percent}% · ${entry.taskCount} $taskWord)',
                );
              },
            ),
          ],
          if (widget.entries.isEmpty)
            Text(
              'No labeled tasks planned.',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _LabelBarRow extends StatelessWidget {
  const _LabelBarRow({
    required this.entry,
    required this.barColor,
    required this.trackColor,
    required this.fraction,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final LabelBreakdownEntry entry;
  final Color barColor;
  final Color trackColor;
  final double fraction;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final durationText = formatDurationLower(entry.minutes);

    return Semantics(
      button: true,
      selected: selected,
      label: '${entry.name}: $durationText, ${entry.percent} percent',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PlanBMetrics.layoutMinTapTarget,
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: dimmed ? 0.45 : 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: PlanBPrimitives.spacing1 + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: PlanBPrimitives.size2,
                        height: PlanBPrimitives.size2,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(
                            PlanBPrimitives.border4,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Expanded(
                        child: Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlanBTypography.captionsMedium.copyWith(
                            color: colors.textDefault,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: PlanBPrimitives.spacing2),
                      Text(
                        durationText,
                        style: PlanBTypography.captionsMedium.copyWith(
                          color: selected
                              ? colors.textDefault
                              : colors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing1 + 2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      PlanBPrimitives.border6,
                    ),
                    child: SizedBox(
                      height: PlanBPrimitives.size1,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(color: trackColor),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: fraction,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: BorderRadius.circular(
                                  PlanBPrimitives.border6,
                                ),
                              ),
                            ),
                          ),
                        ],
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
