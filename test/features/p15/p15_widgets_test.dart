import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/charts/domain/charts_service.dart';
import 'package:planb/features/charts/presentation/widgets/month_heatmap_card.dart';
import 'package:planb/features/charts/presentation/widgets/patterns_heatmap_card.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/domain/week_start.dart';
import 'package:planb/features/task_dump/data/dump_prompt_store.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/presentation/dump_revamp_providers.dart';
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
  Future<void> updateDumpTaskDuration(String id, int? durationMin) async =>
      _update(id, (e) => e.copyWith(durationMin: durationMin));

  @override
  Future<void> restoreDumpTask(String id) async =>
      _update(id, (e) => e.copyWith(deletedAt: null));
}

void main() {
  final ts = DateTime.utc(2026, 12, 10, 9);
  late InMemoryDumpPromptStore store;

  ProfileModel profile({WeekStart weekStart = WeekStart.monday}) =>
      ProfileModel(
        id: _userId,
        userId: _userId,
        displayName: 'Saba',
        onboardingDone: true,
        weekStart: weekStart,
        createdAt: ts,
        updatedAt: ts,
      );

  DumpTaskModel dump(String id, String title, {int? durationMin}) =>
      DumpTaskModel(
        id: id,
        userId: _userId,
        title: title,
        durationMin: durationMin,
        createdAt: ts,
        updatedAt: ts,
      );

  List<Override> dumpOverrides({
    required _FakeDumpRepository repo,
    required Clock clock,
    List<DayTask> tasks = const [],
    bool sleepFlagInUse = false,
    bool isWeb = false,
  }) => [
    dumpTaskRepositoryProvider.overrideWithValue(repo),
    voiceAvailableProvider.overrideWithValue(false),
    clockProvider.overrideWithValue(clock),
    homeLiveTickerEnabledProvider.overrideWithValue(false),
    currentProfileProvider.overrideWith(
      (ref) => Stream<ProfileModel?>.value(profile()),
    ),
    dumpPromptStoreProvider.overrideWithValue(store),
    dumpReviewTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(tasks),
    ),
    dumpReviewCheckinsProvider.overrideWith(
      (ref) => Stream<List<TaskCheckinModel>>.value(const []),
    ),
    homeDayTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(tasks),
    ),
    homeWeekTasksProvider.overrideWith(
      (ref) => Stream<List<DayTask>>.value(tasks),
    ),
    sleepFlagInUseProvider.overrideWith(
      (ref) => Stream<bool>.value(sleepFlagInUse),
    ),
    isWebPlatformProvider.overrideWithValue(isWeb),
  ];

  Future<void> pumpDump(WidgetTester tester, List<Override> overrides) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: const Scaffold(body: TaskDumpScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> openMenuItem(WidgetTester tester, String id, String item) async {
    await tester.tap(find.byKey(Key('dump_menu_$id')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  setUp(() => store = InMemoryDumpPromptStore());

  group('Dump task duration (Q38)', () {
    testWidgets('typed capture stores the optional "How long?" chip', (
      tester,
    ) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      await pumpDump(tester, dumpOverrides(repo: repo, clock: clock));

      await tester.tap(find.byKey(const Key('dump_input_field')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('How long?'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dump_input_field')), 'Gym');
      await tester.tap(find.byKey(const Key('dump_duration_chip_60')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_add_button')));
      await tester.pump(const Duration(milliseconds: 50));

      expect(repo.items.single.durationMin, 60);
      expect(find.textContaining('· 1h'), findsOneWidget);

      // Never required: adding without a duration still works.
      await tester.enterText(find.byKey(const Key('dump_input_field')), 'Call');
      await tester.pump();
      await tester.tap(find.byKey(const Key('dump_add_button')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(repo.items.last.durationMin, isNull);
    });

    testWidgets('set, change and clear a duration on an existing dump task', (
      tester,
    ) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 14));
      final repo = _FakeDumpRepository(
        clock: clock,
        items: [dump('d1', 'Paint the fence')],
      );
      await pumpDump(tester, dumpOverrides(repo: repo, clock: clock));

      await openMenuItem(tester, 'd1', 'Set duration');
      await tester.tap(find.text('30m'));
      await tester.pump();
      await tester.tap(find.text('Set 30m'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.byId('d1').durationMin, 30);
      expect(find.textContaining('· 30m'), findsOneWidget);

      await openMenuItem(tester, 'd1', 'Change duration');
      await tester.tap(find.text('2h'));
      await tester.pump();
      await tester.tap(find.text('Set 2h'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.byId('d1').durationMin, 120);

      await openMenuItem(tester, 'd1', 'Clear duration');
      expect(repo.byId('d1').durationMin, isNull);
      expect(find.textContaining('· 2h'), findsNothing);
    });
  });

  group('Sleep flag (Q37)', () {
    // The onboarding sleep series, renamed to "Rest", starting 11 PM tonight.
    final rest = DayTask(
      id: 'rest',
      title: 'Rest',
      kind: TaskKind.fixed,
      date: DateTime.utc(2026, 12, 16),
      startMinute: -60,
      durationMin: 480,
      seriesId: 'sleep-series',
      isSleep: true,
    );

    testWidgets('evening dump still appears after renaming Sleep', (
      tester,
    ) async {
      // Web shows the card in-app only when a sleep task is found.
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      await pumpDump(
        tester,
        dumpOverrides(
          repo: repo,
          clock: clock,
          tasks: [rest],
          sleepFlagInUse: true,
          isWeb: true,
        ),
      );
      expect(find.byKey(const Key('evening_dump_card')), findsOneWidget);
      expect(find.text('10:30 PM · 30 MIN BEFORE SLEEP'), findsOneWidget);
    });

    testWidgets('no card once the flagged sleep task is deleted', (
      tester,
    ) async {
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 22, 35));
      final repo = _FakeDumpRepository(clock: clock, items: const []);
      final otherSleep = DayTask(
        id: 'nap',
        title: 'Sleep',
        kind: TaskKind.fixed,
        date: DateTime.utc(2026, 12, 16),
        startMinute: -60,
        durationMin: 480,
      );
      await pumpDump(
        tester,
        dumpOverrides(
          repo: repo,
          clock: clock,
          tasks: [otherSleep],
          sleepFlagInUse: true,
          isWeb: true,
        ),
      );
      expect(find.byKey(const Key('evening_dump_card')), findsNothing);
    });
  });

  group('Week starts on (Q53, Q48)', () {
    testWidgets('Calendar week view starts on Sunday and follows changes', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1440, 1024);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profiles = StreamController<ProfileModel?>.broadcast();
      addTearDown(profiles.close);
      var latest = profile(weekStart: WeekStart.sunday);

      final router = createAppRouter(initialLocation: '/calendar/2026-12-16');
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(
              FixedClock(DateTime.utc(2026, 12, 15, 10)),
            ),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            currentProfileProvider.overrideWith((ref) async* {
              yield latest;
              yield* profiles.stream;
            }),
          ],
          child: PlanBApp(routerOverride: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('13 – 19 December 2026'), findsOneWidget);

      latest = profile();
      profiles.add(latest);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('14 – 20 December 2026'), findsOneWidget);
    });

    testWidgets('heatmap columns start on Sunday', (tester) async {
      final month = const ChartsService().computeMonth(
        year: 2026,
        month: 12,
        tasks: const [],
        now: DateTime.utc(2026, 12, 15, 12),
        weekStart: WeekStart.sunday,
      );
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  MonthHeatmapCard(data: month, onOpenDay: (_) {}),
                  PatternsSection(patterns: month.patterns),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      List<String> headers(Finder card) => tester
          .widgetList<Text>(
            find.descendant(of: card, matching: find.byType(Text)),
          )
          .map((t) => t.data ?? '')
          .where((s) => s.length == 1)
          .take(7)
          .toList();

      const sundayFirst = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
      expect(headers(find.byType(MonthHeatmapCard)), sundayFirst);
      expect(
        headers(find.byKey(const Key('charts_patterns_heatmap_card'))),
        sundayFirst,
      );
      final semantics = tester.getSemantics(
        find.byKey(const Key('charts_patterns_heatmap_card')),
      );
      expect(semantics.label, contains('Sunday through Saturday'));
    });
  });
}
