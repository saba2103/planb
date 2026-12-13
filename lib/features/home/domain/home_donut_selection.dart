import 'package:meta/meta.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/free_slots.dart';

/// Summary modes cycled when tapping the centre of the Home donut.
enum HomeDonutMode {
  planned,
  available,
  fixed,
  flexible;

  /// Next summary mode in the tap cycle:
  /// Planned -> Available -> Fixed -> Flexible -> Planned.
  HomeDonutMode get next => switch (this) {
    HomeDonutMode.planned => HomeDonutMode.available,
    HomeDonutMode.available => HomeDonutMode.fixed,
    HomeDonutMode.fixed => HomeDonutMode.flexible,
    HomeDonutMode.flexible => HomeDonutMode.planned,
  };
}

/// Semantic accent category for the donut centre title.
enum HomeDonutAccent { planned, available, fixed, flexible, label }

/// Active selection state of the Home "TODAY" donut chart.
@immutable
sealed class HomeDonutSelection {
  const HomeDonutSelection();

  /// Default Planned summary selection.
  static const HomeDonutSelection initial = HomeDonutSummarySelection(
    HomeDonutMode.planned,
  );

  /// Cycles summary modes when tapping the donut centre.
  ///
  /// When inspecting a specific task arc or free slot, tapping the centre
  /// returns to the default [HomeDonutMode.planned] view.
  HomeDonutSelection onCenterTap() => switch (this) {
    HomeDonutSummarySelection(:final mode) => HomeDonutSummarySelection(
      mode.next,
    ),
    HomeDonutTaskSelection() || HomeDonutFreeSlotSelection() => initial,
  };

  /// Toggles selection of a timed [task] arc.
  HomeDonutSelection onTaskArcTap(DayTask task) {
    if (this case HomeDonutTaskSelection(task: final current)
        when current.id == task.id) {
      return initial;
    }
    return HomeDonutTaskSelection(task);
  }

  /// Toggles selection of a [slot] free arc.
  HomeDonutSelection onFreeArcTap(FreeSlot slot) {
    if (this case HomeDonutFreeSlotSelection(slot: final current)
        when current == slot) {
      return initial;
    }
    return HomeDonutFreeSlotSelection(slot);
  }
}

/// Showing one of the four aggregate summary modes in the donut centre.
@immutable
final class HomeDonutSummarySelection extends HomeDonutSelection {
  const HomeDonutSummarySelection(this.mode);

  final HomeDonutMode mode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDonutSummarySelection && other.mode == mode;

  @override
  int get hashCode => mode.hashCode;

  @override
  String toString() => 'HomeDonutSummarySelection(${mode.name})';
}

/// Inspecting a tapped timed task arc (displays its label total and range).
@immutable
final class HomeDonutTaskSelection extends HomeDonutSelection {
  const HomeDonutTaskSelection(this.task);

  final DayTask task;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDonutTaskSelection && other.task == task;

  @override
  int get hashCode => task.hashCode;

  @override
  String toString() => 'HomeDonutTaskSelection(${task.id})';
}

/// Inspecting a tapped free (hatched) arc (displays its length and range).
@immutable
final class HomeDonutFreeSlotSelection extends HomeDonutSelection {
  const HomeDonutFreeSlotSelection(this.slot);

  final FreeSlot slot;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDonutFreeSlotSelection && other.slot == slot;

  @override
  int get hashCode => slot.hashCode;

  @override
  String toString() => 'HomeDonutFreeSlotSelection($slot)';
}

/// Pure-Dart presentation data rendered inside the Home donut centre.
@immutable
class HomeDonutCenterData {
  const HomeDonutCenterData({
    required this.title,
    required this.accent,
    required this.durationMin,
    required this.subtitle,
    this.labelColourKey,
    this.unplacedLabel,
    this.isSubtitleEmphasized = false,
  });

  final String title;
  final HomeDonutAccent accent;
  final String? labelColourKey;
  final int durationMin;
  final String subtitle;
  final String? unplacedLabel;
  final bool isSubtitleEmphasized;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeDonutCenterData &&
          title == other.title &&
          accent == other.accent &&
          labelColourKey == other.labelColourKey &&
          durationMin == other.durationMin &&
          subtitle == other.subtitle &&
          unplacedLabel == other.unplacedLabel &&
          isSubtitleEmphasized == other.isSubtitleEmphasized;

  @override
  int get hashCode => Object.hash(
    title,
    accent,
    labelColourKey,
    durationMin,
    subtitle,
    unplacedLabel,
    isSubtitleEmphasized,
  );

  @override
  String toString() =>
      'HomeDonutCenterData(title: $title, durationMin: $durationMin, '
      'subtitle: $subtitle, unplacedLabel: $unplacedLabel)';
}
