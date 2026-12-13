import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Incremented by keyboard shortcut `T` so the Todo screen focuses its input
/// bar immediately upon navigation.
class TodoFocusRequestNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void requestFocus() => state = state + 1;
}

final todoFocusRequestProvider =
    NotifierProvider<TodoFocusRequestNotifier, int>(
      TodoFocusRequestNotifier.new,
    );

/// Incremented by keyboard shortcut `D` so the Task Dump screen focuses its
/// input bar immediately upon navigation.
class DumpFocusRequestNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void requestFocus() => state = state + 1;
}

final dumpFocusRequestProvider =
    NotifierProvider<DumpFocusRequestNotifier, int>(
      DumpFocusRequestNotifier.new,
    );

/// Tracks the currently selected Calendar ISO date (`YYYY-MM-DD`) so global
/// shortcuts (`N`, `ArrowLeft`, `ArrowRight`) stay aligned with Calendar state.
class ActiveCalendarDateNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  String? get dateIso => state;

  set dateIso(String? iso) => state = iso;
}

final activeCalendarDateProvider =
    NotifierProvider<ActiveCalendarDateNotifier, String?>(
      ActiveCalendarDateNotifier.new,
    );
