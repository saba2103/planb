import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/recurrence/series_editor.dart';
import 'package:planb/core/router/lost_page.dart';
import 'package:planb/core/widgets/app_shell.dart';
import 'package:planb/core/widgets/dev_gallery_screen.dart';
import 'package:planb/core/widgets/dev_sync_screen.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/auth/presentation/auth_screen.dart';
import 'package:planb/features/calendar/presentation/calendar_screen.dart';
import 'package:planb/features/charts/presentation/charts_screen.dart';
import 'package:planb/features/home/presentation/home_screen.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';
import 'package:planb/features/settings/presentation/appearance_settings_screen.dart';
import 'package:planb/features/settings/presentation/delete_account_screen.dart';
import 'package:planb/features/settings/presentation/labels_settings_screen.dart';
import 'package:planb/features/settings/presentation/routine_settings_screen.dart';
import 'package:planb/features/settings/presentation/settings_screen.dart';
import 'package:planb/features/settings/presentation/why_planb_screen.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/presentation/dump_review_screen.dart';
import 'package:planb/features/task_dump/presentation/task_dump_screen.dart';
import 'package:planb/features/tasks/domain/task_repeat_option.dart';
import 'package:planb/features/tasks/presentation/create_edit_task_sheet.dart';
import 'package:planb/features/tasks/presentation/task_detail_sheet.dart';
import 'package:planb/features/tasks/presentation/task_form_controller.dart';
import 'package:planb/features/tasks/presentation/task_sheet_page.dart';
import 'package:planb/features/todo/presentation/todo_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// Builds a [GoRouter] configured with `/auth`, `/onboarding`, PlanB's 5-tab
/// [StatefulShellRoute], and debug-only `/dev/gallery` and `/dev/sync` routes.
GoRouter createAppRouter({
  String initialLocation = '/home',
  bool enableDevGallery = kDebugMode,
  bool enableDevSync = kDebugMode,
  GoRouterRedirect? redirect,
  Listenable? refreshListenable,
  bool Function() showLostPage = openLostPage,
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
    redirect: redirect,
    refreshListenable: refreshListenable,
    onException: (_, state, router) {
      // Leftovers of a sign-in redirect (`#error=...`) aren't a missing page.
      final isSignInResult =
          state.uri.toString().contains('=') && !state.uri.hasQuery;
      if (isSignInResult || !showLostPage()) router.go('/home');
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/auth',
        name: 'auth',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PlanBRouteTitle(
          title: planBRouteTitleForPath(state.uri.path),
          child: const AuthScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PlanBRouteTitle(
          title: planBRouteTitleForPath(state.uri.path),
          child: const OnboardingScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return PlanBRouteTitle(
            title: planBRouteTitleForPath(state.uri.path),
            child: PlanBAppShell(navigationShell: navigationShell),
          );
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            navigatorKey: homeNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: calendarNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/calendar',
                name: 'calendar',
                builder: (context, state) => const CalendarScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: ':date',
                    name: 'calendar-date',
                    builder: (context, state) => CalendarScreen(
                      initialDateParam: state.pathParameters['date'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: chartsNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/charts',
                name: 'charts',
                builder: (context, state) => ChartsScreen(
                  openWeeklyReview:
                      state.uri.queryParameters['review'] == 'week',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: todoNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/todo',
                name: 'todo',
                builder: (context, state) => const TodoScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: dumpNavigatorKey,
            routes: <RouteBase>[
              GoRoute(
                path: '/dump',
                name: 'dump',
                builder: (context, state) => TaskDumpScreen(
                  fromEveningNotification:
                      state.uri.queryParameters['evening'] == '1',
                ),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'review',
                    name: 'dump-review',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => PlanBRouteTitle(
                      title: planBRouteTitleForPath(state.uri.path),
                      child: DumpReviewScreen(
                        scope: DumpReviewScope.fromQuery(
                          state.uri.queryParameters['scope'],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/task/new',
        name: 'task-new',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final q = state.uri.queryParameters;
          final args = TaskFormLaunchArgs.create(
            date: q['date'],
            startMinute: int.tryParse(q['start'] ?? ''),
            durationMin: int.tryParse(q['duration'] ?? ''),
            title: q['title'],
            fromDumpId: q['fromDump'],
            initialRepeatPreset: _parseRepeatPreset(q['repeat']),
          );
          return PlanBTaskSheetPage<DateTime?>(
            key: state.pageKey,
            name: state.name,
            desktopPresentation: PlanBDesktopSheetPresentation.dialog,
            child: PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: CreateEditTaskSheet(launchArgs: args),
            ),
          );
        },
      ),
      GoRoute(
        path: '/task/:id/edit',
        name: 'task-edit',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final taskId = state.pathParameters['id'] ?? '';
          final q = state.uri.queryParameters;
          final args = TaskFormLaunchArgs.edit(
            editId: taskId,
            date: q['date'],
            initialScope: _parseEditScope(q['scope']),
            prefill: TaskEditPrefill.fromQueryParameters(q),
          );
          return PlanBTaskSheetPage<DateTime?>(
            key: state.pageKey,
            name: state.name,
            desktopPresentation: PlanBDesktopSheetPresentation.dialog,
            child: PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: CreateEditTaskSheet(launchArgs: args),
            ),
          );
        },
      ),
      GoRoute(
        path: '/task/:id',
        name: 'task-detail',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final taskId = state.pathParameters['id'] ?? '';
          final date = state.uri.queryParameters['date'];
          return PlanBTaskSheetPage<void>(
            key: state.pageKey,
            name: state.name,
            child: PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: TaskDetailSheet(taskId: taskId, occurrenceDate: date),
            ),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PlanBRouteTitle(
          title: planBRouteTitleForPath(state.uri.path),
          child: const SettingsScreen(),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'labels',
            name: 'settings-labels',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: const LabelsSettingsScreen(),
            ),
          ),
          GoRoute(
            path: 'routine',
            name: 'settings-routine',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: const RoutineSettingsScreen(),
            ),
          ),
          GoRoute(
            path: 'appearance',
            name: 'settings-appearance',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: const AppearanceSettingsScreen(),
            ),
          ),
          GoRoute(
            path: 'why-planb',
            name: 'settings-why-planb',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: const WhyPlanBScreen(),
            ),
          ),
          GoRoute(
            path: 'delete-account',
            name: 'settings-delete-account',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => PlanBRouteTitle(
              title: planBRouteTitleForPath(state.uri.path),
              child: const DeleteAccountScreen(),
            ),
          ),
        ],
      ),
      if (enableDevGallery)
        GoRoute(
          path: '/dev/gallery',
          name: 'dev-gallery',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => PlanBRouteTitle(
            title: planBRouteTitleForPath(state.uri.path),
            child: const DevGalleryScreen(),
          ),
        ),
      if (enableDevSync)
        GoRoute(
          path: '/dev/sync',
          name: 'dev-sync',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => PlanBRouteTitle(
            title: planBRouteTitleForPath(state.uri.path),
            child: const DevSyncScreen(),
          ),
        ),
    ],
  );
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final authNotifier = ValueNotifier<AuthRouteState>(
    ref.read(authRouteStateProvider),
  );
  ref
    ..listen<AuthRouteState>(authRouteStateProvider, (_, next) {
      authNotifier.value = next;
    })
    ..onDispose(authNotifier.dispose);

  final router = createAppRouter(
    refreshListenable: authNotifier,
    redirect: (_, state) => computeAuthRedirect(
      location: state.uri.path,
      authState: authNotifier.value,
      allowDevRoutes: kDebugMode,
    ),
  );
  ref.onDispose(router.dispose);
  return router;
}

SeriesEditScope? _parseEditScope(String? raw) {
  return switch (raw) {
    'thisTask' => SeriesEditScope.thisTask,
    'thisAndFollowing' => SeriesEditScope.thisAndFollowing,
    'allTasks' => SeriesEditScope.allTasks,
    _ => null,
  };
}

TaskRepeatPreset? _parseRepeatPreset(String? raw) {
  return switch (raw) {
    'daily' => TaskRepeatPreset.daily,
    'weekly' => TaskRepeatPreset.weekly,
    'weekdays' => TaskRepeatPreset.weekdays,
    _ => null,
  };
}
