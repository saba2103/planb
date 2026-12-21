@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

const _viewports = <String, Size>{
  '390': Size(390, 850),
  '834': Size(834, 1194),
  '1440': Size(1440, 1024),
};

const _routes = <String, String>{
  'gallery': '/dev/gallery',
  'home': '/home',
  'calendar': '/calendar',
  'charts': '/charts',
  'todo': '/todo',
  'dump': '/dump',
};

void main() {
  for (final routeEntry in _routes.entries) {
    for (final themeMode in const [ThemeMode.light, ThemeMode.dark]) {
      final themeName = themeMode == ThemeMode.dark ? 'dark' : 'light';
      for (final viewportEntry in _viewports.entries) {
        final widthLabel = viewportEntry.key;
        final size = viewportEntry.value;

        testWidgets('golden ${routeEntry.key} ($themeName, ${widthLabel}w)', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final router = createAppRouter(initialLocation: routeEntry.value);
          addTearDown(router.dispose);

          final container = ProviderContainer(
            overrides: [
              clockProvider.overrideWithValue(
                FixedClock(DateTime.utc(2026, 12, 15, 7, 12, 49)),
              ),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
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
          await tester.pumpAndSettle();

          await expectLater(
            find.byType(PlanBApp),
            matchesGoldenFile(
              'p01/${routeEntry.key}_${themeName}_${widthLabel}w.png',
            ),
          );
        });
      }
    }
  }
}
