@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/task_dump/data/dump_prompt_store.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
import 'package:planb/features/task_dump/presentation/dump_review_screen.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/task_dump_screen.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const _userId = '11111111-1111-4111-8111-111111111111';
final _today = DateTime.utc(2026, 12, 15);
final _ts = DateTime.utc(2026, 12, 10, 9);

final _profile = ProfileModel(
  id: _userId,
  userId: _userId,
  displayName: 'Saba',
  onboardingDone: true,
  createdAt: _ts,
  updatedAt: _ts,
);

DayTask _task(String id, String title, DateTime date, int start, int dur) =>
    DayTask(
      id: id,
      title: title,
      kind: TaskKind.fixed,
      date: date,
      startMinute: start,
      durationMin: dur,
    );

final List<DayTask> _tasks = [
  _task('gym-old', 'Gym', DateTime.utc(2026, 12, 10), 7 * 60, 60),
  _task('read-old', 'Read the design brief', DateTime.utc(2026, 12, 11), 0, 30),
  _task('work', 'Work', _today, 9 * 60, 6 * 60),
  _task('dinner', 'Dinner', _today, 20 * 60 + 30, 60),
  _task('sleep', 'Sleep', DateTime.utc(2026, 12, 16), -60, 480),
];

DumpTaskModel _dump(
  String id,
  String title,
  int order, {
  DateTime? due,
  DumpWhenSlot? when,
}) => DumpTaskModel(
  id: id,
  userId: _userId,
  title: title,
  sortOrder: order,
  dueDate: due,
  whenSlot: when,
  createdAt: _ts,
  updatedAt: _ts,
);

final List<DumpTaskModel> _dumps = [
  _dump('taxes', 'File the tax return', 0, due: DateTime.utc(2026, 12, 14)),
  _dump('call', 'Call mom', 1),
  _dump('gym', 'Gym', 2, when: DumpWhenSlot.evening),
  _dump(
    'read',
    'Read the design brief',
    3,
    due: DateTime.utc(2026, 12, 18),
    when: DumpWhenSlot.afternoon,
  ),
];

Widget _frame({
  required Brightness brightness,
  required DateTime now,
  required Widget child,
}) {
  return ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(FixedClock(now)),
      homeLiveTickerEnabledProvider.overrideWithValue(false),
      voiceAvailableProvider.overrideWithValue(true),
      currentProfileProvider.overrideWith(
        (ref) => Stream<ProfileModel?>.value(_profile),
      ),
      dumpListSnapshotProvider.overrideWith(
        (ref) => Stream<DumpListSnapshot>.value(
          DumpListSnapshot.fromModels(dumpTasks: _dumps),
        ),
      ),
      dumpPromptStoreProvider.overrideWithValue(InMemoryDumpPromptStore()),
      dumpReviewTasksProvider.overrideWith(
        (ref) => Stream<List<DayTask>>.value(_tasks),
      ),
      dumpReviewCheckinsProvider.overrideWith(
        (ref) => Stream<List<TaskCheckinModel>>.value(const []),
      ),
      homeDayTasksProvider.overrideWith(
        (ref) => Stream<List<DayTask>>.value(_tasks),
      ),
      isWebPlatformProvider.overrideWithValue(false),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPlanBThemeData(brightness),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  for (final brightness in const [Brightness.light, Brightness.dark]) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    Future<void> setUpView(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    testWidgets('golden review card ($mode)', (tester) async {
      await setUpView(tester);
      await tester.pumpWidget(
        _frame(
          brightness: brightness,
          now: DateTime.utc(2026, 12, 15, 14),
          child: const TaskDumpScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p13b/review_card_$mode.png'),
      );
    });

    testWidgets('golden review step ($mode)', (tester) async {
      await setUpView(tester);
      await tester.pumpWidget(
        _frame(
          brightness: brightness,
          now: DateTime.utc(2026, 12, 15, 14),
          child: const DumpReviewScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p13b/review_step_$mode.png'),
      );
    });

    testWidgets('golden capture with when + by when ($mode)', (tester) async {
      await setUpView(tester);
      await tester.pumpWidget(
        _frame(
          brightness: brightness,
          now: DateTime.utc(2026, 12, 15, 14),
          child: const TaskDumpScreen(
            initialInputText: 'Book flights home',
            initialInputFocused: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(const Key('dump_when_chip_evening')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_by_when_this_week')));
      // Let the chip colour transitions finish.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p13b/capture_when_by_when_$mode.png'),
      );
    });

    testWidgets('golden evening dump ($mode)', (tester) async {
      await setUpView(tester);
      await tester.pumpWidget(
        _frame(
          brightness: brightness,
          now: DateTime.utc(2026, 12, 15, 22, 35),
          child: const TaskDumpScreen(fromEveningNotification: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p13b/evening_dump_$mode.png'),
      );
    });
  }
}
