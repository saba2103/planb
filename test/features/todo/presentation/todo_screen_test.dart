import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_providers.dart';
import 'package:planb/features/calendar/presentation/calendar_screen.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/home/presentation/home_screen.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:planb/features/todo/presentation/todo_providers.dart';
import 'package:planb/features/todo/presentation/todo_screen.dart';
import 'package:powersync/native.dart';
import 'package:powersync/powersync.dart';
import 'package:sqlite_async/sqlite_async.dart';

class _SeqIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

/// Deterministic in-memory [TodoRepository] for `FakeAsync` widget tests.
/// Real PowerSync SQLite persistence and `ps_crud` queueing are verified in
/// `test/features/todo/data/todo_repository_crud_test.dart`.
class _FakeTodoRepository extends TodoRepository {
  _FakeTodoRepository({
    required super.clock,
    required super.idGenerator,
    List<TodoModel> initial = const <TodoModel>[],
  }) : _items = List<TodoModel>.from(initial),
       super(database: null);

  final List<TodoModel> _items;
  final StreamController<List<TodoModel>> _controller =
      StreamController<List<TodoModel>>.broadcast();

  void dispose() {
    unawaited(_controller.close());
  }

  List<TodoModel> _activeSnapshot() {
    final active = _items.where((t) => !t.isDeleted).toList()
      ..sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        return a.createdAt.compareTo(b.createdAt);
      });
    return List<TodoModel>.unmodifiable(active);
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_activeSnapshot());
    }
  }

  @override
  Stream<List<TodoModel>> watchTodos({bool includeDeleted = false}) async* {
    yield _activeSnapshot();
    yield* _controller.stream;
  }

  @override
  Future<TodoModel?> getTodo(String id) async {
    for (final item in _items) {
      if (item.id == id && !item.isDeleted) return item;
    }
    return null;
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
    final idx = _items.indexWhere((t) => t.id == id && !t.isDeleted);
    if (idx < 0) return;
    final now = this.clock.nowUtc();
    _items[idx] = _items[idx].copyWith(
      doneAt: isDone ? now : null,
      updatedAt: now,
    );
    _emit();
  }

  @override
  Future<void> updateTodoTitle(String id, String title) async {
    final idx = _items.indexWhere((t) => t.id == id && !t.isDeleted);
    if (idx < 0) return;
    _items[idx] = _items[idx].copyWith(
      title: title.trim(),
      updatedAt: this.clock.nowUtc(),
    );
    _emit();
  }

  @override
  Future<void> moveTodoToDate(String id, DateTime targetDate) async {
    final idx = _items.indexWhere((t) => t.id == id && !t.isDeleted);
    if (idx < 0) return;
    final normalized = dateOnly(targetDate);
    var maxOrder = -1;
    for (final item in _items) {
      if (!item.isDeleted &&
          isSameCalendarDate(item.date, normalized) &&
          item.sortOrder > maxOrder) {
        maxOrder = item.sortOrder;
      }
    }
    _items[idx] = _items[idx].copyWith(
      date: normalized,
      sortOrder: maxOrder + 1,
      updatedAt: this.clock.nowUtc(),
    );
    _emit();
  }

  @override
  Future<void> softDeleteTodo(String id) async {
    final idx = _items.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final now = this.clock.nowUtc();
    _items[idx] = _items[idx].copyWith(deletedAt: now, updatedAt: now);
    _emit();
  }

  @override
  Future<void> restoreTodo(String id) async {
    final idx = _items.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    _items[idx] = _items[idx].copyWith(
      deletedAt: null,
      updatedAt: this.clock.nowUtc(),
    );
    _emit();
  }
}

Future<PowerSyncDatabase> _openInMemoryDb() async {
  final factory = NativePowerSyncOpenFactory(path: ':memory:');
  final raw = factory.openNativeConnection(
    const SqliteOpenOptions(primaryConnection: true, readOnly: false),
  );
  final db = PowerSyncDatabase.withDatabase(
    schema: planBPowerSyncSchema,
    database: SqliteDatabase.singleConnection(
      SqliteConnection.synchronousWrapper(raw),
    ),
  );
  await db.initialize();
  return db;
}

Widget _wrapApp(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildPlanBThemeData(brightness),
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: inner!,
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  final anchorDay = DateTime.utc(2026, 12, 15); // Tue, 15 Dec 2026
  final yesterday = DateTime.utc(2026, 12, 14); // Mon, 14 Dec 2026
  final twoDaysAgo = DateTime.utc(2026, 12, 13); // Sun, 13 Dec 2026

  final sampleProfile = ProfileModel(
    id: userId,
    userId: userId,
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: anchorDay,
    updatedAt: anchorDay,
  );

  group('TodoScreen', () {
    testWidgets(
      'empty state renders copy, focuses input on Add a Todo, and shows footer',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 12, 15, 9));
        final repo = _FakeTodoRepository(clock: clock, idGenerator: _SeqIds());
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              todoRepositoryProvider.overrideWithValue(repo),
              clockProvider.overrideWithValue(clock),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TodoScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('All Your Simple Todos In One Place'), findsOneWidget);
        expect(
          find.text('Quick checklists to lighten your day!'),
          findsOneWidget,
        );
        expect(find.text('Nothing logged yet'), findsOneWidget);
        expect(find.text('Add a Todo'), findsOneWidget);
        expect(find.text('Sometimes,\nsimple wins.'), findsOneWidget);

        // Tap "Add a Todo" focuses the bottom input field.
        await tester.tap(find.text('Add a Todo'));
        await tester.pump(const Duration(milliseconds: 50));

        final field = tester.widget<TextField>(
          find.byKey(const Key('todo_input_field')),
        );
        expect(field.focusNode?.hasFocus, isTrue);
      },
    );

    testWidgets('error state renders calm message and Retry action', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            clockProvider.overrideWithValue(
              FakeClock(DateTime.utc(2026, 12, 15, 9)),
            ),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            todoStreamProvider.overrideWith(
              (ref) => Stream<List<TodoModel>>.error(Exception('disk err')),
            ),
          ],
          child: _wrapApp(const TodoScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text("Couldn't load your todos"), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets(
      'full flow: add Today & Tomorrow (Enter), tick/untick, inline edit, '
      'delete + Undo, collapse, privacy-safe analytics',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 12, 15, 10));
        final ids = _SeqIds();
        final analytics = RecordingPlanBAnalytics();
        final todoRepo = _FakeTodoRepository(clock: clock, idGenerator: ids);
        addTearDown(todoRepo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              todoRepositoryProvider.overrideWithValue(todoRepo),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              planBAnalyticsProvider.overrideWithValue(analytics),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TodoScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // 1. Add a todo for Today via Add button.
        await tester.enterText(
          find.byKey(const Key('todo_input_field')),
          'Buy coffee beans',
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const Key('todo_add_button')));
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Today · Tue, 15 Dec'), findsOneWidget);
        expect(find.text('Buy coffee beans'), findsOneWidget);

        // 2. Switch to Tomorrow chip and add via Enter (keyboard submit).
        await tester.tap(find.byKey(const Key('todo_chip_tomorrow')));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.enterText(
          find.byKey(const Key('todo_input_field')),
          'Pack passport',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Tomorrow · Wed, 16 Dec'), findsOneWidget);
        expect(find.text('Pack passport'), findsOneWidget);

        // 3. Tick and untick Today's todo -> verifies done_at set then cleared.
        final storedTodos = await todoRepo.watchTodos().first;
        final coffee = storedTodos.firstWhere(
          (t) => t.title == 'Buy coffee beans',
        );
        await tester.tap(find.byKey(Key('todo_checkbox_${coffee.id}')));
        await tester.pump(const Duration(milliseconds: 80));
        expect((await todoRepo.getTodo(coffee.id))?.doneAt, isNotNull);

        await tester.tap(find.byKey(Key('todo_checkbox_${coffee.id}')));
        await tester.pump(const Duration(milliseconds: 80));
        expect((await todoRepo.getTodo(coffee.id))?.doneAt, isNull);

        // 4. Inline edit via ⋮ menu -> Edit.
        await tester.tap(find.byKey(Key('todo_menu_${coffee.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('Edit'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byKey(Key('todo_edit_field_${coffee.id}')), findsOneWidget);
        await tester.enterText(
          find.byKey(Key('todo_edit_field_${coffee.id}')),
          'Buy espresso beans',
        );
        await tester.tap(find.byKey(Key('todo_edit_save_${coffee.id}')));
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Buy espresso beans'), findsOneWidget);
        expect(find.text('Buy coffee beans'), findsNothing);

        // 5. Collapse and re-expand Today's date group.
        await tester.tap(find.byKey(const Key('todo_date_header_2026-12-15')));
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.text('Buy espresso beans'), findsNothing);

        await tester.tap(find.byKey(const Key('todo_date_header_2026-12-15')));
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.text('Buy espresso beans'), findsOneWidget);

        // 6. Delete via ⋮ menu -> Undo restores todo.
        await tester.tap(find.byKey(Key('todo_menu_${coffee.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('Delete'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Buy espresso beans'), findsNothing);
        expect(find.text('Todo deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text('Buy espresso beans'), findsOneWidget);

        // 7. Privacy check: analytics NEVER include any todo titles.
        expect(analytics.events, isNotEmpty);
        for (final ev in analytics.events) {
          final serialized = ev.properties.toString();
          expect(serialized, isNot(contains('coffee')));
          expect(serialized, isNot(contains('espresso')));
          expect(serialized, isNot(contains('passport')));
        }
      },
    );

    testWidgets(
      'overdue count and indicators update accurately across midnight '
      'with a fake clock',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 23:59 on Tue, 15 Dec 2026 — one minute before midnight!
        final fakeClock = FakeClock(DateTime.utc(2026, 12, 15, 23, 59));
        final ids = _SeqIds();
        final todoRepo = _FakeTodoRepository(
          clock: fakeClock,
          idGenerator: ids,
        );
        addTearDown(todoRepo.dispose);

        final openToday = await todoRepo.createTodo(
          userId: userId,
          title: 'Submit tax form',
          date: anchorDay,
        );
        final doneToday = await todoRepo.createTodo(
          userId: userId,
          title: 'Take vitamins',
          date: anchorDay,
        );
        await todoRepo.toggleTodoDone(doneToday.id, isDone: true);

        final alreadyOverdue = await todoRepo.createTodo(
          userId: userId,
          title: 'Renew passport',
          date: yesterday,
        );

        final container = ProviderContainer(
          overrides: [
            todoRepositoryProvider.overrideWithValue(todoRepo),
            clockProvider.overrideWithValue(fakeClock),
            idGeneratorProvider.overrideWithValue(ids),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(sampleProfile),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: _wrapApp(const TodoScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));

        // Before midnight: only yesterday's unticked item is overdue.
        expect(find.text('1 overdue'), findsOneWidget);
        expect(find.text('Today · Tue, 15 Dec'), findsOneWidget);
        expect(find.text('Mon, 14 Dec · Overdue'), findsOneWidget);
        expect(
          find.byKey(Key('todo_overdue_indicator_${alreadyOverdue.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('todo_overdue_indicator_${openToday.id}')),
          findsNothing,
        );

        // Advance fake clock 2 minutes across midnight -> Wed, 16 Dec 00:01!
        fakeClock.advance(const Duration(minutes: 2));
        container.read(homeClockProvider.notifier).syncWithClock();
        await tester.pump(const Duration(milliseconds: 80));

        // After midnight: Tue 15 Dec unticked todo is now overdue (2 total),
        // while the ticked todo stays non-overdue.
        expect(find.text('2 overdue'), findsOneWidget);
        expect(find.text('Tue, 15 Dec · Overdue'), findsOneWidget);
        expect(
          find.byKey(Key('todo_overdue_indicator_${openToday.id}')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('todo_overdue_indicator_${doneToday.id}')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'overdue banner scrolls to and expands oldest overdue group and '
      'header collapses on scroll',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 12, 15, 11));
        final ids = _SeqIds();
        final todoRepo = _FakeTodoRepository(clock: clock, idGenerator: ids);
        addTearDown(todoRepo.dispose);

        // Enough newer overdue items to push the oldest group off-screen.
        for (var i = 1; i <= 10; i++) {
          await todoRepo.createTodo(
            userId: userId,
            title: 'Yesterday overdue item $i',
            date: yesterday,
          );
        }
        await todoRepo.createTodo(
          userId: userId,
          title: 'Today item',
          date: anchorDay,
        );
        await todoRepo.createTodo(
          userId: userId,
          title: 'Oldest overdue item',
          date: twoDaysAgo,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              todoRepositoryProvider.overrideWithValue(todoRepo),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TodoScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('11 overdue'), findsOneWidget);
        expect(find.text('from Sun, 13 Dec'), findsOneWidget);

        // Overdue groups are pinned above Today (Q13).
        double topOf(String text) => tester.getTopLeft(find.text(text)).dy;
        final oldestBefore = topOf('Sun, 13 Dec · Overdue');
        expect(topOf('Mon, 14 Dec · Overdue'), lessThan(oldestBefore));
        expect(oldestBefore, lessThan(topOf('Today · Tue, 15 Dec')));
        expect(oldestBefore, greaterThan(850)); // off-screen

        // Tap the overdue banner -> scrolls down to Sun, 13 Dec · Overdue.
        await tester.tap(find.byKey(const Key('todo_overdue_banner')));
        await tester.pump(); // starts the 280 ms scroll
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 200));

        // Scrolled past hero -> header collapsed, compact pill in top bar, and
        // oldest overdue item is now visible.
        expect(
          find.byKey(const Key('todo_header_overdue_pill')),
          findsOneWidget,
        );
        expect(find.text('Oldest overdue item').hitTestable(), findsOneWidget);
      },
    );

    testWidgets('dragging a todo onto another date group updates its date', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = FakeClock(DateTime.utc(2026, 12, 15, 11));
      final ids = _SeqIds();
      final todoRepo = _FakeTodoRepository(clock: clock, idGenerator: ids);
      addTearDown(todoRepo.dispose);

      await todoRepo.createTodo(
        userId: userId,
        title: 'Today anchor',
        date: anchorDay,
      );
      final overdueTodo = await todoRepo.createTodo(
        userId: userId,
        title: 'Move me to today',
        date: yesterday,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            todoRepositoryProvider.overrideWithValue(todoRepo),
            clockProvider.overrideWithValue(clock),
            idGeneratorProvider.overrideWithValue(ids),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(sampleProfile),
            ),
          ],
          child: _wrapApp(const TodoScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.text('1 overdue'), findsOneWidget);

      // Perform a long-press drag from the overdue todo to Today's header.
      final dragStart = tester.getCenter(find.text('Move me to today'));
      final dropTarget = tester.getCenter(find.text('Today · Tue, 15 Dec'));
      final gesture = await tester.startGesture(dragStart);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 80));
      await gesture.moveTo(dropTarget);
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 120));

      final updated = await todoRepo.getTodo(overdueTodo.id);
      expect(updated?.date, anchorDay);
      // No longer overdue!
      expect(find.byKey(const Key('todo_overdue_banner')), findsNothing);
    });

    testWidgets(
      'renders cleanly at 200% text scale with >= 44px tap targets and '
      'no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 12, 15, 11));
        final ids = _SeqIds();
        final todoRepo = _FakeTodoRepository(clock: clock, idGenerator: ids);
        addTearDown(todoRepo.dispose);

        final overdueTodo = await todoRepo.createTodo(
          userId: userId,
          title: 'Renew passport form before travel week',
          date: yesterday,
        );
        await todoRepo.createTodo(
          userId: userId,
          title: 'Clear all the documents',
          date: anchorDay,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              todoRepositoryProvider.overrideWithValue(todoRepo),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TodoScreen(), textScale: 2),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));

        expect(tester.takeException(), isNull);

        final checkboxSize = tester.getSize(
          find.byKey(Key('todo_checkbox_${overdueTodo.id}')),
        );
        expect(checkboxSize.width, greaterThanOrEqualTo(44));
        expect(checkboxSize.height, greaterThanOrEqualTo(44));

        final datePickerSize = tester.getSize(
          find.byKey(const Key('todo_chip_pick_date')),
        );
        expect(datePickerSize.width, greaterThanOrEqualTo(44));
        expect(datePickerSize.height, greaterThanOrEqualTo(44));

        final addButtonSize = tester.getSize(
          find.byKey(const Key('todo_add_button')),
        );
        expect(addButtonSize.height, greaterThanOrEqualTo(44));
      },
    );
  });

  group('Todo isolation from Home and Calendar (real PowerSync SQLite)', () {
    late PowerSyncDatabase db;
    late FakeClock clock;
    late _SeqIds ids;
    late TaskRepository taskRepo;
    late TodoRepository todoRepo;

    setUp(() async {
      db = await _openInMemoryDb();
      clock = FakeClock(DateTime.utc(2026, 12, 15, 11));
      ids = _SeqIds();
      taskRepo = TaskRepository(database: db, clock: clock, idGenerator: ids);
      todoRepo = TodoRepository(database: db, clock: clock, idGenerator: ids);

      await taskRepo.createTask(
        userId: userId,
        title: 'Morning Focus',
        kind: TaskKind.fixed,
        date: anchorDay,
        startMinute: 540,
        durationMin: 120, // 2h Fixed -> 22h Available
      );
      await todoRepo.createTodo(
        userId: userId,
        title: 'Secret Todo Checklist Item',
        date: anchorDay,
      );
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'todos never appear on Home or Calendar and never change Available time',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final dayTasks = await tester.runAsync(
          () => taskRepo.getRange(anchorDay, addDays(anchorDay, 1)),
        );
        final todos = await tester.runAsync(() => todoRepo.watchTodos().first);
        expect(todos!.map((t) => t.title), ['Secret Todo Checklist Item']);

        final overrides = [
          clockProvider.overrideWithValue(clock),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
          currentProfileProvider.overrideWith(
            (ref) => Stream<ProfileModel?>.value(sampleProfile),
          ),
          homeDayTasksProvider.overrideWith(
            (ref) => Stream<List<DayTask>>.value(dayTasks!),
          ),
          calendarDayTasksProvider('2026-12-15')
              .overrideWith((ref) => Stream<List<DayTask>>.value(dayTasks!)),
          activeDumpTaskCountProvider.overrideWith(
            (ref) => Stream<int>.value(0),
          ),
        ];

        // Check HomeScreen: task appears, Available is 22h, todo NEVER appears.
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: _wrapApp(const HomeScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Morning Focus'), findsOneWidget);
        expect(find.textContaining('22h Available'), findsOneWidget);
        expect(find.text('Secret Todo Checklist Item'), findsNothing);

        // Check CalendarScreen: task appears, todo NEVER appears.
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: _wrapApp(const CalendarScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Morning Focus'), findsOneWidget);
        expect(find.text('Secret Todo Checklist Item'), findsNothing);
      },
    );
  });
}
