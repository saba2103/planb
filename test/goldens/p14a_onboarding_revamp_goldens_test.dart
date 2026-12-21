@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';

import '../features/notifications/fake_notification_adapter.dart';

class _StaticOnboardingController extends OnboardingController {
  _StaticOnboardingController(this._draft);

  final OnboardingDraft _draft;

  @override
  OnboardingUiState build() =>
      OnboardingUiState(draft: _draft, timeZone: 'Asia/Kolkata');
}

OnboardingDraft _draftAt(OnboardingStep step) =>
    OnboardingDraft.initial(displayName: 'Saba').copyWith(step: step);

OnboardingDraft _overBudget() {
  final base = _draftAt(OnboardingStep.summary);
  return base.copyWith(
    routineItems: [
      ...base.routineItems,
      OnboardingRoutineItemDraft(
        id: 'extra',
        title: 'Side project',
        startMinute: 18 * 60,
        durationMin: 6 * 60,
        weekdays: OnboardingRoutineItemDraft.allWeekdays,
        enabled: true,
        isCustom: true,
      ),
    ],
  );
}

void main() {
  final cases = <({String name, OnboardingDraft draft, Key? tap})>[
    (
      name: 'step2_plan_backwards',
      draft: _draftAt(OnboardingStep.planBackwards),
      tap: null,
    ),
    (
      name: 'step2_why_sheet',
      draft: _draftAt(OnboardingStep.planBackwards),
      tap: const Key('why_this_works_link_planning_fallacy'),
    ),
    (
      name: 'step4_two_places',
      draft: _draftAt(OnboardingStep.todoDump),
      tap: null,
    ),
    (
      name: 'step4_why_sheet',
      draft: _draftAt(OnboardingStep.todoDump),
      tap: const Key('why_this_works_link_offloading'),
    ),
    (
      name: 'step8_notifications',
      draft: _draftAt(OnboardingStep.notifications),
      tap: null,
    ),
    (
      name: 'step9_head_start',
      draft: _draftAt(OnboardingStep.summary),
      tap: null,
    ),
    (
      name: 'step9_head_start_sheet',
      draft: _draftAt(OnboardingStep.summary),
      tap: const Key('why_this_works_link_head_start'),
    ),
    (name: 'step9_head_start_over_budget', draft: _overBudget(), tap: null),
  ];

  for (final themeMode in const <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
    for (final c in cases) {
      testWidgets('golden P14a ${c.name} ($themeName)', (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final adapter = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.notDetermined,
          ),
        );
        addTearDown(adapter.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              onboardingControllerProvider.overrideWith(
                () => _StaticOnboardingController(c.draft),
              ),
              notificationPlatformAdapterProvider.overrideWithValue(adapter),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildPlanBThemeData(Brightness.light),
              darkTheme: buildPlanBThemeData(Brightness.dark),
              themeMode: themeMode,
              home: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        if (c.tap != null) {
          await tester.tap(find.byKey(c.tap!));
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 60));
          }
        }

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('p14a/${c.name}_$themeName.png'),
        );
      });
    }
  }
}
