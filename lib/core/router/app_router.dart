import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/widgets/app_shell.dart';
import 'package:planb/core/widgets/dev_gallery_screen.dart';
import 'package:planb/features/calendar/presentation/calendar_placeholder_screen.dart';
import 'package:planb/features/charts/presentation/charts_placeholder_screen.dart';
import 'package:planb/features/home/presentation/home_placeholder_screen.dart';
import 'package:planb/features/task_dump/presentation/task_dump_placeholder_screen.dart';
import 'package:planb/features/todo/presentation/todo_placeholder_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// Builds a [GoRouter] configured with PlanB's 5-tab [StatefulShellRoute] and
/// debug-only `/dev/gallery` route.
GoRouter createAppRouter({
  String initialLocation = '/home',
  bool enableDevGallery = kDebugMode,
}) {
  GoRouter.optionURLReflectsImperativeAPIs = true;
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'home');
  final calendarNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'calendar',
  );
  final chartsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'charts');
  final todoNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'todo');
  final dumpNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'dump');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return PlanBAppShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            navigatorKey: homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomePlaceholderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: calendarNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/calendar',
                name: 'calendar',
                builder: (context, state) => const CalendarPlaceholderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: chartsNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/charts',
                name: 'charts',
                builder: (context, state) => const ChartsPlaceholderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: todoNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/todo',
                name: 'todo',
                builder: (context, state) => const TodoPlaceholderScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: dumpNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/dump',
                name: 'dump',
                builder: (context, state) => const TaskDumpPlaceholderScreen(),
              ),
            ],
          ),
        ],
      ),
      if (enableDevGallery)
        GoRoute(
          path: '/dev/gallery',
          name: 'dev-gallery',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const DevGalleryScreen(),
        ),
    ],
  );
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = createAppRouter();
  ref.onDispose(router.dispose);
  return router;
}
