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
import 'package:planb/features/todo/presentation/todo_providers.dart';
import 'package:planb/features/todo/presentation/todo_screen.dart';

TodoModel _todo({
  required String id,
  required String title,
  required DateTime date,
  DateTime? doneAt,
  int sortOrder = 0,
}) {
  final ts = DateTime.utc(2026, 12, 13, 8);
  return TodoModel(
    id: id,
    userId: 'user-1',
    title: title,
    date: date,
    doneAt: doneAt,
    sortOrder: sortOrder,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  final today = DateTime.utc(2026, 12, 15); // Tue, 15 Dec 2026
  final tomorrow = DateTime.utc(2026, 12, 16); // Wed, 16 Dec 2026
  final overdueDay = DateTime.utc(2026, 12, 8); // Tue, 8 Dec 2026
  final goldenClock = FakeClock(DateTime.utc(2026, 12, 15, 10, 30));

  final sampleProfile = ProfileModel(
    id: 'user-1',
    userId: 'user-1',
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: today,
    updatedAt: today,
  );

  final normalTodos = <TodoModel>[
    _todo(id: 't-1', title: 'Clear all the documents', date: tomorrow),
    _todo(
      id: 't-2',
      title: 'Prepare sprint demo notes',
      date: tomorrow,
      sortOrder: 1,
    ),
    _todo(id: 't-3', title: 'Review design tokens', date: today),
    _todo(
      id: 't-4',
      title: 'Buy fresh coffee beans',
      date: today,
      sortOrder: 1,
    ),
    _todo(
      id: 't-5',
      title: 'Water balcony plants',
      date: today,
      doneAt: DateTime.utc(2026, 12, 15, 8),
      sortOrder: 2,
    ),
    _todo(
      id: 't-6',
      title: 'Reply to Sarah',
      date: today,
      doneAt: DateTime.utc(2026, 12, 15, 9),
      sortOrder: 3,
    ),
  ];

  final overdueTodos = <TodoModel>[
    _todo(id: 't-3', title: 'Review design tokens', date: today),
    _todo(
      id: 't-5',
      title: 'Water balcony plants',
      date: today,
      doneAt: DateTime.utc(2026, 12, 15, 8),
      sortOrder: 1,
    ),
    _todo(id: 'o-1', title: 'Renew passport form', date: overdueDay),
    _todo(
      id: 'o-2',
      title: 'Send invoice to client',
      date: overdueDay,
      sortOrder: 1,
    ),
    _todo(
      id: 'o-3',
      title: 'Pick up dry cleaning',
      date: overdueDay,
      sortOrder: 2,
    ),
  ];

  final longListForCollapsed = <TodoModel>[
    for (var i = 1; i <= 10; i++)
      _todo(
        id: 'c-$i',
        title: 'Checklist task $i',
        date: today,
        doneAt: i > 6 ? DateTime.utc(2026, 12, 15, 9) : null,
        sortOrder: i,
      ),
    _todo(id: 'c-old-1', title: 'Renew passport form', date: overdueDay),
  ];

  Future<void> pumpTodoGolden(
    WidgetTester tester, {
    required Brightness brightness,
    required List<TodoModel> todos,
    required String goldenName,
    double initialScrollOffset = 0,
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
          clockProvider.overrideWithValue(goldenClock),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(sampleProfile),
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
              initialScrollOffset: initialScrollOffset,
              initialInputText: initialInputText,
              initialInputFocused: initialInputFocused,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('p07a/$goldenName.png'),
    );
  }

  for (final brightness in const [Brightness.light, Brightness.dark]) {
    final mode = brightness == Brightness.dark ? 'dark' : 'light';

    testWidgets('golden Todo normal ($mode)', (tester) async {
      await pumpTodoGolden(
        tester,
        brightness: brightness,
        todos: normalTodos,
        goldenName: 'todo_normal_$mode',
      );
    });

    testWidgets('golden Todo empty ($mode)', (tester) async {
      await pumpTodoGolden(
        tester,
        brightness: brightness,
        todos: const <TodoModel>[],
        goldenName: 'todo_empty_$mode',
      );
    });

    testWidgets('golden Todo overdue ($mode)', (tester) async {
      await pumpTodoGolden(
        tester,
        brightness: brightness,
        todos: overdueTodos,
        goldenName: 'todo_overdue_$mode',
      );
    });

    testWidgets('golden Todo input open ($mode)', (tester) async {
      await pumpTodoGolden(
        tester,
        brightness: brightness,
        todos: normalTodos,
        goldenName: 'todo_input_open_$mode',
        initialInputText: 'Meet the tech founder',
        initialInputFocused: true,
      );
    });

    testWidgets('golden Todo collapsed header ($mode)', (tester) async {
      await pumpTodoGolden(
        tester,
        brightness: brightness,
        todos: longListForCollapsed,
        goldenName: 'todo_collapsed_header_$mode',
        initialScrollOffset: 220,
      );
    });
  }
}
