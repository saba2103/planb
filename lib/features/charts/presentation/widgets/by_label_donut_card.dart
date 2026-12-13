import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/features/charts/domain/charts_models.dart';
import 'package:planb/features/charts/presentation/widgets/charts_card.dart';

/// `"Time by label"` donut + tappable breakdown list rendered with `fl_chart`
/// `PieChart`, matching Figma `Charts-Labels` (`2176:70445`).
class ByLabelDonutCard extends StatefulWidget {
  const ByLabelDonutCard({
    required this.entries,
    required this.totalPlannedMin,
    required this.rangeSubtitle,
    super.key,
  });

  final List<LabelBreakdownEntry> entries;
  final int totalPlannedMin;
  final String rangeSubtitle;

  @override
  State<ByLabelDonutCard> createState() => _ByLabelDonutCardState();
}

class _ByLabelDonutCardState extends State<ByLabelDonutCard> {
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
    final entries = widget.entries;

    LabelBreakdownEntry? selectedEntry;
    if (_selectedKey != null) {
      for (final e in entries) {
        if (e.selectionKey == _selectedKey) {
          selectedEntry = e;
          break;
        }
      }
    }

    final summaryList = entries
        .map(
          (e) =>
              '${e.name} ${formatDurationLower(e.minutes)} '
              '(${e.percent} percent)',
        )
        .join(', ');
    final summary =
        'Time by label for ${widget.rangeSubtitle}, '
        '${formatDurationLower(widget.totalPlannedMin)} planned: $summaryList.';

    final sections = <PieChartSectionData>[
      for (final entry in entries)
        () {
          final isSelected = selectedEntry?.selectionKey == entry.selectionKey;
          final isDimmed = selectedEntry != null && !isSelected;
          final baseColor = LabelColour.resolveOrNoLabel(
            entry.colourKey,
            theme.brightness,
          );
          return PieChartSectionData(
            value: entry.minutes.toDouble(),
            color: isDimmed ? baseColor.withValues(alpha: 0.28) : baseColor,
            radius: isSelected ? 28 : 22,
            showTitle: false,
          );
        }(),
    ];

    final centerValue = selectedEntry == null
        ? formatDurationLower(widget.totalPlannedMin)
        : formatDurationLower(selectedEntry.minutes);
    final centerCaption = selectedEntry == null
        ? 'planned'
        : selectedEntry.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ChartsCard(
          key: const Key('charts_by_label_donut_card'),
          title: 'Time by label',
          subtitle: widget.rangeSubtitle,
          semanticsSummary: summary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: RepaintBoundary(
                  child: SizedBox(
                    width: 204,
                    height: 204,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            startDegreeOffset: -90,
                            sectionsSpace: 2,
                            centerSpaceRadius: 70,
                            pieTouchData: PieTouchData(
                              touchCallback: (event, response) {
                                if (event is! FlTapUpEvent) return;
                                final idx = response
                                    ?.touchedSection
                                    ?.touchedSectionIndex;
                                if (idx == null ||
                                    idx < 0 ||
                                    idx >= entries.length) {
                                  return;
                                }
                                _toggle(entries[idx].selectionKey);
                              },
                            ),
                            sections: sections,
                          ),
                          duration: Duration.zero,
                        ),
                        IgnorePointer(
                          child: SizedBox(
                            width: 120,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    centerValue,
                                    key: const Key(
                                      'charts_by_label_center_value',
                                    ),
                                    style: PlanBTypography.h5.copyWith(
                                      color: colors.textDefault,
                                    ),
                                  ),
                                ),
                                const SizedBox(
                                  height: PlanBPrimitives.spacing1,
                                ),
                                Text(
                                  centerCaption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: PlanBTypography.captionsSmMedium
                                      .copyWith(color: colors.textSecondary),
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
              const SizedBox(height: PlanBPrimitives.spacing3),
              for (final entry in entries)
                _LabelLegendRow(
                  key: Key('charts_by_label_row_${entry.selectionKey}'),
                  entry: entry,
                  swatchColor: LabelColour.resolveOrNoLabel(
                    entry.colourKey,
                    theme.brightness,
                  ),
                  selected: selectedEntry?.selectionKey == entry.selectionKey,
                  dimmed:
                      selectedEntry != null &&
                      selectedEntry.selectionKey != entry.selectionKey,
                  onTap: () => _toggle(entry.selectionKey),
                ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        Text(
          'Label colours come from Settings \u203A Labels. Tasks without a '
          'label show in grey.',
          style: PlanBTypography.captionsRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _LabelLegendRow extends StatelessWidget {
  const _LabelLegendRow({
    required this.entry,
    required this.swatchColor,
    required this.selected,
    required this.dimmed,
    required this.onTap,
    super.key,
  });

  final LabelBreakdownEntry entry;
  final Color swatchColor;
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
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing2,
                vertical: PlanBPrimitives.spacing2,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.surfaceBrandTint : null,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              ),
              child: Row(
                children: [
                  Container(
                    width: PlanBPrimitives.size4,
                    height: PlanBPrimitives.size4,
                    decoration: BoxDecoration(
                      color: swatchColor,
                      borderRadius: BorderRadius.circular(
                        PlanBPrimitives.border5,
                      ),
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2 + 2),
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
                      color: colors.textDefault,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${entry.percent}%',
                      textAlign: TextAlign.end,
                      style: PlanBTypography.captionsMedium.copyWith(
                        color: colors.textSecondary,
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
