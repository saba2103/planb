import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/router/app_shortcuts_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/calendar/domain/calendar_day_snapshot.dart';
import 'package:planb/features/home/presentation/home_providers.dart';

/// Global web/desktop keyboard shortcut host wrapping the app router.
///
/// Shortcuts (suppressed whenever focus is inside an editable text field):
/// - `N`: open New Task sheet (pre-fills active Calendar date when on Calendar)
/// - `T`: jump to Todo and focus the todo input bar
/// - `D`: jump to Task Dump and focus the dump input bar
/// - `ArrowLeft` / `ArrowRight`: move `-1` / `+1` day while on Calendar
/// - `Esc`: close the topmost modal sheet or dialog (works even when an input
///   inside a sheet has focus)
class PlanBKeyboardShortcutsHost extends ConsumerStatefulWidget {
  const PlanBKeyboardShortcutsHost({
    required this.router,
    required this.child,
    super.key,
  });

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<PlanBKeyboardShortcutsHost> createState() =>
      _PlanBKeyboardShortcutsHostState();
}

class _PlanBKeyboardShortcutsHostState
    extends ConsumerState<PlanBKeyboardShortcutsHost> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) return false;

    final key = event.logicalKey;

    // Escape closes active modal sheets, dialogs, or pushed sub-sheets.
    if (key == LogicalKeyboardKey.escape) {
      final rootNav = widget.router.routerDelegate.navigatorKey.currentState;
      if (rootNav != null && rootNav.canPop()) {
        rootNav.maybePop();
        return true;
      }
      return false;
    }

    // Ignore shortcuts when modifier keys are held (so Cmd/Ctrl+N/T/D etc.
    // keep native browser & OS behaviour intact).
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isMetaPressed ||
        keyboard.isControlPressed ||
        keyboard.isAltPressed) {
      return false;
    }

    // Never hijack keystrokes while typing inside any text field.
    if (_isTextInputFocused()) {
      return false;
    }

    // Do not trigger global navigation shortcuts while a modal route/dialog is
    // open on top of the shell, or on auth/onboarding routes.
    final rootNav = widget.router.routerDelegate.navigatorKey.currentState;
    if (rootNav != null && rootNav.canPop()) {
      return false;
    }

    final currentPath = widget.router.routeInformationProvider.value.uri.path;
    if (currentPath == '/auth' ||
        currentPath == '/onboarding' ||
        currentPath.startsWith('/task/')) {
      return false;
    }

    if (key == LogicalKeyboardKey.keyN) {
      if (currentPath == '/calendar' || currentPath.startsWith('/calendar/')) {
        final dateIso = _resolveCurrentCalendarIso(currentPath);
        unawaited(widget.router.push('/task/new?date=$dateIso'));
      } else {
        unawaited(widget.router.push('/task/new'));
      }
      return true;
    }

    if (key == LogicalKeyboardKey.keyT) {
      widget.router.go('/todo');
      ref.read(todoFocusRequestProvider.notifier).requestFocus();
      return true;
    }

    if (key == LogicalKeyboardKey.keyD) {
      widget.router.go('/dump');
      ref.read(dumpFocusRequestProvider.notifier).requestFocus();
      return true;
    }

    if ((key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight) &&
        (currentPath == '/calendar' || currentPath.startsWith('/calendar/'))) {
      final currentIso = _resolveCurrentCalendarIso(currentPath);
      final currentDate =
          parseIsoDateOrNull(currentIso) ?? ref.read(homeClockProvider).date;
      final delta = key == LogicalKeyboardKey.arrowRight ? 1 : -1;
      final nextDate = addDays(currentDate, delta);
      final nextIso = formatIsoDate(nextDate);
      ref.read(activeCalendarDateProvider.notifier).dateIso = nextIso;
      widget.router.go('/calendar/$nextIso');
      return true;
    }

    return false;
  }

  String _resolveCurrentCalendarIso(String currentPath) {
    if (currentPath.startsWith('/calendar/')) {
      final segment = currentPath.substring('/calendar/'.length);
      if (parseIsoDateOrNull(segment) != null) {
        return segment;
      }
    }
    final active = ref.read(activeCalendarDateProvider);
    if (active != null && parseIsoDateOrNull(active) != null) {
      return active;
    }
    return formatIsoDate(ref.read(homeClockProvider).date);
  }

  static bool _isTextInputFocused() {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
