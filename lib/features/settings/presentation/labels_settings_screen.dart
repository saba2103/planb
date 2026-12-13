import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_empty_state.dart';
import 'package:planb/core/widgets/planb_options_menu.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/settings/presentation/widgets/label_editor_sheet.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';

/// Labels management screen (`/settings/labels`) adapted from Figma
/// `PlanB/Settings-Labels` (`2177:70651`) and `PlanB/Settings-Labels-New`
/// (`2177:70809`).
class LabelsSettingsScreen extends ConsumerWidget {
  const LabelsSettingsScreen({super.key});

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _openCreateLabel(BuildContext context, WidgetRef ref) async {
    final actions = ref.read(settingsActionsControllerProvider.notifier);
    await showLabelEditorSheet(
      context,
      onSave: ({required name, required colour}) async {
        final result = await actions.createLabel(name: name, colour: colour);
        return result.error;
      },
    );
  }

  Future<void> _openEditLabel(
    BuildContext context,
    WidgetRef ref,
    LabelWithCount item,
  ) async {
    final actions = ref.read(settingsActionsControllerProvider.notifier);
    await showLabelEditorSheet(
      context,
      existingLabel: item.label,
      onSave: ({required name, required colour}) async {
        final result = await actions.updateLabel(
          existingLabel: item.label,
          name: name,
          colour: colour,
        );
        return result.error;
      },
    );
  }

  Future<void> _confirmDeleteLabel(
    BuildContext context,
    WidgetRef ref,
    LabelWithCount item,
  ) async {
    final confirmed = await showDeleteLabelConfirmDialog(
      context,
      labelName: item.label.name,
      taskCount: item.taskCount,
    );
    if (!confirmed || !context.mounted) return;
    final error = await ref
        .read(settingsActionsControllerProvider.notifier)
        .deleteLabel(item.label.id);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.planB;
    final colors = theme.colors;
    final initial = ref.watch(currentAvatarInitialProvider);
    final labelsAsync = ref.watch(labelsWithCountsProvider);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Labels',
            avatarInitials: initial,
            onBackPressed: () => _navigateBack(context),
          ),
          Expanded(
            child: labelsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => SettingsScrollBody(
                children: [
                  PlanBEmptyState(
                    message: 'Could not load labels right now.',
                    actionLabel: 'New Label',
                    onAction: () => _openCreateLabel(context, ref),
                  ),
                ],
              ),
              data: (items) {
                return SettingsScrollBody(
                  children: [
                    Text(
                      'Each label owns its colour, so every task with that '
                      'label looks the same everywhere. Tasks without a label '
                      'are grey.',
                      style: PlanBTypography.paragraphSmRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.spacing5),
                    if (items.isEmpty)
                      PlanBEmptyState(
                        message:
                            'No labels yet. Create your first label to colour '
                            'your day consistently.',
                        actionLabel: 'New Label',
                        onAction: () => _openCreateLabel(context, ref),
                      )
                    else ...[
                      SettingsSectionGroup(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) const SettingsDivider(),
                            _LabelListRow(
                              item: items[i],
                              onTap: () =>
                                  _openEditLabel(context, ref, items[i]),
                              onEdit: () =>
                                  _openEditLabel(context, ref, items[i]),
                              onDelete: () =>
                                  _confirmDeleteLabel(context, ref, items[i]),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: PlanBPrimitives.spacing5),
                      _DashedAddLabelRow(
                        onTap: () => _openCreateLabel(context, ref),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing3,
                    PlanBMetrics.navbarPaddingX,
                    PlanBPrimitives.spacing5,
                  ),
                  child: PlanBButton(
                    key: const Key('labels_new_label_button'),
                    label: 'New Label',
                    expand: true,
                    onPressed: () => _openCreateLabel(context, ref),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelListRow extends StatelessWidget {
  const _LabelListRow({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final LabelWithCount item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = context.planB;
    final swatch = LabelColour.resolveOrNoLabel(
      item.label.colourKey,
      theme.brightness,
    );

    return SettingsRowTile(
      key: Key('settings_label_row_${item.label.id}'),
      leading: Container(
        width: PlanBPrimitives.size6,
        height: PlanBPrimitives.size6,
        decoration: BoxDecoration(
          color: swatch,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border6),
        ),
      ),
      title: item.label.name,
      subtitle: item.usageSubtitle,
      onTap: onTap,
      trailing: PlanBOptionsMenu<String>(
        key: Key('settings_label_menu_${item.label.id}'),
        semanticLabel: 'Options for ${item.label.name}',
        items: const <PlanBOptionsMenuItem<String>>[
          PlanBOptionsMenuItem<String>(
            value: 'edit',
            label: 'Edit',
            icon: Icons.edit_outlined,
          ),
          PlanBOptionsMenuItem<String>(
            value: 'delete',
            label: 'Delete',
            icon: Icons.delete_outline_rounded,
            isDestructive: true,
          ),
        ],
        onSelected: (value) {
          if (value == 'edit') {
            onEdit();
          } else if (value == 'delete') {
            onDelete();
          }
        },
      ),
    );
  }
}

class _DashedAddLabelRow extends StatelessWidget {
  const _DashedAddLabelRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Semantics(
      button: true,
      label: 'Add a label',
      child: CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: colors.borderDisabled,
          radius: PlanBPrimitives.border9,
        ),
        child: InkWell(
          key: const Key('labels_dashed_add_row'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlanBMetrics.layoutMinTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PlanBPrimitives.spacing4,
                vertical: PlanBPrimitives.spacing3,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: PlanBPrimitives.size8,
                    color: colors.iconDefault,
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Text(
                    'Add a label',
                    style: PlanBTypography.bodySemiBold.copyWith(
                      color: colors.textDefault,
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

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = PlanBPrimitives.border2
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
