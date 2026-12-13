import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/widgets/planb_button.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

void main() {
  final fixedClock = FixedClock(DateTime.utc(2026, 12, 15, 10, 20));
  final baseOverrides = [
    clockProvider.overrideWithValue(fixedClock),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
  ];

  group('Resize state & scroll preservation across breakpoints', () {
    testWidgets(
      'Home preserves scroll position when resizing 390 -> 834 -> 1440 -> 390',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 850);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // Scroll Home down on phone.
        final homeList = find.byKey(
          const PageStorageKey<String>('home_tab_scroll'),
        );
        await tester.drag(homeList, const Offset(0, -180));
        await tester.pump(const Duration(milliseconds: 250));

        double readScrollOffset() => tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byKey(
                      const PageStorageKey<String>('home_tab_scroll'),
                    ),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .pixels;

        final initialOffset = readScrollOffset();
        expect(initialOffset, greaterThan(40));

        // Resize Phone -> Tablet (834x1194).
        tester.view.physicalSize = const Size(834, 1194);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(PlanBNavRail), findsOneWidget);
        expect(readScrollOffset(), greaterThan(40));

        // Resize Tablet -> Desktop (1440x1024).
        tester.view.physicalSize = const Size(1440, 1024);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(PlanBSideNav), findsOneWidget);
        expect(readScrollOffset(), greaterThan(40));

        // Resize Desktop -> Phone (390x850).
        tester.view.physicalSize = const Size(390, 850);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(PlanBBottomNavBar), findsOneWidget);
        expect(readScrollOffset(), greaterThan(40));
      },
    );

    testWidgets(
      'Todo preserves draft input text when resizing across breakpoints',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 850);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/todo');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        await tester.enterText(
          find.byType(TextField).first,
          'Pack charger for trip',
        );
        await tester.pump(const Duration(milliseconds: 100));

        // Resize Phone -> Tablet -> Desktop -> Phone.
        for (final size in const <Size>[
          Size(834, 1194),
          Size(1440, 1024),
          Size(390, 850),
        ]) {
          tester.view.physicalSize = size;
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('Pack charger for trip'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'Calendar preserves selected date across 390 -> 834 -> 1440 -> 390',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(390, 850);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/calendar/2026-12-18');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2026-12-18',
        );

        for (final size in const <Size>[
          Size(834, 1194),
          Size(1440, 1024),
          Size(390, 850),
        ]) {
          tester.view.physicalSize = size;
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            router.routeInformationProvider.value.uri.path,
            '/calendar/2026-12-18',
          );
        }
      },
    );
  });

  group('Web keyboard shortcuts, hover/focus states, and route titles', () {
    testWidgets(
      'N opens New Task, Esc closes it, T/D jump & focus, arrows move Calendar',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1440, 1024);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // Verify Home route Title.
        expect(
          tester.widget<Title>(find.byType(Title).last).title,
          'Home \u00B7 PlanB',
        );

        // Press N -> opens Create Task dialog.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(router.routeInformationProvider.value.uri.path, '/task/new');
        expect(find.text('Create a New Task'), findsOneWidget);

        // Press Esc -> closes sheet back to Home.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(router.routeInformationProvider.value.uri.path, '/home');

        // Press T -> navigates to Todo and focuses input.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(router.routeInformationProvider.value.uri.path, '/todo');

        // While TextField is focused, typing 'n' does NOT trigger New Task!
        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(router.routeInformationProvider.value.uri.path, '/todo');

        // Unfocus input so shortcuts re-enable.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 100));

        // Press D -> navigates to Task Dump.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(router.routeInformationProvider.value.uri.path, '/dump');

        // Unfocus and switch to Calendar -> ArrowRight / ArrowLeft move days.
        FocusManager.instance.primaryFocus?.unfocus();
        router.go('/calendar/2026-12-15');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2026-12-15',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2026-12-16',
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.path,
          '/calendar/2026-12-15',
        );
      },
    );

    testWidgets('PlanBButton renders hover state and keyboard focus ring', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: Scaffold(
            body: Center(
              child: PlanBButton(
                label: 'New Task',
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      // Hover with mouse pointer.
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.byType(PlanBButton)));
      await tester.pump(const Duration(milliseconds: 150));

      final hoveredContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(PlanBButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final hoveredDecoration = hoveredContainer.decoration! as BoxDecoration;
      expect(hoveredDecoration.color, PlanBPrimitives.brandBrandBlueHover);

      // Focus via keyboard Tab and activate via Space.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 150));

      final focusedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(PlanBButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final focusedDecoration = focusedContainer.decoration! as BoxDecoration;
      expect(focusedDecoration.boxShadow, isNotNull);
      expect(focusedDecoration.boxShadow, isNotEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tapped, isTrue);
    });
  });

  group('Landscape phones & tablet split-screen zero-overflow', () {
    const viewports = <String, Size>{
      'phone_landscape_compact': Size(667, 375),
      'phone_landscape_wide': Size(844, 390),
      'split_screen_narrow': Size(410, 1024),
      'split_screen_tablet': Size(600, 1024),
      'ipad_portrait': Size(768, 1024),
      'ipad_landscape': Size(1194, 834),
      'desktop_min': Size(1025, 768),
    };

    const routes = <String>[
      '/home',
      '/calendar',
      '/charts',
      '/todo',
      '/dump',
      '/settings',
    ];

    for (final vp in viewports.entries) {
      testWidgets('renders all routes cleanly at ${vp.key} (${vp.value})', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = vp.value;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        for (final route in routes) {
          router.go(route);
          await tester.pump(const Duration(milliseconds: 250));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Unexpected exception on $route at ${vp.key}',
          );
        }
      });
    }
  });
}
