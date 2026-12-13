import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

void main() {
  final testOverrides = [
    clockProvider.overrideWithValue(
      FixedClock(DateTime.utc(2026, 12, 15, 7, 12, 49)),
    ),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
  ];

  group('PlanBApp', () {
    testWidgets('launches on /home with Plan B brand TitleBar in Montserrat', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides,
          child: PlanBApp(routerOverride: router),
        ),
      );
      await tester.pumpAndSettle();

      final titleFinder = find.text('Plan B');
      expect(titleFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(titleFinder);
      expect(textWidget.style?.fontFamily, 'Montserrat');
      expect(router.routeInformationProvider.value.uri.path, '/home');
    });

    testWidgets('renders without overflow in dark mode at 200% text scale', (
      tester,
    ) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 850),
              textScaler: TextScaler.linear(2),
            ),
            child: Consumer(
              builder: (context, ref, _) {
                return MaterialApp.router(
                  theme: buildPlanBThemeData(Brightness.light),
                  darkTheme: buildPlanBThemeData(Brightness.dark),
                  themeMode: ThemeMode.dark,
                  routerConfig: router,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Plan B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('respects themeModeControllerProvider changes', (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      final container = ProviderContainer(overrides: testOverrides);
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: PlanBApp(routerOverride: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(themeModeControllerProvider), ThemeMode.system);
      container
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });
  });
}
