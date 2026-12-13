import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/domain/settings_models.dart';

/// Responsive shell hosting PlanB's 5 tab branches via
/// [StatefulNavigationShell].
///
/// Switches navigation chrome at the Material / PlanB breakpoints:
/// - `< 600 px`: bottom [PlanBBottomNavBar]
/// - `600 .. 1024 px`: [PlanBNavRail]
/// - `> 1024 px`: [PlanBSideNav]
class PlanBAppShell extends ConsumerWidget {
  const PlanBAppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final authUser = ref.watch(authUserStreamProvider).asData?.value;
    final hasIdentity = profile != null || authUser != null;
    final summary = hasIdentity
        ? SettingsProfileSummary.fromSources(
            profile: profile,
            authUser: authUser,
          )
        : null;
    final avatarInitials = summary?.initial ?? 'S';
    final userName = summary?.displayName ?? 'Saba';
    final accountSubtitle = summary?.providerLabel ?? 'Google account';

    if (width > PlanBMetrics.layoutBreakpointDesktop) {
      return Scaffold(
        body: Row(
          children: [
            PlanBSideNav(
              currentIndex: navigationShell.currentIndex,
              onSelect: _onSelectTab,
              onNewTask: () => unawaited(context.push('/task/new')),
              onProfileTap: () => unawaited(context.push('/settings')),
              userName: userName,
              accountSubtitle: accountSubtitle,
              avatarInitials: avatarInitials,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    if (width >= PlanBMetrics.layoutBreakpointTablet) {
      return Scaffold(
        body: Row(
          children: [
            PlanBNavRail(
              currentIndex: navigationShell.currentIndex,
              onSelect: _onSelectTab,
              onNewTask: () => unawaited(context.push('/task/new')),
              onAvatarTap: () => unawaited(context.push('/settings')),
              avatarInitials: avatarInitials,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: PlanBBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onSelect: _onSelectTab,
      ),
    );
  }
}
