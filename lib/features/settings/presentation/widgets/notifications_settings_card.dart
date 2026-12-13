import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_toggle.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_permission_explainer_dialog.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:planb/features/tasks/domain/task_reminder_option.dart';
import 'package:planb/features/tasks/presentation/pickers/task_reminder_picker_sheet.dart';

/// Notifications section inside Settings built in the same visual style as the
/// other Settings cards (Figma has no frame for Notifications yet).
///
/// Consumes P08b's [notificationSettingsControllerProvider],
/// [notificationPermissionControllerProvider], and
/// [notificationWebNoteProvider].
class NotificationsSettingsCard extends ConsumerStatefulWidget {
  const NotificationsSettingsCard({super.key});

  @override
  ConsumerState<NotificationsSettingsCard> createState() =>
      _NotificationsSettingsCardState();
}

class _NotificationsSettingsCardState
    extends ConsumerState<NotificationsSettingsCard> {
  @override
  void initState() {
    super.initState();
    unawaited(
      Future<void>.microtask(() {
        if (!mounted) return;
        unawaited(
          ref.read(notificationPermissionControllerProvider.notifier).refresh(),
        );
      }),
    );
  }

  Future<void> _handlePermissionFix(
    NotificationPermissionSnapshot permission,
  ) async {
    if (permission.isDenied) {
      final opened = await ref
          .read(notificationPermissionControllerProvider.notifier)
          .openSystemSettings();
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enable notifications for Plan B in your browser or device '
              'site settings.',
            ),
          ),
        );
      }
      return;
    }

    await explainAndRequestNotificationPermission(
      context: context,
      ref: ref,
      openSettingsIfDenied: true,
    );
  }

  Future<void> _pickFixedDefaultReminder(int? currentMinutes) async {
    final colors = context.planBColors;
    final selection = await showModalBottomSheet<TaskReminderSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surfaceDefault,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(PlanBPrimitives.border12),
        ),
      ),
      builder: (_) =>
          TaskReminderPickerSheet(selectedOffsetMin: currentMinutes),
    );
    if (selection == null || !mounted) return;
    await ref
        .read(notificationSettingsControllerProvider.notifier)
        .setDefaultTaskReminderMin(selection.offsetMin);
  }

  Future<void> _pickTime({
    required int hour,
    required int minute,
    required Future<bool> Function({required int hour, required int minute})
    onSave,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
    );
    if (picked == null || !mounted) return;
    await onSave(hour: picked.hour, minute: picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final settings = ref.watch(notificationSettingsControllerProvider);
    final settingsController = ref.read(
      notificationSettingsControllerProvider.notifier,
    );
    final permission = ref.watch(notificationPermissionControllerProvider);
    final webNote = ref.watch(notificationWebNoteProvider);

    final (
      permissionSubtitle,
      permissionActionLabel,
      statusColor,
    ) = switch (permission.status) {
      NotificationPermissionStatus.granted => (
        permission.exactAlarmsGranted
            ? 'Allowed on this device'
            : 'Allowed \u00B7 approximate timing',
        permission.exactAlarmsGranted ? null : 'Settings',
        colors.colorsGreen,
      ),
      NotificationPermissionStatus.denied => (
        'Off in system settings',
        'Fix',
        colors.colorsError,
      ),
      NotificationPermissionStatus.notDetermined => (
        'Permission not granted yet',
        'Enable',
        colors.colorsWarning,
      ),
      NotificationPermissionStatus.unsupported => (
        'Unavailable on this browser',
        null,
        colors.textSecondary,
      ),
    };

    return SettingsSectionGroup(
      title: 'Notifications',
      children: [
        // Permission status row
        SettingsRowTile(
          key: const Key('settings_notifications_permission_row'),
          leading: const SettingsIconBadge(
            icon: Icons.notifications_none_rounded,
          ),
          title: 'Notification status',
          subtitle: permissionSubtitle,
          trailing: permissionActionLabel != null
              ? PlanBButton(
                  key: const Key('settings_notifications_fix_button'),
                  label: permissionActionLabel,
                  variant: PlanBButtonVariant.outline,
                  compact: true,
                  onPressed: () => _handlePermissionFix(permission),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: PlanBPrimitives.size1,
                      height: PlanBPrimitives.size1,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: PlanBPrimitives.spacing1),
                    Text(
                      permission.isGranted ? 'On' : 'Off',
                      style: PlanBTypography.captionsMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
        ),
        const SettingsDivider(),
        // Task reminders toggle
        SettingsRowTile(
          key: const Key('settings_notifications_task_toggle_row'),
          leading: const SettingsIconBadge(icon: Icons.alarm_rounded),
          title: 'Task reminders',
          subtitle: 'Before timed Fixed tasks start',
          trailing: PlanBToggle(
            key: const Key('settings_notifications_task_toggle'),
            value: settings.taskRemindersEnabled,
            semanticLabel: 'Task reminders',
            onChanged: (enabled) =>
                settingsController.setTaskRemindersEnabled(enabled: enabled),
          ),
        ),
        if (settings.taskRemindersEnabled) ...[
          const SettingsDivider(),
          SettingsRowTile(
            key: const Key('settings_notifications_default_min_row'),
            leading: const SettingsIconBadge(icon: Icons.timer_outlined),
            title: 'Default for Fixed tasks',
            subtitle: 'New Flexible tasks default to off',
            trailingValue: formatReminderOptionLabel(
              settings.notifyTaskDefaultMin,
            ),
            showChevron: true,
            onTap: () =>
                _pickFixedDefaultReminder(settings.notifyTaskDefaultMin),
          ),
        ],
        const SettingsDivider(),
        // Morning plan toggle + time
        _NotificationTimedToggleRow(
          rowKey: const Key('settings_notifications_morning_row'),
          toggleKey: const Key('settings_notifications_morning_toggle'),
          timeKey: const Key('settings_notifications_morning_time'),
          icon: Icons.wb_sunny_outlined,
          title: 'Morning plan',
          subtitle: 'Your Fixed, Flexible & Available summary',
          enabled: settings.morningEnabled,
          timeLabel: formatMinuteOfDay(settings.morningMinuteOfDay),
          onToggle: (enabled) =>
              settingsController.setMorningEnabled(enabled: enabled),
          onTapTime: () => _pickTime(
            hour: settings.morningHour,
            minute: settings.morningMinute,
            onSave: settingsController.setMorningTime,
          ),
        ),
        const SettingsDivider(),
        // Evening todo nudge toggle + time
        _NotificationTimedToggleRow(
          rowKey: const Key('settings_notifications_evening_row'),
          toggleKey: const Key('settings_notifications_evening_toggle'),
          timeKey: const Key('settings_notifications_evening_time'),
          icon: Icons.nights_stay_outlined,
          title: 'Evening todo nudge',
          subtitle: 'Only when today\u2019s todos are still open',
          enabled: settings.eveningEnabled,
          timeLabel: formatMinuteOfDay(settings.eveningMinuteOfDay),
          onToggle: (enabled) =>
              settingsController.setEveningEnabled(enabled: enabled),
          onTapTime: () => _pickTime(
            hour: settings.eveningHour,
            minute: settings.eveningMinute,
            onSave: settingsController.setEveningTime,
          ),
        ),
        if (webNote != null) ...[
          const SettingsDivider(),
          Padding(
            padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
            child: Container(
              key: const Key('settings_notifications_web_note'),
              padding: const EdgeInsets.all(PlanBPrimitives.spacing3),
              decoration: BoxDecoration(
                color: colors.surfaceSecondary,
                borderRadius: BorderRadius.circular(PlanBPrimitives.border8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: PlanBPrimitives.size7,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: PlanBPrimitives.spacing2),
                  Expanded(
                    child: Text(
                      webNote,
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NotificationTimedToggleRow extends StatelessWidget {
  const _NotificationTimedToggleRow({
    required this.rowKey,
    required this.toggleKey,
    required this.timeKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.timeLabel,
    required this.onToggle,
    required this.onTapTime,
  });

  final Key rowKey;
  final Key toggleKey;
  final Key timeKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final String timeLabel;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTapTime;

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    return Padding(
      key: rowKey,
      padding: const EdgeInsets.symmetric(
        horizontal: PlanBPrimitives.spacing4,
        vertical: PlanBPrimitives.spacing3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SettingsIconBadge(icon: icon),
              const SizedBox(width: PlanBPrimitives.spacing3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: PlanBTypography.bodySemiBold.copyWith(
                        color: colors.textDefault,
                      ),
                    ),
                    const SizedBox(height: PlanBPrimitives.border4),
                    Text(
                      subtitle,
                      style: PlanBTypography.captionsRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              PlanBToggle(
                key: toggleKey,
                value: enabled,
                semanticLabel: title,
                onChanged: onToggle,
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Padding(
              padding: const EdgeInsets.only(
                left: PlanBPrimitives.size13 + PlanBPrimitives.spacing3,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: '$title time $timeLabel',
                  child: InkWell(
                    key: timeKey,
                    onTap: onTapTime,
                    borderRadius: BorderRadius.circular(
                      PlanBMetrics.chipBorderRadius,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: PlanBMetrics.layoutMinTapTarget,
                      ),
                      child: Align(
                        widthFactor: 1,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: PlanBPrimitives.spacing3,
                            vertical: PlanBPrimitives.border7,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(
                              PlanBMetrics.chipBorderRadius,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: PlanBPrimitives.size6,
                                color: colors.textDefault,
                              ),
                              const SizedBox(width: PlanBPrimitives.spacing1),
                              Text(
                                timeLabel,
                                style: PlanBTypography.captionsMedium.copyWith(
                                  color: colors.textDefault,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
