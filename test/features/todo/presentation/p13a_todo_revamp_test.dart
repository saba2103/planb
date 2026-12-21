import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_screen.dart';

class _SeqIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

/// Minimal in-memory [TodoRepository] for widget tests.
class _FakeTodoRepository extends TodoRepository {
  _FakeTodoRepository({required super.clock, required super.idGenerator})
    : super(database: null);

  final List<TodoModel> _items = <TodoModel>[];
  final StreamController<List<TodoModel>> _controller =
      StreamController<List<TodoModel>>.broadcast();

  List<TodoModel> get items => List.unmodifiable(_items);

  void dispose() => unawaited(_controller.close());

  void _emit() => _controller.add(List.unmodifiable(_items));

  int _indexOf(String id) => _items.indexWhere((t) => t.id == id);

  @override
  Stream<List<TodoModel>> watchTodos({bool includeDeleted = false}) async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<TodoModel> createTodo({
    required String userId,
    required String title,
    required DateTime date,
    int sortOrder = 0,
    TodoWhenSlot? whenSlot,
  }) async {
    final now = this.clock.nowUtc();
    final created = TodoModel(
      id: this.idGenerator.nextId(),
      userId: userId,
      title: title.trim(),
      date: dateOnly(date),
      sortOrder: sortOrder,
      whenSlot: whenSlot,
      createdAt: now,
      updatedAt: now,
    );
    _items.add(created);
    _emit();
    return created;
  }

  @override
  Future<void> toggleTodoDone(String id, {required bool isDone}) async {
    final i = _indexOf(id);
    _items[i] = _items[i].copyWith(doneAt: isDone ? this.clock.nowUtc() : null);
    _emit();
  }

  @override
  Future<void> updateTodoTitle(String id, String title) async {
    final i = _indexOf(id);
    _items[i] = _items[i].copyWith(title: title);
    _emit();
  }

  @override
  Future<void> updateTodoWhenSlot(String id, TodoWhenSlot? whenSlot) async {
    final i = _indexOf(id);
    _items[i] = _items[i].copyWith(whenSlot: whenSlot);
    _emit();
  }
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  final today = DateTime.utc(2026, 12, 15);
  final tomorrow = DateTime.utc(2026, 12, 16);
  final yesterday = DateTime.utc(2026, 12, 14);

  final profile = ProfileModel(
    id: userId,
    userId: userId,
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: today,
    updatedAt: today,
  );

  late FakeClock clock;
  late _FakeTodoRepository repo;
  late ProviderContainer container;

  Future<void> pumpScreen(WidgetTester tester, DateTime now) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    clock = FakeClock(now);
    final ids = _SeqIds();
    repo = _FakeTodoRepository(clock: clock, idGenerator: ids);
    addTearDown(repo.dispose);
    container = ProviderContainer(
      overrides: [
        todoRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
        planBAnalyticsProvider.overrideWithValue(RecordingPlanBAnalytics()),
        homeLiveTickerEnabledProvider.overrideWithValue(false),
        currentProfileProvider.overrideWith(
          (ref) => Stream<ProfileModel?>.value(profile),
        ),
      ],
    );
    addTearDown(container.dispose);
  }

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildPlanBThemeData(Brightness.light),
          home: const Scaffold(body: TodoScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
  }

  String headline(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const Key('todo_progress_headline')))
      .data!;

  testWidgets('progress counts only today and rolls over at midnight', (
    tester,
  ) async {
    await pumpScreen(tester, DateTime.utc(2026, 12, 15, 23, 59));
    final a = await repo.createTodo(userId: userId, title: 'A', date: today);
    await repo.createTodo(userId: userId, title: 'B', date: today);
    await repo.createTodo(userId: userId, title: 'C', date: tomorrow);
    await repo.createTodo(userId: userId, title: 'Old', date: yesterday);
    await repo.toggleTodoDone(a.id, isDone: true);
    await mount(tester);

    // Before midnight: overdue "Old" and tomorrow's "C" are not counted.
    expect(headline(tester), '1 of 2 done');
    expect(find.text('· 1 to go today'), findsOneWidget);
    expect(find.text('One left. You’re nearly there.'), findsOneWidget);

    // Cross midnight: Wed 16 Dec now only counts "C"; Tue's are overdue.
    clock.advance(const Duration(minutes: 2));
    container.read(homeClockProvider.notifier).syncWithClock();
    await tester.pump(const Duration(milliseconds: 80));
    expect(headline(tester), '0 of 1 done');

    // Tick it: all done.
    await repo.toggleTodoDone(repo.items[2].id, isDone: true);
    await tester.pump(const Duration(milliseconds: 80));
    expect(headline(tester), '1 of 1 done');
    expect(find.text('· all done today'), findsOneWidget);
  });

  testWidgets('no progress card when today has no todos', (tester) async {
    await pumpScreen(tester, DateTime.utc(2026, 12, 15, 10));
    await repo.createTodo(userId: userId, title: 'Old', date: yesterday);
    await mount(tester);
    expect(find.byKey(const Key('todo_progress_card')), findsNothing);
  });

  testWidgets('rows sort by when and show a when tag', (tester) async {
    await pumpScreen(tester, DateTime.utc(2026, 12, 15, 10));
    await repo.createTodo(userId: userId, title: 'No when', date: today);
    await repo.createTodo(
      userId: userId,
      title: 'Evening one',
      date: today,
      sortOrder: 1,
      whenSlot: TodoWhenSlot.evening,
    );
    final morning = await repo.createTodo(
      userId: userId,
      title: 'Morning one',
      date: today,
      sortOrder: 2,
      whenSlot: TodoWhenSlot.morning,
    );
    await mount(tester);

    final yMorning = tester.getTopLeft(find.text('Morning one')).dy;
    final yEvening = tester.getTopLeft(find.text('Evening one')).dy;
    final yNone = tester.getTopLeft(find.text('No when')).dy;
    expect(yMorning, lessThan(yEvening));
    expect(yEvening, lessThan(yNone));
    expect(find.byKey(Key('todo_when_tag_${morning.id}')), findsOneWidget);
  });

  testWidgets('adding with a when chip stores when_slot and resets chips', (
    tester,
  ) async {
    await pumpScreen(tester, DateTime.utc(2026, 12, 15, 10));
    await mount(tester);
    expect(find.text('When will you do it?', findRichText: true), findsNothing);

    await tester.enterText(find.byKey(const Key('todo_input_field')), 'Call');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('todo_when_chips_band')), findsOneWidget);
    await tester.tap(find.byKey(const Key('todo_when_chip_afternoon')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('todo_add_button')));
    await tester.pump(const Duration(milliseconds: 80));

    expect(repo.items.single.whenSlot, TodoWhenSlot.afternoon);
    expect(
      find.byKey(Key('todo_when_tag_${repo.items.single.id}')),
      findsOneWidget,
    );
  });

  testWidgets('editing a todo can change and clear its when', (tester) async {
    await pumpScreen(tester, DateTime.utc(2026, 12, 15, 10));
    final todo = await repo.createTodo(
      userId: userId,
      title: 'Pay rent',
      date: today,
      whenSlot: TodoWhenSlot.morning,
    );
    await mount(tester);

    Future<void> openEdit() async {
      await tester.tap(find.byKey(Key('todo_menu_${todo.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Edit'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await openEdit();
    await tester.tap(
      find.descendant(
        of: find.byKey(Key('todo_edit_when_${todo.id}')),
        matching: find.byKey(const Key('todo_when_chip_evening')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(Key('todo_edit_save_${todo.id}')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(repo.items.single.whenSlot, TodoWhenSlot.evening);
    expect(repo.items.single.title, 'Pay rent');

    // Tapping the selected chip again clears the when.
    await openEdit();
    await tester.tap(
      find.descendant(
        of: find.byKey(Key('todo_edit_when_${todo.id}')),
        matching: find.byKey(const Key('todo_when_chip_evening')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(Key('todo_edit_save_${todo.id}')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(repo.items.single.whenSlot, isNull);
  });
}
