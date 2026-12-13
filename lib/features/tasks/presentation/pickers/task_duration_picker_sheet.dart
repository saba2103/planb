import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/widgets.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';

/// Picker sheet for selecting task duration via quick presets or custom hours
/// and minutes (`1m .. 24h`).
class TaskDurationPickerSheet extends StatefulWidget {
  const TaskDurationPickerSheet({required this.initialDurationMin, super.key});

  final int initialDurationMin;

  @override
  State<TaskDurationPickerSheet> createState() =>
      _TaskDurationPickerSheetState();
}

class _TaskDurationPickerSheetState extends State<TaskDurationPickerSheet> {
  late int _hours;
  late int _minutes;
  String? _error;

  int get _totalMinutes => _hours * 60 + _minutes;

  @override
  void initState() {
    super.initState();
    final clamped = widget.initialDurationMin.clamp(1, kMaxTaskDurationMin);
    _hours = clamped ~/ 60;
    _minutes = clamped % 60;
  }

  void _selectPreset(int minutes) {
    setState(() {
      _hours = minutes ~/ 60;
      _minutes = minutes % 60;
      _error = null;
    });
  }

  void _setHours(int next) {
    final clamped = next.clamp(0, 24);
    setState(() {
      _hours = clamped;
      if (_hours == 24) {
        _minutes = 0;
      }
      _error = null;
    });
  }

  void _setMinutes(int next) {
    if (_hours == 24 && next > 0) return;
    final clamped = next.clamp(0, 59);
    setState(() {
      _minutes = clamped;
      _error = null;
    });
  }

  void _submit() {
    final total = _totalMinutes;
    if (total <= 0) {
      setState(() => _error = 'Choose a duration of at least 1 minute.');
      return;
    }
    if (total > kMaxTaskDurationMin) {
      setState(() => _error = 'A task can be at most 24 hours.');
      return;
    }
    Navigator.of(context).pop(total);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing3,
        PlanBPrimitives.spacing5,
        PlanBPrimitives.spacing6 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: PlanBPrimitives.size14,
              height: PlanBPrimitives.spacing1,
              decoration: BoxDecoration(
                color: colors.borderDisabled,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border100),
              ),
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Text(
            'Duration',
            style: PlanBTypography.h6.copyWith(color: colors.textDefault),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              for (final preset in kTaskDurationPresets)
                PlanBChipSm(
                  label: formatDurationLower(preset),
                  selected: _totalMinutes == preset,
                  onTap: () => _selectPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing5),
          Text(
            'Custom',
            style: PlanBTypography.bodySemiBold.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Row(
            children: [
              Expanded(
                child: _StepperCard(
                  label: 'Hours',
                  value: _hours,
                  decrementLabel: 'Decrease hours',
                  incrementLabel: 'Increase hours',
                  onDecrement: _hours > 0 ? () => _setHours(_hours - 1) : null,
                  onIncrement: _hours < 24 ? () => _setHours(_hours + 1) : null,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: _StepperCard(
                  label: 'Minutes',
                  value: _minutes,
                  decrementLabel: 'Decrease minutes',
                  incrementLabel: 'Increase minutes',
                  onDecrement: _minutes > 0
                      ? () => _setMinutes(_minutes >= 5 ? _minutes - 5 : 0)
                      : null,
                  onIncrement: (_hours < 24 && _minutes < 55)
                      ? () => _setMinutes(_minutes + 5)
                      : (_hours < 24 && _minutes < 59)
                      ? () => _setMinutes(_minutes + 1)
                      : null,
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              _error!,
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textError,
              ),
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing5),
          PlanBButton(
            label: _totalMinutes > 0
                ? 'Set ${formatDurationLower(_totalMinutes)}'
                : 'Done',
            expand: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.label,
    required this.value,
    required this.decrementLabel,
    required this.incrementLabel,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final int value;
  final String decrementLabel;
  final String incrementLabel;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing2,
        vertical: PlanBPrimitives.spacing2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceDefault,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border9),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: PlanBTypography.captionsMedium.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                semanticLabel: decrementLabel,
                onTap: onDecrement,
              ),
              Text(
                '$value',
                style: PlanBTypography.h6.copyWith(color: colors.textDefault),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                semanticLabel: incrementLabel,
                onTap: onIncrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
        child: SizedBox(
          width: PlanBMetrics.layoutMinTapTarget,
          height: PlanBMetrics.layoutMinTapTarget,
          child: Icon(
            icon,
            size: PlanBPrimitives.size9,
            color: enabled ? colors.iconDefault : colors.textDisabled,
          ),
        ),
      ),
    );
  }
}
