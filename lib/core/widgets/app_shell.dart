import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/widgets/planb_nav_bar.dart';
import 'package:planb/core/widgets/responsive_layout.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_countdown_clock.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/domain/countdown_format.dart';
import 'package:planb/features/settings/domain/settings_models.dart';
import 'package:planb/features/settings/presentation/settings_providers.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';

/// Responsive shell hosting PlanB's 5 tab branches via
/// [StatefulNavigationShell].
///
/// Switches navigation chrome at PlanB's breakpoints while keeping
/// [navigationShell] mounted inside a single consistent `Row -> Expanded` slot
/// with a stable [GlobalKey] so resizing across `< 600 px`, `600..1024 px`,
/// and `> 1024 px` never unmounts tab state or loses scroll position.
class PlanBAppShell extends ConsumerStatefulWidget {
  const PlanBAppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<PlanBAppShell> createState() => _PlanBAppShellState();
}

class _PlanBAppShellState extends ConsumerState<PlanBAppShell> {
  final GlobalKey _shellContentKey = GlobalKey(
    debugLabel: 'planb_shell_content',
  );

  void _onSelectTab(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  void _openSettings() {
    unawaited(context.push('/settings'));
  }

  void _openNewTask() {
    unawaited(context.push('/task/new'));
  }

  @override
  Widget build(BuildContext context) {
    final windowClass = context.planBWindowClass;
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

    final todoOverdueCount =
        ref.watch(todoListSnapshotProvider).asData?.value.overdueCount ?? 0;
    final dumpActiveCount =
        ref.watch(activeDumpTaskCountProvider).asData?.value ?? 0;

    Widget? sideNavigation;
    if (windowClass == PlanBWindowClass.desktop) {
      final clock = ref.watch(clockProvider);
      final policy = ref.watch(homeDayPolicyProvider);
      final tickEnabled = ref.watch(homeLiveTickerEnabledProvider);
      final countdownFormat = ref.watch(
        currentNudgeSettingsProvider.select((s) => s.countdownFormat),
      );
      final isWindDown =
          ref.watch(homeRevampSnapshotProvider).asData?.value.isWindDown ??
          false;

      sideNavigation = PlanBSideNav(
        currentIndex: widget.navigationShell.currentIndex,
        onSelect: _onSelectTab,
        onSettingsTap: _openSettings,
        onNewTask: _openNewTask,
        onProfileTap: _openSettings,
        userName: userName,
        accountSubtitle: accountSubtitle,
        avatarInitials: avatarInitials,
        todoOverdueCount: todoOverdueCount,
        dumpActiveCount: dumpActiveCount,
        showCountdown: countdownFormat != CountdownFormat.off,
        countdownHeaderLabel: countdownFormat == CountdownFormat.hm
            ? 'Time left today'
            : 'Hours left today',
        countdownFooterLabel: isWindDown
            ? 'Day is done \u00B7 ticking quietly'
            : countdownFormat == CountdownFormat.hm
            ? 'Updates every minute'
            : 'Ticks down every second',
        countdownWidget: HomeCountdownClock(
          clock: clock,
          policy: policy,
          format: countdownFormat,
          isWindDown: isWindDown,
          tickEnabled: tickEnabled,
          textAlign: TextAlign.left,
          textColor: isWindDown
              ? PlanBPrimitives.primaryNeutral400
              : PlanBPrimitives.primaryNeutral0,
          boundaryKey: const Key('side_nav_countdown_repaint_boundary'),
          valueKey: const Key('side_nav_countdown_value'),
          onMidnightCrossed: () {
            ref.read(homeClockProvider.notifier).syncWithClock();
          },
        ),
      );
    } else if (windowClass == PlanBWindowClass.tablet) {
      sideNavigation = PlanBNavRail(
        currentIndex: widget.navigationShell.currentIndex,
        onSelect: _onSelectTab,
        onSettingsTap: _openSettings,
        onNewTask: _openNewTask,
        onAvatarTap: _openSettings,
        avatarInitials: avatarInitials,
      );
    }

    return Scaffold(
      body: Row(
        children: [
          ?sideNavigation,
          Expanded(
            child: KeyedSubtree(
              key: _shellContentKey,
              child: widget.navigationShell,
            ),
          ),
        ],
      ),
      bottomNavigationBar: windowClass == PlanBWindowClass.phone
          ? PlanBBottomNavBar(
              currentIndex: widget.navigationShell.currentIndex,
              onSelect: _onSelectTab,
            )
          : null,
    );
  }
}
