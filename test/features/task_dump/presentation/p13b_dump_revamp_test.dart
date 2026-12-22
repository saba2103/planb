import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/task_dump/data/dump_prompt_store.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_review.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
import 'package:planb/features/task_dump/presentation/dump_review_screen.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/task_dump_screen.dart';
import 'package:planb/features/tasks/data/task_checkin_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

const _userId = '11111111-1111-4111-8111-111111111111';

class _SeqIds implements IdGenerator {
  int _n = 0;

  @override
  String nextId() => 'id-${++_n}';
}

/// In-memory dump repository covering what Task Dump and the review flow use.
class _FakeDumpRepository extends DumpTaskRepository {
  _FakeDumpRepository({
    required super.clock,
    required List<DumpTaskModel> items,
  }) : items = List<DumpTaskModel>.from(items),
       super(database: null, idGenerator: _SeqIds());

  final List<DumpTaskModel> items;
  final _controller = StreamController<DumpListSnapshot>.broadcast();

  DumpListSnapshot get _snapshot =>
      DumpListSnapshot.fromModels(dumpTasks: List.unmodifiable(items));

  void _emit() => _controller.add(_snapshot);

  void _update(String id, DumpTaskModel Function(DumpTaskModel) change) {
    final i = items.indexWhere((e) => e.id == id);
    if (i >= 0) items[i] = change(items[i]);
    _emit();
  }

  DumpTaskModel byId(String id) => items.firstWhere((e) => e.id == id);

  /// Mirrors `TaskRepository.createTaskAndClearDump`.
  void markClearedWithTask(String id, String taskId) => _update(
    id,
    (e) => e.copyWith(clearedAt: this.clock.nowUtc(), clearedTaskId: taskId),
  );

  @override
  Stream<DumpListSnapshot> watchDumpListSnapshot() async* {
    yield _snapshot;
    yield* _controller.stream;
  }

  @override
  Future<DumpTaskModel> createDumpTaskAtTop({
    required String userId,
    required String title,
    DumpTaskSource source = DumpTaskSource.typed,
    DumpWhenSlot? whenSlot,
    DateTime? dueDate,
    int? durationMin,
  }) async {
    final now = this.clock.nowUtc();
    final created = DumpTaskModel(
      id: this.idGenerator.nextId(),
      userId: userId,
      title: title,
      source: source,
      sortOrder: -items.length,
      whenSlot: whenSlot,
      dueDate: dueDate,
      durationMin: durationMin,
      createdAt: now,
      updatedAt: now,
    );
    items.add(created);
    _emit();
    return created;
  }

  @override
  Future<void> softDeleteDumpTask(String id) async =>
      _update(id, (e) => e.copyWith(deletedAt: this.clock.nowUtc()));

  @override
  Future<void> restoreDumpTask(String id) async =>
      _update(id, (e) => e.copyWith(deletedAt: null));
}

void main() {
  final today = DateTime.utc(2026, 12, 15); // Tuesday
  final ts = DateTime.utc(2026, 12, 10, 9);

  ProfileModel profile({bool eveningDump = true}) => ProfileModel(
    id: _userId,
    userId: _userId,
    displayName: 'Saba',
    onboardingDone: true,
    eveningDumpEnabled: eveningDump,
    createdAt: ts,
    updatedAt: ts,
  );

  DumpTaskModel dump(
    String id,
    String title, {
    int sortOrder = 0,
    DateTime? dueDate,
  }) => DumpTaskModel(
    id: id,
    userId: _userId,
    title: title,
    sortOrder: sortOrder,
    dueDate: dueDate,
    createdAt: ts,
    updatedAt: ts,
  );

  DayTask task(String id, String title, DateTime date, int start, int dur) =>
      DayTask(
        id: id,
        title: title,
        kind: TaskKind.fixed,
        date: date,
        startMinute: start,
        durationMin: dur,
      );

  // Today: Work 9 AM–3 PM, Dinner 8:30–9:30 PM, Sleep from 11 PM.
  // History gives Gym 1h and Read 30m, so both fit the 3 PM – 8:30 PM slot.
  final history = [
    task('gym-old', 'Gym', DateTime.utc(2026, 12, 10), 7 * 60, 60),
    task('read-old', 'Read', DateTime.utc(2026, 12, 11), 21 * 60, 30),
    task('work', 'Work', today, 9 * 60, 6 * 60),
    task('dinner', 'Dinner', today, 20 * 60 + 30, 60),
    task('sleep', 'Sleep', DateTime.utc(2026, 12, 16), -60, 480),
  ];

  List<DumpTaskModel> sampleDumps() => [
    dump('taxes', 'Taxes', dueDate: DateTime.utc(2026, 12, 14)),
    dump('call', 'Call mom', sortOrder: 1),
    dump('gym', 'Gym', sortOrder: 2),
    dump('read', 'Read', sortOrder: 3, dueDate: DateTime.utc(2026, 12, 18)),
  ];

  late InMemoryDumpPromptStore store;

  List<Override> overrides({
    required _FakeDumpRepository repo,
    required Clock clock,
    ProfileModel? p,
  }) => [
    dumpTaskRepositoryProvider.overrideWithValue(repo),
    voiceAvailableProvider.overrideWithValue(false),
    clockProvider.overrideWithValue(clock),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
    currentProfileProvider.overrideWith(
      (ref) => Stream<ProfileModel?>.value(p ?? profile()),
    ),
    dumpPromptStoreProvider.overrideWithValue(store),
    dumpReviewTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(history),
    ),
    dumpReviewCheckinsProvider.overrideWith(
      (ref) => Stream<List<TaskCheckinModel>>.value(const []),
    ),
    homeDayTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(history),
    ),
    homeWeekTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(history),
    ),
  ];

  Future<void> pumpDump(
    WidgetTester tester, {
    required _FakeDumpRepository repo,
    required Clock clock,
    ProfileModel? p,
    bool fromNotification = false,
  }) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SizedBox()); // fresh ProviderScope
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(repo: repo, clock: clock, p: p),
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: Scaffold(
            body: TaskDumpScreen(fromEveningNotification: fromNotification),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  setUp(() => store = InMemoryDumpPromptStore());

  group('Review card', () {
    testWidgets('shows waiting and fitting counts; Later hides until '
        'tomorrow', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: clock);

      expect(find.text('4 dump tasks are waiting'), findsOneWidget);
      expect(
        find.text(
          '2 of them fit into today’s free slot (3 PM – 8:30 PM). '
          'Placing one now turns “someday” into a real plan.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('dump_review_card_later')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('dump_review_card')), findsNothing);
      expect(store.dates.reviewHiddenOn, today);
    });

    testWidgets('stays hidden today after Later, returns tomorrow', (
      tester,
    ) async {
      store = InMemoryDumpPromptStore(DumpPromptDates(reviewHiddenOn: today));
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: clock);
      expect(find.byKey(const Key('dump_review_card')), findsNothing);

      final tomorrow = FakeClock(DateTime.utc(2026, 12, 16, 9));
      await pumpDump(tester, repo: repo, clock: tomorrow);
      expect(find.byKey(const Key('dump_review_card')), findsOneWidget);
    });

    testWidgets('hidden when nothing is waiting', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      await pumpDump(tester, repo: repo, clock: clock);
      expect(find.byKey(const Key('dump_review_card')), findsNothing);
      expect(find.text('Nothing logged yet'), findsOneWidget);
    });

    testWidgets('overdue by-when tag is calm', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: clock);
      expect(find.text('Was due Mon, 14 Dec'), findsOneWidget);
      expect(find.text('By Fri, 18 Dec'), findsOneWidget);
    });
  });

  testWidgets('review flow: fitting first, then due date; place clears and '
      'links, keep and delete step on', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
    final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
    Uri? placedUri;
    final router = GoRouter(
      initialLocation: '/dump',
      routes: [
        GoRoute(
          path: '/dump',
          builder: (_, _) => const Scaffold(body: TaskDumpScreen()),
          routes: [
            GoRoute(
              path: 'review',
              builder: (_, state) => DumpReviewScreen(
                scope: DumpReviewScope.fromQuery(
                  state.uri.queryParameters['scope'],
                ),
              ),
            ),
          ],
        ),
        // Stand-in for Create Task: saving clears and links the dump task.
        GoRoute(
          path: '/task/new',
          builder: (context, state) {
            placedUri = state.uri;
            return Scaffold(
              body: TextButton(
                onPressed: () {
                  repo.markClearedWithTask(
                    state.uri.queryParameters['fromDump']!,
                    'task-1',
                  );
                  context.pop(today);
                },
                child: const Text('Save task'),
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides(repo: repo, clock: clock),
        child: MaterialApp.router(
          theme: buildPlanBThemeData(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byKey(const Key('dump_review_card_review')));
    await tester.pumpAndSettle();

    String title() =>
        tester.widget<Text>(find.byKey(const Key('dump_review_title'))).data!;

    expect(find.text('Dump task 1 of 4'), findsOneWidget);
    expect(title(), 'Read');
    expect(
      find.text('Fits today’s free slot (3 PM – 8:30 PM)'),
      findsOneWidget,
    );

    // Place: opens Create Task pre-filled with today, then moves on.
    await tester.tap(find.byKey(const Key('dump_review_place')));
    await tester.pumpAndSettle();
    expect(placedUri?.queryParameters['title'], 'Read');
    expect(placedUri?.queryParameters['fromDump'], 'read');
    expect(placedUri?.queryParameters['date'], '2026-12-15');
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(repo.byId('read').isCleared, isTrue);
    expect(repo.byId('read').clearedTaskId, 'task-1');
    expect(repo.byId('read').isDeleted, isFalse);

    expect(title(), 'Gym');
    await tester.tap(find.byKey(const Key('dump_review_keep')));
    await tester.pumpAndSettle();
    expect(title(), 'Taxes'); // due 14 Dec, before "Call mom" (no due date)
    expect(find.byKey(const Key('dump_review_fit_line')), findsNothing);
    await tester.tap(find.byKey(const Key('dump_review_delete')));
    await tester.pumpAndSettle();
    expect(repo.byId('taxes').isDeleted, isTrue);

    expect(title(), 'Call mom');
    await tester.tap(find.byKey(const Key('dump_review_keep')));
    await tester.pumpAndSettle();

    expect(find.text('All reviewed'), findsOneWidget);
    expect(
      find.text('1 placed · 2 kept for later · 1 deleted.'),
      findsOneWidget,
    );
    expect(repo.byId('gym').isCleared, isFalse);
    expect(repo.byId('call').isCleared, isFalse);
  });

  group('When + by when on capture', () {
    testWidgets('typed dump stores when_slot and "This week" due date', (
      tester,
    ) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      await pumpDump(tester, repo: repo, clock: clock);

      expect(find.byKey(const Key('dump_when_by_when_picker')), findsNothing);
      await tester.tap(find.byKey(const Key('dump_input_field')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('When might you do this?'), findsOneWidget);
      expect(find.text('By when?'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('dump_input_field')),
        'Book flights',
      );
      await tester.tap(find.byKey(const Key('dump_when_chip_evening')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_by_when_this_week')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const Key('dump_add_button')));
      await tester.pump(const Duration(milliseconds: 50));

      final saved = repo.items.single;
      expect(saved.title, 'Book flights');
      expect(saved.whenSlot, DumpWhenSlot.evening);
      expect(saved.dueDate, DateTime.utc(2026, 12, 20));
      expect(find.text('By Sun, 20 Dec'), findsOneWidget);

      // Choices reset for the next capture.
      await tester.enterText(
        find.byKey(const Key('dump_input_field')),
        'Renew passport',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_add_button')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(repo.items, hasLength(2));
      final second = repo.items.last;
      expect(second.whenSlot, isNull);
      expect(second.dueDate, isNull);
    });

    testWidgets('tapping a selected when chip clears it', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      await pumpDump(tester, repo: repo, clock: clock);
      await tester.tap(find.byKey(const Key('dump_input_field')));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.enterText(find.byKey(const Key('dump_input_field')), 'X');
      await tester.tap(find.byKey(const Key('dump_when_chip_morning')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_when_chip_morning')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_add_button')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(repo.items.single.whenSlot, isNull);
    });
  });

  group('Evening dump card', () {
    testWidgets('opens from the notification; Not tonight hides it', (
      tester,
    ) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: clock, fromNotification: true);

      expect(find.byKey(const Key('evening_dump_card')), findsOneWidget);
      expect(find.text('10:30 PM · 30 MIN BEFORE SLEEP'), findsOneWidget);
      expect(find.text('Anything on your mind for tomorrow?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('evening_dump_not_tonight')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);
      expect(store.dates.eveningDismissedOn, today);
    });

    testWidgets('Q39: opened without the notification, shows only inside the '
        '30-minute window', (tester) async {
      final inWindow = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: inWindow, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: inWindow);
      expect(find.byKey(const Key('evening_dump_card')), findsOneWidget);

      for (final outside in [
        DateTime.utc(2026, 12, 15, 20),
        DateTime.utc(2026, 12, 15, 22, 29),
        DateTime.utc(2026, 12, 15, 23),
      ]) {
        await pumpDump(tester, repo: repo, clock: FakeClock(outside));
        expect(
          find.byKey(const Key('evening_dump_card')),
          findsNothing,
          reason: '$outside',
        );
      }
    });

    testWidgets('Q39: Not tonight also hides the in-window card, and it stays '
        'hidden when Task Dump is reopened', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(tester, repo: repo, clock: clock);
      await tester.tap(find.byKey(const Key('evening_dump_not_tonight')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);

      await pumpDump(tester, repo: repo, clock: clock);
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);
    });

    testWidgets('respects the Settings toggle', (tester) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: clock, items: sampleDumps());
      await pumpDump(
        tester,
        repo: repo,
        clock: clock,
        p: profile(eveningDump: false),
        fromNotification: true,
      );
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);

      // Nor inside the window without the notification (Q39).
      await pumpDump(
        tester,
        repo: repo,
        clock: clock,
        p: profile(eveningDump: false),
      );
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);
    });
  });
}
