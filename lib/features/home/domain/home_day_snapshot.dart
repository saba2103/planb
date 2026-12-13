import 'package:meta/meta.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_budget.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/core/time/duration_formatting.dart';
import 'package:planb/core/time/free_slots.dart';
import 'package:planb/features/home/domain/home_donut_selection.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const List<String> _monthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdayNames = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Formats a calendar date for Home's date header (e.g. `"28 December, 2024"`).
String formatHomeDate(DateTime date) {
  final d = dateOnly(date);
  return '${d.day} ${_monthNames[d.month - 1]}, ${d.year}';
}

/// Returns the English weekday name for [date] (e.g. `"Wednesday"`).
String homeWeekdayName(DateTime date) =>
    _weekdayNames[dateOnly(date).weekday - 1];

/// Formats a task count label (`"0 Tasks"`, `"1 Task"`, `"12 Tasks"`).
String formatTaskCount(int count) => count == 1 ? '1 Task' : '$count Tasks';

/// A visual segment on the 24-hour mini timeline bar and Today donut
/// (`0..1440`).
@immutable
class HomeTimelineSegment {
  const HomeTimelineSegment({
    required this.startMinute,
    required this.endMinute,
    required this.task,
    required this.isCountsTomorrow,
  }) : assert(
         startMinute >= 0 && startMinute < minutesPerDay,
         'startMinute must be in 0..1439',
       ),
       assert(
         endMinute > startMinute && endMinute <= minutesPerDay,
         'endMinute must be in (startMinute..1440]',
       );

  final int startMinute;
  final int endMinute;
  final DayTask task;

  /// `true` when this segment belongs to tomorrow's midnight-crossing task
  /// starting late this evening (drawn faded and excluded from today's budget).
  final bool isCountsTomorrow;

  int get spanMinutes => endMinute - startMinute;

  String? get labelColourKey => task.label?.colourKey;

  TaskKind get kind => task.kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeTimelineSegment &&
          startMinute == other.startMinute &&
          endMinute == other.endMinute &&
          task == other.task &&
          isCountsTomorrow == other.isCountsTomorrow;

  @override
  int get hashCode =>
      Object.hash(startMinute, endMinute, task, isCountsTomorrow);
}

/// Entry in Home's chronological Today list (either a timed task or free slot).
@immutable
sealed class HomeListEntry {
  const HomeListEntry();

  int get sortStartMinute;
}

/// A timed task row in Home's Today list.
@immutable
final class HomeTaskListEntry extends HomeListEntry {
  const HomeTaskListEntry(this.task);

  final DayTask task;

  @override
  int get sortStartMinute {
    final start = task.startMinute ?? 0;
    return start < 0 ? 0 : start;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeTaskListEntry && other.task == task;

  @override
  int get hashCode => task.hashCode;
}

/// An "Add New Task" free-slot row in Home's Today list.
@immutable
final class HomeFreeSlotListEntry extends HomeListEntry {
  const HomeFreeSlotListEntry(this.slot);

  final FreeSlot slot;

  @override
  int get sortStartMinute => slot.startMinute;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeFreeSlotListEntry && other.slot == slot;

  @override
  int get hashCode => slot.hashCode;
}

/// Complete, pure-Dart Home screen view model for a single day.
///
/// Every total, strip proportion, timeline segment, donut slice, and list row
/// is derived from [DayBudget.compute] and [FreeSlots.compute] so all widgets
/// on Home are guaranteed to agree with each other and with P04's domain core.
@immutable
class HomeDaySnapshot {
  const HomeDaySnapshot._({
    required this.date,
    required this.budget,
    required this.timedTasks,
    required this.untimedTasks,
    required this.flexibleTasks,
    required this.freeSlots,
    required this.timelineEntries,
    required this.timelineSegments,
    required this.fixedTaskCount,
    required this.flexibleTaskCount,
    required this.activeDumpTaskCount,
  });

  /// Builds a [HomeDaySnapshot] from resolved [tasks] spanning at least
  /// `[date, date + 1 day]`.
  factory HomeDaySnapshot.build({
    required DateTime date,
    required Iterable<DayTask> tasks,
    int activeDumpTaskCount = 0,
    DayPolicy policy = const DayPolicy(),
  }) {
    final targetDate = dateOnly(date);
    final taskList = tasks.toList(growable: false);
    final budget = DayBudget.compute(
      date: targetDate,
      tasks: taskList,
      policy: policy,
    );

    final todayTasks =
        taskList.where((t) => isSameCalendarDate(t.date, targetDate)).toList()
          ..sort(DayTask.compare);

    final timedTasks = todayTasks.where((t) => t.isTimed).toList();
    final untimedTasks = todayTasks.where((t) => t.isUntimed).toList();
    final flexibleTasks = todayTasks
        .where((t) => t.kind == TaskKind.flexible)
        .toList();

    var fixedTaskCount = 0;
    var flexibleTaskCount = 0;
    for (final task in todayTasks) {
      switch (task.kind) {
        case TaskKind.fixed:
          fixedTaskCount += 1;
        case TaskKind.flexible:
          flexibleTaskCount += 1;
      }
    }

    final freeSlots = FreeSlots.compute(
      date: targetDate,
      tasks: taskList,
      countsTomorrow: budget.countsTomorrow,
    );

    // Interleave timed tasks and free slots in chronological order.
    // Tasks at a given minute appear before a free slot starting there.
    final entries =
        <HomeListEntry>[
          for (final task in timedTasks) HomeTaskListEntry(task),
          for (final slot in freeSlots) HomeFreeSlotListEntry(slot),
        ]..sort((a, b) {
          final startCmp = a.sortStartMinute.compareTo(b.sortStartMinute);
          if (startCmp != 0) return startCmp;
          if (a is HomeTaskListEntry && b is HomeFreeSlotListEntry) return -1;
          if (a is HomeFreeSlotListEntry && b is HomeTaskListEntry) return 1;
          if (a is HomeTaskListEntry && b is HomeTaskListEntry) {
            return DayTask.compare(a.task, b.task);
          }
          return 0;
        });

    // Build 24h visual segments (`0..1440`) for the mini timeline and donut.
    final segments = <HomeTimelineSegment>[];
    for (final task in timedTasks) {
      final start = task.startMinute!.clamp(0, minutesPerDay);
      final end = task.endMinute!.clamp(0, minutesPerDay);
      if (end > start) {
        segments.add(
          HomeTimelineSegment(
            startMinute: start,
            endMinute: end,
            task: task,
            isCountsTomorrow: false,
          ),
        );
      }
    }
    for (final task in budget.countsTomorrow) {
      if (!task.isTimed || task.startMinute! >= 0) continue;
      final start = (minutesPerDay + task.startMinute!).clamp(0, minutesPerDay);
      if (minutesPerDay > start) {
        segments.add(
          HomeTimelineSegment(
            startMinute: start,
            endMinute: minutesPerDay,
            task: task,
            isCountsTomorrow: true,
          ),
        );
      }
    }

    // Paint faded tomorrow spillover first, then longer spans before shorter
    // spans so shorter overlapping Flexible blocks stay visible and tappable.
    segments.sort((a, b) {
      if (a.isCountsTomorrow != b.isCountsTomorrow) {
        return a.isCountsTomorrow ? -1 : 1;
      }
      final startCmp = a.startMinute.compareTo(b.startMinute);
      if (startCmp != 0) return startCmp;
      final spanCmp = b.spanMinutes.compareTo(a.spanMinutes);
      if (spanCmp != 0) return spanCmp;
      return DayTask.compare(a.task, b.task);
    });

    return HomeDaySnapshot._(
      date: targetDate,
      budget: budget,
      timedTasks: List<DayTask>.unmodifiable(timedTasks),
      untimedTasks: List<DayTask>.unmodifiable(untimedTasks),
      flexibleTasks: List<DayTask>.unmodifiable(flexibleTasks),
      freeSlots: List<FreeSlot>.unmodifiable(freeSlots),
      timelineEntries: List<HomeListEntry>.unmodifiable(entries),
      timelineSegments: List<HomeTimelineSegment>.unmodifiable(segments),
      fixedTaskCount: fixedTaskCount,
      flexibleTaskCount: flexibleTaskCount,
      activeDumpTaskCount: activeDumpTaskCount,
    );
  }

  final DateTime date;
  final DayBudget budget;
  final List<DayTask> timedTasks;
  final List<DayTask> untimedTasks;
  final List<DayTask> flexibleTasks;
  final List<FreeSlot> freeSlots;
  final List<HomeListEntry> timelineEntries;
  final List<HomeTimelineSegment> timelineSegments;
  final int fixedTaskCount;
  final int flexibleTaskCount;
  final int activeDumpTaskCount;

  List<DayTask> get countsTomorrow => budget.countsTomorrow;

  bool get isEmpty => budget.isEmpty;

  bool get isOverBudget => budget.isOverBudget;

  bool get hasUntimedTasks => untimedTasks.isNotEmpty;

  bool get hasCountsTomorrow => countsTomorrow.isNotEmpty;

  /// Total duration in minutes for all tasks on [date] sharing [labelId].
  int totalMinutesForLabel(String labelId) {
    var total = 0;
    for (final task in timedTasks) {
      if (task.label?.id == labelId) total += task.durationMin;
    }
    for (final task in untimedTasks) {
      if (task.label?.id == labelId) total += task.durationMin;
    }
    return total;
  }

  /// Resolves a [selection] against current tasks/slots, falling back to
  /// [HomeDonutSelection.initial] if a selected task or slot no longer exists.
  HomeDonutSelection normalizeSelection(HomeDonutSelection selection) {
    return switch (selection) {
      HomeDonutSummarySelection() => selection,
      HomeDonutTaskSelection(:final task) => () {
        for (final current in timedTasks) {
          if (current.id == task.id) {
            return HomeDonutTaskSelection(current);
          }
        }
        return HomeDonutSelection.initial;
      }(),
      HomeDonutFreeSlotSelection(:final slot) =>
        freeSlots.contains(slot) ? selection : HomeDonutSelection.initial,
    };
  }

  /// Computes the donut centre display data for [selection].
  HomeDonutCenterData donutCenterData(HomeDonutSelection selection) {
    final active = normalizeSelection(selection);
    return switch (active) {
      HomeDonutSummarySelection(mode: HomeDonutMode.planned) =>
        HomeDonutCenterData(
          title: 'Planned',
          accent: HomeDonutAccent.planned,
          durationMin: budget.plannedMin,
          subtitle: formatTaskCount(budget.taskCount),
          unplacedLabel: budget.untimedMin > 0
              ? '${formatDurationLower(budget.untimedMin)} unplaced'
              : null,
        ),
      HomeDonutSummarySelection(mode: HomeDonutMode.available) =>
        HomeDonutCenterData(
          title: 'Available',
          accent: HomeDonutAccent.available,
          durationMin: budget.availableMin,
          subtitle: '$activeDumpTaskCount in Task Dump',
          isSubtitleEmphasized: true,
        ),
      HomeDonutSummarySelection(mode: HomeDonutMode.fixed) =>
        HomeDonutCenterData(
          title: 'Fixed',
          accent: HomeDonutAccent.fixed,
          durationMin: budget.fixedMin,
          subtitle: formatTaskCount(fixedTaskCount),
        ),
      HomeDonutSummarySelection(mode: HomeDonutMode.flexible) =>
        HomeDonutCenterData(
          title: 'Flexible',
          accent: HomeDonutAccent.flexible,
          durationMin: budget.flexibleMin,
          subtitle: formatTaskCount(flexibleTaskCount),
        ),
      HomeDonutTaskSelection(:final task) => () {
        final label = task.label;
        // PRODUCT-QUESTION: When tapping an unlabeled task arc on the Home
        // donut, show the task's title and duration (simplest default) vs
        // grouping all unlabeled tasks under "No label".
        final title = label?.name ?? task.title;
        final totalMin = label != null
            ? totalMinutesForLabel(label.id)
            : task.durationMin;
        return HomeDonutCenterData(
          title: title,
          accent: HomeDonutAccent.label,
          labelColourKey: label?.colourKey,
          durationMin: totalMin,
          subtitle: formatTaskTimeRange(task) ?? '',
        );
      }(),
      HomeDonutFreeSlotSelection(:final slot) => HomeDonutCenterData(
        title: 'Available',
        accent: HomeDonutAccent.available,
        durationMin: slot.durationMin,
        subtitle: formatTimeRange(slot.startMinute, slot.endMinute),
      ),
    };
  }

  /// Resolves a tap at [minuteOfDay] (`0 <= minuteOfDay < 1440`) on the donut
  /// ring to a task arc or free slot selection, checking top-painted segments
  /// first. Returns `null` if the tapped minute falls only on a faded
  /// `countsTomorrow` segment.
  HomeDonutSelection? hitTestRingMinute(double minuteOfDay) {
    final normalized = minuteOfDay % minutesPerDay;
    for (var i = timelineSegments.length - 1; i >= 0; i--) {
      final segment = timelineSegments[i];
      if (segment.isCountsTomorrow) continue;
      if (normalized >= segment.startMinute && normalized < segment.endMinute) {
        return HomeDonutTaskSelection(segment.task);
      }
    }
    for (final slot in freeSlots) {
      if (normalized >= slot.startMinute && normalized < slot.endMinute) {
        return HomeDonutFreeSlotSelection(slot);
      }
    }
    return null;
  }

  /// Whether [segment] should be visually emphasized for [selection].
  bool isSegmentHighlighted(
    HomeTimelineSegment segment,
    HomeDonutSelection selection,
  ) {
    if (segment.isCountsTomorrow) return false;
    final active = normalizeSelection(selection);
    return switch (active) {
      HomeDonutSummarySelection(mode: HomeDonutMode.planned) => true,
      HomeDonutSummarySelection(mode: HomeDonutMode.available) => false,
      HomeDonutSummarySelection(mode: HomeDonutMode.fixed) =>
        segment.kind == TaskKind.fixed,
      HomeDonutSummarySelection(mode: HomeDonutMode.flexible) =>
        segment.kind == TaskKind.flexible,
      HomeDonutTaskSelection(:final task) =>
        task.label != null
            ? segment.task.label?.id == task.label?.id
            : segment.task.id == task.id,
      HomeDonutFreeSlotSelection() => false,
    };
  }
}
