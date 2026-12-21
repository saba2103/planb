import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/recurrence_engine.dart';
import 'package:planb/core/recurrence/recurrence_provider.dart';
import 'package:planb/core/recurrence/recurrence_spec.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/data/onboarding_repository.dart';
import 'package:planb/features/onboarding/domain/notification_permission_hook.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_providers.g.dart';

/// Provides the platform device IANA time zone resolver (overrideable in
/// tests).
@riverpod
DeviceTimeZoneResolver deviceTimeZoneResolver(Ref ref) {
  return const PlatformDeviceTimeZoneResolver();
}

/// Provides the notification permission hook invoked from the Notifications
/// step (right after Routine), wired to P08b's `flutter_local_notifications`
/// and Web helper.
@riverpod
NotificationPermissionRequester notificationPermissionRequester(Ref ref) {
  return PlanBNotificationPermissionRequester(
    ref.read(notificationPermissionControllerProvider.notifier),
  );
}

/// Immutable UI state for PlanB's 9-step onboarding flow.
@immutable
class OnboardingUiState {
  const OnboardingUiState({
    required this.draft,
    this.isHydrating = false,
    this.isSaving = false,
    this.completed = false,
    this.timeZone = DayPolicy.defaultTimeZone,
    this.errorMessage,
  });

  final OnboardingDraft draft;
  final bool isHydrating;
  final bool isSaving;
  final bool completed;
  final String timeZone;
  final String? errorMessage;

  OnboardingStep get step => draft.step;

  bool get canContinue {
    if (isHydrating || isSaving) return false;
    if (step == OnboardingStep.sleep && !draft.sleep.isValid) {
      return false;
    }
    return true;
  }

  OnboardingUiState copyWith({
    OnboardingDraft? draft,
    bool? isHydrating,
    bool? isSaving,
    bool? completed,
    String? timeZone,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OnboardingUiState(
      draft: draft ?? this.draft,
      isHydrating: isHydrating ?? this.isHydrating,
      isSaving: isSaving ?? this.isSaving,
      completed: completed ?? this.completed,
      timeZone: timeZone ?? this.timeZone,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingUiState &&
          draft == other.draft &&
          isHydrating == other.isHydrating &&
          isSaving == other.isSaving &&
          completed == other.completed &&
          timeZone == other.timeZone &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hash(
    draft,
    isHydrating,
    isSaving,
    completed,
    timeZone,
    errorMessage,
  );
}

/// State controller managing resumable onboarding state, Step 1 profile
/// identity save, the Notifications step permission prompt, and the final
/// atomic database commit.
@riverpod
class OnboardingController extends _$OnboardingController {
  int _hydrationToken = 0;

  @override
  OnboardingUiState build() {
    final user = ref.watch(authUserStreamProvider).asData?.value;
    ref.watch(activePowerSyncDatabaseProvider);
    final initialDraft = OnboardingDraft.initial(
      displayName: user?.displayName,
    );
    final shouldHydrate = user != null;
    final token = ++_hydrationToken;

    if (shouldHydrate) {
      unawaited(
        _hydrate(
          userId: user.id,
          fallbackDisplayName: user.displayName,
          token: token,
        ),
      );
    }

    return OnboardingUiState(draft: initialDraft, isHydrating: shouldHydrate);
  }

  Future<void> _hydrate({
    required String userId,
    required String? fallbackDisplayName,
    required int token,
  }) async {
    final repo = ref.read(onboardingRepositoryProvider);
    unawaited(_resolveTimeZone(token));

    OnboardingDraft? savedDraft;
    try {
      savedDraft = await repo.loadDraft(userId);
    } on Object {
      // Keep calm default state if hydration encounters a transient read error.
    }

    if (!ref.mounted || token != _hydrationToken) return;

    final nextDraft =
        savedDraft ?? OnboardingDraft.initial(displayName: fallbackDisplayName);
    state = state.copyWith(
      draft: nextDraft,
      isHydrating: false,
      clearError: true,
    );
    _trackOnboardingStep(nextDraft.step, action: 'viewed');

    if (savedDraft == null) {
      unawaited(_persistDraft(nextDraft));
    }
  }

  Future<void> _resolveTimeZone(int token) async {
    try {
      final resolvedTz = DayPolicy.normalizeTimeZone(
        await ref.read(deviceTimeZoneResolverProvider).resolveTimeZone(),
      );
      if (!ref.mounted || token != _hydrationToken) return;
      state = state.copyWith(timeZone: resolvedTz);
    } on Object {
      // Keep default UTC fallback if platform lookup is unavailable.
    }
  }

  String? get _activeUserId =>
      ref.read(authUserStreamProvider).asData?.value?.id;

  Future<void> _persistDraft(OnboardingDraft draft) async {
    final userId = _activeUserId;
    if (userId == null) return;
    try {
      await ref
          .read(onboardingRepositoryProvider)
          .saveDraft(userId: userId, draft: draft);
    } on Object {
      // Local progress persistence is best-effort and retried on next edit.
    }
  }

  void _updateDraft(OnboardingDraft next) {
    state = state.copyWith(draft: next, clearError: true);
    unawaited(_persistDraft(next));
  }

  void setDisplayName(String value) {
    _updateDraft(state.draft.copyWith(displayName: value));
  }

  /// Adds a new custom starter label, returning a validation error string or
  /// `null` on success.
  String? addLabel({required String name, required String colourKey}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Enter a label name.';
    final lower = trimmed.toLowerCase();
    for (final existing in state.draft.labels) {
      if (existing.name.trim().toLowerCase() == lower) {
        return 'A label named "$trimmed" already exists.';
      }
    }
    final key = 'custom_${ref.read(idGeneratorProvider).nextId()}';
    final nextLabels = <OnboardingLabelDraft>[
      ...state.draft.labels,
      OnboardingLabelDraft(key: key, name: trimmed, colourKey: colourKey),
    ];
    _updateDraft(state.draft.copyWith(labels: nextLabels));
    return null;
  }

  /// Updates an existing label by [key], returning a validation error string
  /// or `null` on success.
  String? updateLabel({
    required String key,
    required String name,
    required String colourKey,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Enter a label name.';
    final lower = trimmed.toLowerCase();
    for (final existing in state.draft.labels) {
      if (existing.key != key && existing.name.trim().toLowerCase() == lower) {
        return 'A label named "$trimmed" already exists.';
      }
    }
    final nextLabels = state.draft.labels
        .map(
          (l) => l.key == key
              ? l.copyWith(name: trimmed, colourKey: colourKey)
              : l,
        )
        .toList(growable: false);
    _updateDraft(state.draft.copyWith(labels: nextLabels));
    return null;
  }

  /// Removes a starter label by [key] and unlinks any routine items referencing
  /// it.
  void removeLabel(String key) {
    final nextLabels = state.draft.labels
        .where((l) => l.key != key)
        .toList(growable: false);
    final nextRoutine = state.draft.routineItems
        .map(
          (item) =>
              item.labelKey == key ? item.copyWith(clearLabelKey: true) : item,
        )
        .toList(growable: false);
    _updateDraft(
      state.draft.copyWith(labels: nextLabels, routineItems: nextRoutine),
    );
  }

  void setSleepBedtime(int minute) {
    _updateDraft(
      state.draft.copyWith(
        sleep: state.draft.sleep.copyWith(bedtimeMinute: minute),
      ),
    );
  }

  void setSleepWake(int minute) {
    _updateDraft(
      state.draft.copyWith(
        sleep: state.draft.sleep.copyWith(wakeMinute: minute),
      ),
    );
  }

  void toggleRoutineItem(String id, {required bool enabled}) {
    final nextItems = state.draft.routineItems
        .map((item) => item.id == id ? item.copyWith(enabled: enabled) : item)
        .toList(growable: false);
    _updateDraft(state.draft.copyWith(routineItems: nextItems));
  }

  /// Edits an existing routine item or adds a new custom routine item.
  void upsertRoutineItem({
    required String title,
    required int startMinute,
    required int durationMin,
    required Set<RecurrenceWeekday> weekdays,
    String? id,
    String? labelKey,
    bool enabled = true,
  }) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    final existingIndex = id == null
        ? -1
        : state.draft.routineItems.indexWhere((item) => item.id == id);

    final nextItems = <OnboardingRoutineItemDraft>[...state.draft.routineItems];
    if (existingIndex >= 0) {
      final current = nextItems[existingIndex];
      nextItems[existingIndex] = current.copyWith(
        title: trimmed,
        startMinute: startMinute,
        durationMin: durationMin,
        weekdays: weekdays,
        labelKey: labelKey,
        clearLabelKey: labelKey == null,
        enabled: enabled,
      );
    } else {
      final newId = 'custom_${ref.read(idGeneratorProvider).nextId()}';
      nextItems.add(
        OnboardingRoutineItemDraft(
          id: newId,
          title: trimmed,
          labelKey: labelKey,
          startMinute: startMinute,
          durationMin: durationMin,
          weekdays: weekdays,
          enabled: true,
          isCustom: true,
        ),
      );
    }

    _updateDraft(state.draft.copyWith(routineItems: nextItems));
  }

  void removeRoutineItem(String id) {
    final nextItems = state.draft.routineItems
        .where((item) => item.id != id)
        .toList(growable: false);
    _updateDraft(state.draft.copyWith(routineItems: nextItems));
  }

  /// Moves one step backward when `step.canGoBack` is true.
  void goBack() {
    if (state.isSaving) return;
    final prev = state.step.previous;
    if (prev == null) return;
    _updateDraft(state.draft.copyWith(step: prev));
  }

  void _trackOnboardingStep(OnboardingStep step, {required String action}) {
    ref
        .read(planBAnalyticsProvider)
        .trackOnboardingStep(
          stepName: step.name,
          stepIndex: step.index,
          action: action,
        );
  }

  /// Skips the intro/personalization steps (Steps 1–5) directly to Step 6
  /// (Sleep), keeping the default starter labels and any entered name.
  // PRODUCT-QUESTION: Confirm whether "Skip" on Steps 1–5 should jump straight
  // to Step 6 (Sleep, keeping starter defaults) or advance one step / skip
  // straight to Home.
  Future<void> skipIntro() async {
    if (state.isSaving || !state.step.showsSkip) return;
    final fromStep = state.step;
    if (fromStep == OnboardingStep.name) {
      await _persistProfileIdentityIfSignedIn();
    }
    if (!ref.mounted) return;
    _trackOnboardingStep(fromStep, action: 'skipped');
    _updateDraft(
      state.draft.copyWith(step: OnboardingStep.sleep, skippedIntro: true),
    );
    _trackOnboardingStep(OnboardingStep.sleep, action: 'viewed');
  }

  /// Advances from the current step to the next step, running step-specific
  /// side effects (Step 1 profile identity save; Notifications step permission
  /// prompt; last-step atomic completion).
  Future<bool> nextStep({bool requestNotifications = true}) async {
    if (!state.canContinue) return false;
    final currentStep = state.step;

    switch (currentStep) {
      case OnboardingStep.name:
        await _persistProfileIdentityIfSignedIn();
        if (!ref.mounted) return false;
        _trackOnboardingStep(currentStep, action: 'continued');
        _updateDraft(state.draft.copyWith(step: OnboardingStep.planBackwards));
        _trackOnboardingStep(OnboardingStep.planBackwards, action: 'viewed');
        return true;

      case OnboardingStep.planBackwards:
      case OnboardingStep.fixedFlexible:
      case OnboardingStep.todoDump:
      case OnboardingStep.labels:
      case OnboardingStep.sleep:
      case OnboardingStep.routine:
        final next = currentStep.next;
        if (next != null) {
          _trackOnboardingStep(currentStep, action: 'continued');
          _updateDraft(state.draft.copyWith(step: next));
          _trackOnboardingStep(next, action: 'viewed');
        }
        return true;

      case OnboardingStep.notifications:
        // R5 (D07): the permission ask has its own step right after Routine.
        // "Allow notifications" asks; "Not now" passes
        // `requestNotifications: false`.
        if (requestNotifications) {
          try {
            await ref
                .read(notificationPermissionRequesterProvider)
                .requestPermissionAfterRoutine();
          } on Object {
            // Never block onboarding if OS/browser declines or fails.
          }
        }
        if (!ref.mounted) return false;
        _trackOnboardingStep(currentStep, action: 'continued');
        _updateDraft(
          state.draft.copyWith(
            step: OnboardingStep.summary,
            hasRequestedNotifications: true,
          ),
        );
        _trackOnboardingStep(OnboardingStep.summary, action: 'viewed');
        return true;

      case OnboardingStep.summary:
        _trackOnboardingStep(currentStep, action: 'continued');
        return await completeOnboarding();
    }
  }

  /// Atomically commits profile, starter labels, Sleep series, and enabled
  /// Routine series to local SQLite and marks
  /// `profiles.onboarding_done = true`.
  Future<bool> completeOnboarding() async {
    if (state.isSaving) return false;
    final userId = _activeUserId;
    if (userId == null) {
      state = state.copyWith(
        errorMessage: 'Please sign in again to finish setting up your day.',
      );
      return false;
    }

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      var tz = state.timeZone;
      if (tz == DayPolicy.defaultTimeZone) {
        tz = await ref.read(deviceTimeZoneResolverProvider).resolveTimeZone();
      }

      final result = await ref
          .read(onboardingRepositoryProvider)
          .completeOnboarding(userId: userId, draft: state.draft, timeZone: tz);

      ref
          .read(planBAnalyticsProvider)
          .trackOnboardingCompleted(
            labelCount: result.labelCount,
            routineCount: state.draft.enabledRoutineItems.length,
            sleepDurationMin: result.sleepDurationMin,
            skippedIntro: state.draft.skippedIntro,
          );

      if (!ref.mounted) return true;
      state = state.copyWith(
        isSaving: false,
        completed: true,
        timeZone: result.timeZone,
        clearError: true,
      );
      return true;
    } on Object {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSaving: false,
        errorMessage:
            'Could not save your routine right now. Please try again.',
      );
      return false;
    }
  }

  Future<void> _persistProfileIdentityIfSignedIn() async {
    final userId = _activeUserId;
    if (userId == null) return;
    try {
      var tz = state.timeZone;
      if (tz == DayPolicy.defaultTimeZone) {
        tz = await ref.read(deviceTimeZoneResolverProvider).resolveTimeZone();
      }
      await ref
          .read(onboardingRepositoryProvider)
          .saveProfileIdentity(
            userId: userId,
            displayName: state.draft.normalizedDisplayName,
            timeZone: tz,
          );
      if (ref.mounted) {
        state = state.copyWith(timeZone: tz);
      }
    } on Object {
      // Final atomic commit on the last step will still write display_name and
      // time_zone.
    }
  }
}

/// Live computed head start summary backed by P04's [DayBudget] and
/// [RecurrenceEngine].
@riverpod
OnboardingSummary onboardingSummary(Ref ref) {
  final draft = ref.watch(onboardingControllerProvider.select((s) => s.draft));
  final engine = ref.watch(recurrenceEngineProvider);
  return computeOnboardingSummary(draft, engine);
}
