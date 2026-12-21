@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/time.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';

final _ts = DateTime.utc(2026, 12);

/// Matches the R7 frame: Slack note off, everything else on.
ProfileModel _profile() => ProfileModel(
  id: 'u1',
  userId: 'u1',
  displayName: 'Saba',
  onboardingDone: true,
  slackNoteEnabled: false,
  createdAt: _ts,
  updatedAt: _ts,
);

void main() {
  const scenarios = <({String name, String path, double height})>[
    (name: 'settings', path: '/settings', height: 2700),
    (name: 'why_planb', path: '/settings/why-planb', height: 1500),
  ];
  const viewports = <String, double>{
    'phone': 390,
    'tablet': 834,
    'desktop': 1440,
  };

  for (final scenario in scenarios) {
    for (final viewport in viewports.entries) {
      for (final themeMode in const [ThemeMode.light, ThemeMode.dark]) {
        final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
        final isPhone = viewport.key == 'phone';
        testWidgets(
          'golden P14c ${scenario.name} ${viewport.key} ($themeName)',
          (tester) async {
            tester.view.physicalSize = Size(
              viewport.value,
              isPhone ? scenario.height : 1600,
            );
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final router = createAppRouter(initialLocation: scenario.path);
            addTearDown(router.dispose);

            final container = ProviderContainer(
              overrides: [
                clockProvider.overrideWithValue(
                  FixedClock(DateTime.utc(2026, 12, 15, 8, 15)),
                ),
                homeLiveTickerEnabledProvider.overrideWithValue(false),
                currentProfileProvider.overrideWith(
                  (ref) => Stream<ProfileModel?>.value(_profile()),
                ),
              ],
            );
            addTearDown(container.dispose);
            container
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(themeMode);

            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: container,
                child: PlanBApp(routerOverride: router),
              ),
            );
            await tester.pump(const Duration(milliseconds: 120));
            await tester.pump(const Duration(milliseconds: 120));

            if (scenario.name == 'settings' && !isPhone) {
              await tester.tap(find.byKey(const Key('settings_row_nudges')));
              await tester.pump(const Duration(milliseconds: 200));
            }
            await tester.pump(const Duration(milliseconds: 120));

            await expectLater(
              find.byType(PlanBApp),
              matchesGoldenFile(
                'p14c/${scenario.name}_${viewport.key}_$themeName.png',
              ),
            );
          },
        );
      }
    }
  }
}
