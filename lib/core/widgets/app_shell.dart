import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';

/// Responsive shell hosting PlanB's 5 tab branches via
/// [StatefulNavigationShell].
///
/// Switches navigation chrome at the Material / PlanB breakpoints:
/// - `< 600 px`: bottom [PlanBBottomNavBar]
/// - `600 .. 1024 px`: [PlanBNavRail]
/// - `> 1024 px`: [PlanBSideNav]
class PlanBAppShell extends StatelessWidget {
  const PlanBAppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width > PlanBMetrics.layoutBreakpointDesktop) {
      return Scaffold(
        body: Row(
          children: [
            PlanBSideNav(
              currentIndex: navigationShell.currentIndex,
              onSelect: _onSelectTab,
              onNewTask: () => unawaited(context.push('/task/new')),
              onProfileTap: () {},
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
              onAvatarTap: () {},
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
