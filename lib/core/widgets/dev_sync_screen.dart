import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_lifecycle_host.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_colour_swatch_picker.dart';
import 'package:planb/core/widgets/planb_empty_state.dart';
import 'package:planb/core/widgets/planb_text_input.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';

/// Temporary debug-only sync and labels inspector (`/dev/sync`).
///
/// Proves offline-first local SQLite persistence, PowerSync status tracking,
/// soft deletes, and sign-out database clearing before real feature screens
/// and Settings (P09b) are built.
class DevSyncScreen extends ConsumerStatefulWidget {
  const DevSyncScreen({super.key});

  @override
  ConsumerState<DevSyncScreen> createState() => _DevSyncScreenState();
}

class _DevSyncScreenState extends ConsumerState<DevSyncScreen> {
  final TextEditingController _labelNameController = TextEditingController();
  final TextEditingController _devEmailController = TextEditingController(
    text: 'dev@planb.local',
  );
  final TextEditingController _devPasswordController = TextEditingController(
    text: 'planb-local-1234',
  );
  LabelColour _selectedColour = LabelColour.blue;
  String? _statusFeedback;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _labelNameController.dispose();
    _devEmailController.dispose();
    _devPasswordController.dispose();
    super.dispose();
  }

  Future<void> _addLabel(String userId) async {
    final name = _labelNameController.text.trim();
    if (name.isEmpty || _isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _statusFeedback = null;
    });
    try {
      await ref
          .read(labelRepositoryProvider)
          .createLabel(
            userId: userId,
            name: name,
            colourKey: _selectedColour.key,
          );
      _labelNameController.clear();
      setState(() => _statusFeedback = 'Saved "$name" to local SQLite.');
    } on Exception catch (error) {
      setState(() => _statusFeedback = 'Could not save label: $error');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _deleteLabel(LabelModel label) async {
    try {
      await ref.read(labelRepositoryProvider).softDeleteLabel(label.id);
      if (mounted) {
        setState(() => _statusFeedback = 'Soft-deleted "${label.name}".');
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _statusFeedback = 'Could not delete label: $error');
      }
    }
  }

  Future<void> _flushUploads() async {
    try {
      await ref.read(planBDatabaseManagerProvider).flushPendingUploads();
      if (mounted) {
        setState(() => _statusFeedback = 'Flushed pending local uploads.');
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _statusFeedback = 'Upload deferred (offline?): $error');
      }
    }
  }

  Future<void> _sendSentryTestError() async {
    final sent = await sendSentryTestException(
      platform: currentAnalyticsPlatformName(),
    );
    if (mounted) {
      setState(
        () => _statusFeedback = sent
            ? 'Sent synthetic test error to Sentry.'
            : 'Sentry is not enabled (configure SENTRY_DSN to test).',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.planBColors;
    final user = ref.watch(authUserStreamProvider).asData?.value;
    final syncSnapshot =
        ref.watch(syncStatusProvider).asData?.value ??
        const SyncStatusSnapshot.offline();
    final labelsAsync = ref.watch(labelsStreamProvider);

    return Scaffold(
      backgroundColor: colors.surfaceDefault,
      body: Column(
        children: [
          PlanBTitleBar.section(
            title: 'Sync Debug',
            subtitle: 'Local SQLite + PowerSync inspector (debug only)',
            onBackPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            avatarInitials: user?.initial ?? 'D',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(PlanBPrimitives.spacing6),
              children: [
                _buildSyncStatusCard(colors, syncSnapshot),
                const SizedBox(height: PlanBPrimitives.spacing5),
                _buildAuthCard(colors, user?.id, user?.email),
                if (user != null) ...[
                  const SizedBox(height: PlanBPrimitives.spacing5),
                  _buildAddLabelCard(colors, user.id),
                  const SizedBox(height: PlanBPrimitives.spacing5),
                  _buildLabelsSection(colors, labelsAsync),
                ],
                if (_statusFeedback != null) ...[
                  const SizedBox(height: PlanBPrimitives.spacing4),
                  Text(
                    _statusFeedback!,
                    style: PlanBTypography.paragraphSmRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStatusCard(
    PlanBColorTokens colors,
    SyncStatusSnapshot snapshot,
  ) {
    final badgeColor = switch (snapshot.indicator) {
      SyncIndicatorState.connected => colors.sectionTodo,
      SyncIndicatorState.syncing => colors.surfaceBrand,
      SyncIndicatorState.offline => colors.textSecondary,
      SyncIndicatorState.error => colors.surfaceError,
    };

    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: PlanBPrimitives.spacing3,
                height: PlanBPrimitives.spacing3,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: PlanBPrimitives.spacing2),
              Text(
                'Sync Status: ${snapshot.label}',
                style: PlanBTypography.displaySemiBold.copyWith(
                  color: colors.textDefault,
                ),
              ),
            ],
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          Text(
            'Connected: ${snapshot.connected} · '
            'Syncing: ${snapshot.downloading || snapshot.uploading} · '
            'Has synced: ${snapshot.hasSynced}',
            style: PlanBTypography.paragraphSmRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (snapshot.lastSyncedAt != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing1),
            Text(
              'Last synced: ${snapshot.lastSyncedAt!.toIso8601String()}',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          if (snapshot.errorMessage != null) ...[
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Last error: ${snapshot.errorMessage}',
              style: PlanBTypography.paragraphSmRegular.copyWith(
                color: colors.surfaceError,
              ),
            ),
          ],
          const SizedBox(height: PlanBPrimitives.spacing3),
          Wrap(
            spacing: PlanBPrimitives.spacing2,
            runSpacing: PlanBPrimitives.spacing2,
            children: [
              PlanBButton(
                label: 'Flush Pending Uploads',
                variant: PlanBButtonVariant.outline,
                compact: true,
                onPressed: _flushUploads,
              ),
              PlanBButton(
                key: const Key('dev_sync_sentry_test_button'),
                label: 'Send Sentry Test Error',
                variant: PlanBButtonVariant.outline,
                compact: true,
                onPressed: _sendSentryTestError,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAuthCard(
    PlanBColorTokens colors,
    String? userId,
    String? email,
  ) {
    final controller = ref.read(authControllerProvider.notifier);
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session',
            style: PlanBTypography.displaySemiBold.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing2),
          if (userId != null) ...[
            Text(
              email ?? userId,
              style: PlanBTypography.bodyRegular.copyWith(
                color: colors.textDefault,
              ),
            ),
            Text(
              'User ID: $userId',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing2),
            Text(
              'Sign out from Profile & Settings.',
              style: PlanBTypography.captionsRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ] else ...[
            Text(
              'Signed out. Sign in with local Supabase email/password for '
              'offline/sync testing without OAuth keys:',
              style: PlanBTypography.paragraphSmRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            PlanBTextInput(
              title: 'Local Dev Email',
              controller: _devEmailController,
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            PlanBTextInput(
              title: 'Local Dev Password',
              controller: _devPasswordController,
              obscureText: true,
            ),
            const SizedBox(height: PlanBPrimitives.spacing3),
            PlanBButton(
              label: 'Sign In (Local Supabase Dev)',
              compact: true,
              onPressed: () async {
                await controller.signInWithEmailForDev(
                  email: _devEmailController.text,
                  password: _devPasswordController.text,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddLabelCard(PlanBColorTokens colors, String userId) {
    return Container(
      padding: const EdgeInsets.all(PlanBPrimitives.spacing4),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: BorderRadius.circular(PlanBMetrics.taskListBorderRadius),
        border: Border.all(color: colors.borderTertiaryLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add Label (Local SQLite)',
            style: PlanBTypography.displaySemiBold.copyWith(
              color: colors.textDefault,
            ),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          PlanBTextInput(
            key: const Key('dev_sync_label_input'),
            title: 'Label name',
            placeholder: 'e.g. Work, Health, Personal',
            controller: _labelNameController,
            onSubmitted: (_) => _addLabel(userId),
          ),
          const SizedBox(height: PlanBPrimitives.spacing3),
          PlanBColourSwatchPicker(
            selected: _selectedColour,
            onSelected: (colour) => setState(() => _selectedColour = colour),
          ),
          const SizedBox(height: PlanBPrimitives.spacing4),
          PlanBButton(
            key: const Key('dev_sync_add_label_button'),
            label: _isSubmitting ? 'Adding...' : 'Add Label',
            expand: true,
            onPressed: _isSubmitting ? null : () => _addLabel(userId),
          ),
        ],
      ),
    );
  }

  Widget _buildLabelsSection(
    PlanBColorTokens colors,
    AsyncValue<List<LabelModel>> labelsAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Synced Labels',
          style: PlanBTypography.h6.copyWith(color: colors.textDefault),
        ),
        const SizedBox(height: PlanBPrimitives.spacing3),
        labelsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(
            'Could not read local labels: $error',
            style: PlanBTypography.bodyRegular.copyWith(
              color: colors.surfaceError,
            ),
          ),
          data: (labels) {
            if (labels.isEmpty) {
              return const PlanBEmptyState(
                message:
                    'No labels yet. Add a label above to verify offline '
                    'SQLite writes.',
              );
            }
            final brightness = context.planB.brightness;
            return Column(
              children: [
                for (final label in labels) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PlanBPrimitives.spacing4,
                      vertical: PlanBPrimitives.spacing3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(
                        PlanBMetrics.taskListBorderRadius,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: PlanBPrimitives.size7,
                          height: PlanBPrimitives.size7,
                          decoration: BoxDecoration(
                            color: LabelColour.resolveOrNoLabel(
                              label.colourKey,
                              brightness,
                            ),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: PlanBPrimitives.spacing3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label.name,
                                style: PlanBTypography.bodySemiBold.copyWith(
                                  color: colors.textDefault,
                                ),
                              ),
                              Text(
                                '${label.colourKey} · '
                                '${label.id.substring(0, 8)}',
                                style: PlanBTypography.captionsRegular.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Delete ${label.name}',
                          child: InkWell(
                            key: Key('dev_sync_delete_${label.id}'),
                            onTap: () => _deleteLabel(label),
                            borderRadius: BorderRadius.circular(
                              PlanBPrimitives.border8,
                            ),
                            child: SizedBox(
                              width: PlanBMetrics.layoutMinTapTarget,
                              height: PlanBMetrics.layoutMinTapTarget,
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: PlanBPrimitives.size9,
                                color: colors.surfaceError,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlanBPrimitives.spacing2),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
