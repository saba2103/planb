@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';

class _StaticOnboardingController extends OnboardingController {
  _StaticOnboardingController(this._step);

  final OnboardingStep _step;

  @override
  OnboardingUiState build() {
    return OnboardingUiState(
      draft: OnboardingDraft.initial(displayName: 'Saba').copyWith(step: _step),
      timeZone: 'Asia/Kolkata',
    );
  }
}

void main() {
  for (final themeMode in const <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
    // Steps changed by the R5 revamp (P14a) have goldens in
    // p14a_onboarding_revamp_goldens_test.dart.
    for (final step in OnboardingStep.values.where(
      (s) => !const {
        OnboardingStep.planBackwards,
        OnboardingStep.todoDump,
        OnboardingStep.notifications,
        OnboardingStep.summary,
      }.contains(s),
    )) {
      testWidgets(
        'golden onboarding step ${step.stepNumber} (${step.name}, $themeName)',
        (tester) async {
          tester.view.physicalSize = const Size(390, 850);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                onboardingControllerProvider.overrideWith(
                  () => _StaticOnboardingController(step),
                ),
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

          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'p08a/step${step.stepNumber}_${step.name}_$themeName.png',
            ),
          );
        },
      );
    }
  }
}
