import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/todo/domain/todo_filter.dart';

/// Right-column cards on Desktop Todo (`PlanB/Desktop-Todo` `2185:75836`):
/// Filter chips, This week counts, and the calm "Todos vs tasks" explainer.
class TodoDesktopSideRail extends StatelessWidget {
  const TodoDesktopSideRail({
    required this.selectedFilter,
    required this.summary,
    required this.onSelectFilter,
    super.key,
  });

  final TodoDesktopFilter selectedFilter;
  final TodoWeekSummary summary;
  final ValueChanged<TodoDesktopFilter> onSelectFilter;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlanBResponsiveCard(
          key: const Key('todo_desktop_filter_card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter',
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              Wrap(
                spacing: PlanBPrimitives.spacing2,
                runSpacing: PlanBPrimitives.spacing2,
                children: [
                  _FilterChipPill(
                    key: const Key('todo_filter_all'),
                    label: 'All',
                    selected: selectedFilter == TodoDesktopFilter.all,
                    onTap: () => onSelectFilter(TodoDesktopFilter.all),
                  ),
                  _FilterChipPill(
                    key: const Key('todo_filter_today'),
                    label: 'Today',
                    selected: selectedFilter == TodoDesktopFilter.today,
                    onTap: () => onSelectFilter(TodoDesktopFilter.today),
                  ),
                  _FilterChipPill(
                    key: const Key('todo_filter_overdue'),
                    label: summary.overdueCount > 0
                        ? 'Overdue \u00B7 ${summary.overdueCount}'
                        : 'Overdue',
                    selected: selectedFilter == TodoDesktopFilter.overdue,
                    destructive: summary.overdueCount > 0,
                    onTap: () => onSelectFilter(TodoDesktopFilter.overdue),
                  ),
                  _FilterChipPill(
                    key: const Key('todo_filter_upcoming'),
                    label: 'Upcoming',
                    selected: selectedFilter == TodoDesktopFilter.upcoming,
                    onTap: () => onSelectFilter(TodoDesktopFilter.upcoming),
                  ),
                  _FilterChipPill(
                    key: const Key('todo_filter_done'),
                    label: 'Done',
                    selected: selectedFilter == TodoDesktopFilter.done,
                    onTap: () => onSelectFilter(TodoDesktopFilter.done),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        PlanBResponsiveCard(
          key: const Key('todo_desktop_week_summary_card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'This week',
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              _StatCountRow(
                dotColor: colors.sectionTodo,
                label: 'Done',
                count: summary.doneCount,
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              _StatCountRow(
                dotColor: colors.surfaceBrand,
                label: 'Still open',
                count: summary.openCount,
              ),
              const SizedBox(height: PlanBPrimitives.spacing3),
              _StatCountRow(
                dotColor: colors.colorsError,
                label: 'Overdue',
                count: summary.overdueCount,
              ),
            ],
          ),
        ),
        const SizedBox(height: PlanBPrimitives.spacing5),
        PlanBResponsiveCard(
          key: const Key('todo_desktop_info_card'),
          backgroundColor: colors.surfaceBrandTint,
          borderColor: colors.surfaceBrandTint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Todos vs tasks',
                style: PlanBTypography.bodyBold.copyWith(
                  color: colors.textBrand,
                ),
              ),
              const SizedBox(height: PlanBPrimitives.spacing2),
              Text(
                'Todos are quick ticks with a date. Tasks take time on your '
                'calendar. Unticked todos stay on their date and show as '
                'overdue.',
                style: PlanBTypography.captionsRegular.copyWith(
                  color: colors.textDefault,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final String label;
  final bool selected;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final bg = selected
        ? colors.surfaceInvert
        : planBResponsiveCardSurface(theme);
    final fg = selected
        ? colors.textInvert
        : destructive
        ? colors.colorsError
        : colors.textDefault;
    final borderColor = selected
        ? colors.surfaceInvert
        : destructive
        ? colors.colorsError
        : colors.borderInvert;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
          side: BorderSide(color: borderColor),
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
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: PlanBTypography.captionsMedium.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCountRow extends StatelessWidget {
  const _StatCountRow({
    required this.dotColor,
    required this.label,
    required this.count,
  });

  final Color dotColor;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Row(
      children: [
        Container(
          width: PlanBPrimitives.size1,
          height: PlanBPrimitives.size1,
          decoration: BoxDecoration(
            color: dotColor,
            borderRadius: BorderRadius.circular(PlanBPrimitives.border5),
          ),
        ),
        const SizedBox(width: PlanBPrimitives.spacing2),
        Expanded(
          child: Text(
            label,
            style: PlanBTypography.bodyMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ),
        Text(
          '$count',
          style: PlanBTypography.bodyBold.copyWith(color: colors.textDefault),
        ),
      ],
    );
  }
}
