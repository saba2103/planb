import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';

/// Keeps [notificationCoordinatorProvider] alive for the lifetime of the app
/// and triggers a reschedule + permission refresh whenever the app returns to
/// the foreground.
class NotificationLifecycleHost extends ConsumerStatefulWidget {
  const NotificationLifecycleHost({
    required this.router,
    required this.child,
    super.key,
  });

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<NotificationLifecycleHost> createState() =>
      _NotificationLifecycleHostState();
}

class _NotificationLifecycleHostState
    extends ConsumerState<NotificationLifecycleHost> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        unawaited(
          ref.read(notificationCoordinatorProvider.notifier).onAppResumed(),
        );
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationCoordinatorProvider);
    ref
        .read(notificationCoordinatorProvider.notifier)
        .attachRouter(widget.router);
    return widget.child;
  }
}
