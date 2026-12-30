import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

void main() {
  final testOverrides = [
    clockProvider.overrideWithValue(
      FixedClock(DateTime.utc(2026, 12, 15, 7, 12, 49)),
    ),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
  ];

  group('5-tab AppShell & GoRouter', () {
    testWidgets(
      'switches between all 5 tabs, updates URLs, and preserves scroll offset',
      (tester) async {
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

        expect(find.byType(PlanBBottomNavBar), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, '/home');

        // Scroll Home list down.
        final homeScrollable = find.byKey(
          const PageStorageKey<String>('home_tab_scroll'),
        );
        await tester.drag(homeScrollable, const Offset(0, -250));
        await tester.pumpAndSettle();
        final homeScrollPosition = tester
            .state<ScrollableState>(
              find.descendant(
                of: homeScrollable,
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .pixels;
        expect(homeScrollPosition, greaterThan(40));

        // Switch to Calendar tab.
        await tester.tap(find.byTooltip('Calendar'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/calendar');
        expect(find.byKey(const Key('calendar_hour_grid')), findsOneWidget);

        // Switch to Charts tab and verify navbar does NOT become full blue.
        await tester.tap(find.byTooltip('Charts'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/charts');
        final navDecoratedBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(PlanBBottomNavBar),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = navDecoratedBox.decoration as BoxDecoration;
        expect(decoration.color, PlanBColorTokens.light.surfaceDefault);
        expect(decoration.color, isNot(PlanBColorTokens.light.surfaceBrand));

        // Switch to Todo and Task Dump tabs.
        await tester.tap(find.byTooltip('Todo'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/todo');
        expect(find.text('All Your Simple Todos In One Place'), findsOneWidget);

        await tester.tap(find.byTooltip('Task Dump'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/dump');
        expect(
          find.text('A Safehouse for your Unplanned Tasks'),
          findsOneWidget,
        );

        // Return to Home and verify scroll offset was preserved.
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/home');
        final restoredPixels = tester
            .state<ScrollableState>(
              find.descendant(
                of: homeScrollable,
                matching: find.byType(Scrollable),
              ),
            )
            .position
            .pixels;
        expect(restoredPixels, closeTo(homeScrollPosition, 0.5));
      },
    );

    testWidgets('switches layout at 600 px and 1024 px breakpoints', (
      tester,
    ) async {
      final router = createAppRouter();
      addTearDown(router.dispose);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;

      // Phone: 599 px -> BottomNavBar
      tester.view.physicalSize = const Size(599, 850);
      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides,
          child: PlanBApp(routerOverride: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PlanBBottomNavBar), findsOneWidget);
      expect(find.byType(PlanBNavRail), findsNothing);
      expect(find.byType(PlanBSideNav), findsNothing);

      // Tablet: 600 px -> NavRail
      tester.view.physicalSize = const Size(600, 1024);
      await tester.pumpAndSettle();
      expect(find.byType(PlanBNavRail), findsOneWidget);
      expect(find.byType(PlanBBottomNavBar), findsNothing);
      expect(find.byType(PlanBSideNav), findsNothing);

      // Upper tablet boundary: 1024 px -> NavRail
      tester.view.physicalSize = const Size(1024, 1024);
      await tester.pumpAndSettle();
      expect(find.byType(PlanBNavRail), findsOneWidget);
      expect(find.byType(PlanBSideNav), findsNothing);

      // Desktop: 1025 px -> SideNav
      tester.view.physicalSize = const Size(1025, 1024);
      await tester.pumpAndSettle();
      expect(find.byType(PlanBSideNav), findsOneWidget);
      expect(find.byType(PlanBNavRail), findsNothing);
      expect(find.byType(PlanBBottomNavBar), findsNothing);

      // Desktop 1440 px -> SideNav can navigate tabs
      tester.view.physicalSize = const Size(1440, 1024);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Todo'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/todo');
    });

    testWidgets('/dev/gallery route opens when enabled, Home opens when off', (
      tester,
    ) async {
      final debugRouter = createAppRouter(initialLocation: '/dev/gallery');
      addTearDown(debugRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides,
          child: PlanBApp(routerOverride: debugRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Component Gallery'), findsOneWidget);

      final releaseRouter = createAppRouter(
        initialLocation: '/dev/gallery',
        enableDevGallery: false,
      );
      addTearDown(releaseRouter.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides,
          child: PlanBApp(routerOverride: releaseRouter),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Component Gallery'), findsNothing);
      expect(releaseRouter.routeInformationProvider.value.uri.path, '/home');
    });
  });
}
