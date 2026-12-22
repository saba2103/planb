import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_lifecycle_host.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/widgets/keyboard_shortcuts_host.dart';
import 'package:planb/features/notifications/presentation/notification_lifecycle_host.dart';
import 'package:planb/features/settings/presentation/profile_time_zone_repair.dart';

/// Root widget for PlanB wired to [PlanBTheme] (Light & Dark),
/// [themeModeControllerProvider], [AnalyticsLifecycleHost],
/// [NotificationLifecycleHost], [PlanBKeyboardShortcutsHost], and
/// [appRouterProvider].
class PlanBApp extends ConsumerWidget {
  const PlanBApp({super.key, this.routerOverride});

  final GoRouter? routerOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..watch(profileThemeSyncProvider)
      ..watch(profileTimeZoneRepairProvider);
    final themeMode = ref.watch(themeModeControllerProvider);
    final router = routerOverride ?? ref.watch<GoRouter>(appRouterProvider);

    return AnalyticsLifecycleHost(
      child: PlanBKeyboardShortcutsHost(
        router: router,
        child: NotificationLifecycleHost(
          router: router,
          child: MaterialApp.router(
            title: 'PlanB',
            debugShowCheckedModeBanner: false,
            theme: buildPlanBThemeData(Brightness.light),
            darkTheme: buildPlanBThemeData(Brightness.dark),
            themeMode: themeMode,
            routerConfig: router,
          ),
        ),
      ),
    );
  }
}
