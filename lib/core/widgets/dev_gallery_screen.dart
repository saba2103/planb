import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

/// Debug-only component gallery (`/dev/gallery`) showcasing every PlanB token
/// and shared widget across light and dark modes.
class DevGalleryScreen extends ConsumerStatefulWidget {
  const DevGalleryScreen({super.key});

  @override
  ConsumerState<DevGalleryScreen> createState() => _DevGalleryScreenState();
}

class _DevGalleryScreenState extends ConsumerState<DevGalleryScreen> {
  bool _toggleOn = true;
  bool _toggleOff = false;
  bool _chipSelected = true;
  LabelColour _selectedColour = LabelColour.blue;
  String? _lastMenuChoice;
  final _filledController = TextEditingController(text: 'Deep work sprint');
  final _errorController = TextEditingController(text: 'Overlap at 2 PM');

  @override
  void dispose() {
    _filledController.dispose();
    _errorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final colors = theme.colors;
    final isDark = theme.isDark;

    return Scaffold(
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Component Gallery',
            showBackButton: Navigator.of(context).canPop(),
            onBackPressed: () => Navigator.of(context).maybePop(),
            trailingAction: PlanBButton(
              label: isDark ? 'Light' : 'Dark',
              variant: PlanBButtonVariant.secondary,
              compact: true,
              leadingIcon: isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              onPressed: () {
                ref
                    .read(themeModeControllerProvider.notifier)
                    .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
              },
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
              children: [
                _SectionHeader(
                  title: 'Semantic & Accent Colours',
                  subtitle: isDark ? 'Dark mode tokens' : 'Light mode tokens',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Wrap(
                  spacing: PlanBPrimitives.spacing2,
                  runSpacing: PlanBPrimitives.spacing2,
                  children: [
                    _ColorTokenChip('Brand Blue', colors.surfaceBrand),
                    _ColorTokenChip('Fixed', colors.semanticFixed),
                    _ColorTokenChip('Flexible', colors.semanticFlexible),
                    _ColorTokenChip('Calendar', colors.sectionCalendar),
                    _ColorTokenChip('Todo', colors.sectionTodo),
                    _ColorTokenChip('Task Dump', colors.sectionTaskDump),
                    for (final c in LabelColour.values)
                      _ColorTokenChip(c.label, c.resolve(theme.brightness)),
                    _ColorTokenChip(
                      'No label',
                      LabelColour.noLabel(theme.brightness),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Available Hatched Fill',
                  subtitle: 'Reused by duration strip, donut and timeline',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
                  child: SizedBox(
                    height: PlanBPrimitives.size12,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 8,
                          child: ColoredBox(color: colors.semanticFixed),
                        ),
                        Expanded(
                          flex: 5,
                          child: ColoredBox(color: colors.semanticFlexible),
                        ),
                        const Expanded(flex: 11, child: HatchedFill()),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Buttons',
                  subtitle:
                      'Primary, Secondary, Tertiary, Outline, Ghost · states',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                for (final variant in PlanBButtonVariant.values) ...[
                  Text(
                    variant.name.toUpperCase(),
                    style: PlanBTypography.captionsSmBold.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                  Wrap(
                    spacing: PlanBPrimitives.spacing2,
                    runSpacing: PlanBPrimitives.spacing2,
                    children: [
                      PlanBButton(
                        label: 'Default',
                        variant: variant,
                        leadingIcon: Icons.add_box_outlined,
                        onPressed: () {},
                      ),
                      PlanBButton(
                        label: 'Hover',
                        variant: variant,
                        previewState: PlanBButtonPreviewState.hover,
                        onPressed: () {},
                      ),
                      PlanBButton(
                        label: 'Pressed',
                        variant: variant,
                        previewState: PlanBButtonPreviewState.pressed,
                        onPressed: () {},
                      ),
                      PlanBButton(
                        label: 'Disabled',
                        variant: variant,
                        onPressed: null,
                      ),
                    ],
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing4),
                ],
                const SizedBox(height: PlanBPrimitives.spacing4),
                const _SectionHeader(
                  title: 'Text Inputs',
                  subtitle: 'Default, filled, error, disabled',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                const PlanBTextInput(
                  title: 'Task Name',
                  placeholder: 'e.g. Gym session',
                  trailingIcon: Icons.edit_outlined,
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                PlanBTextInput(
                  title: 'Filled Input',
                  controller: _filledController,
                  trailingIcon: Icons.close_rounded,
                  onTrailingTap: _filledController.clear,
                  trailingSemanticLabel: 'Clear text',
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                PlanBTextInput(
                  title: 'Time Conflict',
                  controller: _errorController,
                  errorText: 'Fixed tasks cannot overlap each other.',
                  trailingIcon: Icons.error_outline_rounded,
                ),
                const SizedBox(height: PlanBPrimitives.spacing4),
                const PlanBTextInput(
                  title: 'Disabled Input',
                  placeholder: 'Unavailable',
                  enabled: false,
                  trailingIcon: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Chips & Toggle',
                  subtitle: 'Chip-sm, FilterChip tones, Toggle off/on',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Wrap(
                  spacing: PlanBPrimitives.spacing2,
                  runSpacing: PlanBPrimitives.spacing2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PlanBChipSm(
                      label: 'Today',
                      selected: _chipSelected,
                      onTap: () =>
                          setState(() => _chipSelected = !_chipSelected),
                    ),
                    PlanBChipSm(
                      label: 'Tomorrow',
                      selected: !_chipSelected,
                      onTap: () =>
                          setState(() => _chipSelected = !_chipSelected),
                    ),
                    PlanBFilterChip(label: 'Neutral', onTap: () {}),
                    PlanBFilterChip(
                      label: 'In Progress',
                      tone: PlanBFilterChipTone.wip,
                      onTap: () {},
                    ),
                    PlanBFilterChip(
                      label: '2 Overdue',
                      tone: PlanBFilterChipTone.overdue,
                      onTap: () {},
                    ),
                    PlanBFilterChip(
                      label: 'All Tasks',
                      tone: PlanBFilterChipTone.brand,
                      onTap: () {},
                    ),
                    PlanBFilterChip(
                      label: 'Selected',
                      tone: PlanBFilterChipTone.inverted,
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Row(
                  children: [
                    PlanBToggle(
                      value: _toggleOff,
                      semanticLabel: 'Repeat off',
                      onChanged: (v) => setState(() => _toggleOff = v),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Text(
                      _toggleOff ? 'On' : 'Off',
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing6),
                    PlanBToggle(
                      value: _toggleOn,
                      semanticLabel: 'Repeat on',
                      onChanged: (v) => setState(() => _toggleOn = v),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Text(
                      _toggleOn ? 'On' : 'Off',
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Colour Swatch Picker',
                  subtitle: '8 label palette keys',
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                PlanBColourSwatchPicker(
                  selected: _selectedColour,
                  onSelected: (c) => setState(() => _selectedColour = c),
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Task Type Icons & Task List Items',
                  subtitle: 'Fixed (lock), Flexible (⇄), Untimed, Free Slot',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Row(
                  children: [
                    const PlanBTaskTypeIcon(kind: TaskKind.fixed),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Text(
                      'Fixed',
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing5),
                    const PlanBTaskTypeIcon(kind: TaskKind.flexible),
                    const SizedBox(width: PlanBPrimitives.spacing2),
                    Text(
                      'Flexible',
                      style: PlanBTypography.bodyMedium.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                PlanBTaskListItem(
                  title: 'Sleep',
                  kind: TaskKind.fixed,
                  labelColour: LabelColour.green,
                  durationLabel: '8 Hours',
                  timeRangeLabel: '12 AM - 8 AM',
                  onTap: () {},
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                PlanBTaskListItem(
                  title: 'Gym',
                  kind: TaskKind.flexible,
                  labelColour: LabelColour.blue,
                  durationLabel: '1 Hour',
                  timeRangeLabel: '7 PM - 8 PM',
                  onTap: () {},
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                PlanBTaskListItem(
                  title: 'Read book (Anytime)',
                  kind: TaskKind.flexible,
                  durationLabel: '45m',
                  onTap: () {},
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                PlanBTaskListItem(
                  title: 'Add New Task',
                  kind: TaskKind.flexible,
                  durationLabel: '5H 30M',
                  timeRangeLabel: '3 PM - 8:30 PM',
                  isFreeSlot: true,
                  onTap: () {},
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Options Menu',
                  subtitle: 'Normal and destructive actions',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                Row(
                  children: [
                    PlanBOptionsMenu<String>(
                      items: const [
                        PlanBOptionsMenuItem(
                          value: 'schedule',
                          label: 'Add to Calendar',
                          icon: Icons.calendar_today_outlined,
                        ),
                        PlanBOptionsMenuItem(
                          value: 'edit',
                          label: 'Edit',
                          icon: Icons.edit_outlined,
                        ),
                        PlanBOptionsMenuItem(
                          value: 'delete',
                          label: 'Delete',
                          icon: Icons.delete_outline_rounded,
                          isDestructive: true,
                        ),
                      ],
                      onSelected: (v) => setState(() => _lastMenuChoice = v),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing3),
                    Expanded(
                      child: Text(
                        _lastMenuChoice == null
                            ? 'Tap ⋮ to open options menu'
                            : 'Selected: $_lastMenuChoice',
                        style: PlanBTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PlanBPrimitives.spacing2),
                Container(
                  padding: const EdgeInsets.all(PlanBMetrics.optionsPaddingX),
                  decoration: BoxDecoration(
                    color: colors.surfaceDefault,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.optionsBorderRadius,
                    ),
                    border: Border.all(color: colors.borderDefault),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PlanBOptionsItemRow(
                        label: 'Add to Calendar',
                        icon: Icons.calendar_today_outlined,
                      ),
                      PlanBOptionsItemRow(
                        label: 'Edit (hover preview)',
                        icon: Icons.edit_outlined,
                        highlighted: true,
                      ),
                      PlanBOptionsItemRow(
                        label: 'Delete',
                        icon: Icons.delete_outline_rounded,
                        isDestructive: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Title Bars',
                  subtitle:
                      'Brand + Section variants (Surface, Blue, Green, Orange)',
                ),
                const SizedBox(height: PlanBPrimitives.spacing3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
                  child: Column(
                    children: [
                      PlanBTitleBar.brand(onCtaPressed: () {}),
                      const SizedBox(height: PlanBPrimitives.spacing2),
                      PlanBTitleBar.section(
                        title: 'Calendar',
                        tone: PlanBTitleBarTone.blue,
                        onBackPressed: () {},
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing2),
                      PlanBTitleBar.section(
                        title: 'Todo',
                        tone: PlanBTitleBarTone.green,
                        onBackPressed: () {},
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing2),
                      PlanBTitleBar.section(
                        title: 'Task Dump',
                        tone: PlanBTitleBarTone.orange,
                        onBackPressed: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PlanBPrimitives.spacing6),
                const _SectionHeader(
                  title: 'Empty State',
                  subtitle: 'Calm prompt + secondary action',
                ),
                PlanBEmptyState(
                  message: 'Nothing logged yet',
                  actionLabel: 'Dump a task',
                  onAction: () {},
                ),
                const _SectionHeader(
                  title: 'Footer',
                  subtitle: 'Screen tagline + Team Plan B credit',
                ),
                const PlanBFooter(tagline: PlanBFooter.homeTagline),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        const SizedBox(height: PlanBPrimitives.spacing1),
        Text(
          subtitle,
          style: PlanBTypography.paragraphSmRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ColorTokenChip extends StatelessWidget {
  const _ColorTokenChip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing1,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceTertiaryLight2,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: PlanBPrimitives.size6,
            height: PlanBPrimitives.size6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: PlanBPrimitives.spacing2),
          Text(
            label,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textDefault,
            ),
          ),
        ],
      ),
    );
  }
}
