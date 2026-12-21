@Tags(['golden'])
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';
import 'package:planb/features/todo/presentation/todo_screen.dart';

const _titles = <String>[
  'Pay electricity bill',
  'Reply to Arjun',
  'Book dentist',
  'Buy milk',
];

const _whens = <TodoWhenSlot?>[
  TodoWhenSlot.morning,
  null,
  TodoWhenSlot.afternoon,
  TodoWhenSlot.evening,
];

void main() {
  final today = DateTime.utc(2026, 12, 15);
  final yesterday = DateTime.utc(2026, 12, 14);
  final clock = FakeClock(DateTime.utc(2026, 12, 15, 10, 30));
  final ts = DateTime.utc(2026, 12, 13, 8);

  final profile = ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: today,
    updatedAt: today,
  );

  /// Four todos today with [done] ticked, plus one overdue todo that never
  /// counts toward the bar.
  List<TodoModel> todosWithDone(int done) => [
    for (var i = 0; i < _titles.length; i++)
      TodoModel(
        id: 't-$i',
        userId: 'user-1',
        title: _titles[i],
        date: today,
        sortOrder: i,
        whenSlot: _whens[i],
        doneAt: i < done ? DateTime.utc(2026, 12, 15, 9) : null,
        createdAt: ts,
        updatedAt: ts,
      ),
    TodoModel(
      id: 'o-1',
      userId: 'user-1',
      title: 'Return library book',
      date: yesterday,
      createdAt: ts,
      updatedAt: ts,
    ),
  ];

  Future<void> pumpTodo(
    WidgetTester tester, {
    required Brightness brightness,
    required List<TodoModel> todos,
    String? initialInputText,
    bool initialInputFocused = false,
  }) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(profile),
          ),
          todoStreamProvider.overrideWith(
            (ref) => Stream<List<TodoModel>>.value(todos),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(brightness),
          home: Scaffold(
            body: TodoScreen(
              initialInputText: initialInputText,
              initialInputFocused: initialInputFocused,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }

  const stages = <String, int>{
    'just_started': 1,
    'halfway': 2,
    'one_left': 3,
    'all_done': 4,
  };

  for (final brightness in const [Brightness.light, Brightness.dark]) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    for (final entry in stages.entries) {
      testWidgets('golden Todo progress ${entry.key} ($mode)', (tester) async {
        await pumpTodo(
          tester,
          brightness: brightness,
          todos: todosWithDone(entry.value),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('p13a/todo_progress_${entry.key}_$mode.png'),
        );
      });
    }

    testWidgets('golden Todo input with when chips ($mode)', (tester) async {
      await pumpTodo(
        tester,
        brightness: brightness,
        todos: todosWithDone(2),
        initialInputText: 'Call the bank',
        initialInputFocused: true,
      );
      await tester.tap(find.byKey(const Key('todo_when_chip_afternoon')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('p13a/todo_input_when_chips_$mode.png'),
      );
    });
  }
}
