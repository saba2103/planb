import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/task_dump/data/dump_task_model.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/task_dump/domain/dump_list_snapshot.dart';
import 'package:planb/features/task_dump/domain/dump_task_source.dart';
import 'package:planb/features/task_dump/domain/dump_when_slot.dart';
import 'package:planb/features/task_dump/domain/voice_dump_models.dart';
import 'package:planb/features/task_dump/presentation/task_dump_providers.dart';
import 'package:planb/features/task_dump/presentation/task_dump_screen.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

class _SeqIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

class _FakeDumpRepository extends DumpTaskRepository {
  _FakeDumpRepository({
    required super.clock,
    required super.idGenerator,
    List<DumpTaskModel> initial = const <DumpTaskModel>[],
  }) : _items = List<DumpTaskModel>.from(initial),
       super(database: null);

  final List<DumpTaskModel> _items;
  final Map<String, TaskModel> _linkedTasks = <String, TaskModel>{};
  final Map<String, TaskSeriesModel> _linkedSeries =
      <String, TaskSeriesModel>{};
  final StreamController<DumpListSnapshot> _controller =
      StreamController<DumpListSnapshot>.broadcast();

  void dispose() {
    unawaited(_controller.close());
  }

  DumpListSnapshot _buildSnapshot() {
    return DumpListSnapshot.fromModels(
      dumpTasks: List<DumpTaskModel>.unmodifiable(_items),
      tasksById: Map<String, TaskModel>.unmodifiable(_linkedTasks),
      seriesById: Map<String, TaskSeriesModel>.unmodifiable(_linkedSeries),
    );
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_buildSnapshot());
    }
  }

  void markClearedWithTask(String dumpId, TaskModel task) {
    _linkedTasks[task.id] = task;
    final idx = _items.indexWhere((e) => e.id == dumpId);
    if (idx >= 0) {
      final now = this.clock.nowUtc();
      _items[idx] = _items[idx].copyWith(
        clearedAt: now,
        clearedTaskId: task.id,
        updatedAt: now,
      );
      _emit();
    }
  }

  @override
  Stream<DumpListSnapshot> watchDumpListSnapshot() async* {
    yield _buildSnapshot();
    yield* _controller.stream;
  }

  @override
  Future<DumpListSnapshot> getDumpListSnapshot() async => _buildSnapshot();

  @override
  Future<DumpTaskModel?> getDumpTask(String id) async {
    for (final item in _items) {
      if (item.id == id && !item.isDeleted) return item;
    }
    return null;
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
    final active = _items.where((e) => !e.isDeleted && !e.isCleared);
    final minOrder = active.isEmpty
        ? null
        : active.map((e) => e.sortOrder).reduce((a, b) => a < b ? a : b);
    final created = DumpTaskModel(
      id: this.idGenerator.nextId(),
      userId: userId,
      title: title.trim(),
      source: source,
      sortOrder: minOrder == null ? 0 : minOrder - 1,
      whenSlot: whenSlot,
      dueDate: dueDate,
      durationMin: durationMin,
      createdAt: now,
      updatedAt: now,
    );
    _items.add(created);
    _emit();
    return created;
  }

  @override
  Future<void> updateDumpTaskTitle(String id, String title) async {
    final idx = _items.indexWhere((e) => e.id == id && !e.isDeleted);
    if (idx < 0) return;
    _items[idx] = _items[idx].copyWith(
      title: title.trim(),
      updatedAt: this.clock.nowUtc(),
    );
    _emit();
  }

  @override
  Future<void> reorderActiveDumpTasks(List<String> orderedIds) async {
    final now = this.clock.nowUtc();
    for (var i = 0; i < orderedIds.length; i++) {
      final idx = _items.indexWhere(
        (e) => e.id == orderedIds[i] && !e.isDeleted && !e.isCleared,
      );
      if (idx >= 0) {
        _items[idx] = _items[idx].copyWith(sortOrder: i, updatedAt: now);
      }
    }
    _emit();
  }

  @override
  Future<void> softDeleteDumpTask(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final now = this.clock.nowUtc();
    _items[idx] = _items[idx].copyWith(deletedAt: now, updatedAt: now);
    _emit();
  }

  @override
  Future<void> restoreDumpTask(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    _items[idx] = _items[idx].copyWith(
      deletedAt: null,
      updatedAt: this.clock.nowUtc(),
    );
    _emit();
  }
}

class _FakeTaskRepository extends TaskRepository {
  _FakeTaskRepository({
    required this.dumpRepo,
    required super.clock,
    required super.idGenerator,
  }) : super(database: null);

  final _FakeDumpRepository dumpRepo;
  final List<TaskModel> savedTasks = <TaskModel>[];

  @override
  Future<List<DayTask>> getRange(DateTime from, DateTime to) async =>
      const <DayTask>[];

  @override
  Future<TaskModel> createTaskAndClearDump({
    required String userId,
    required String title,
    required TaskKind kind,
    required DateTime date,
    required int durationMin,
    String? labelId,
    int? startMinute,
    int? remindOffsetMin,
    String? fromDumpId,
  }) async {
    final now = this.clock.nowUtc();
    final created = TaskModel(
      id: this.idGenerator.nextId(),
      userId: userId,
      title: title.trim(),
      labelId: labelId,
      kind: kind,
      date: dateOnly(date),
      startMinute: startMinute,
      durationMin: durationMin,
      remindOffsetMin: remindOffsetMin,
      createdAt: now,
      updatedAt: now,
    );
    savedTasks.add(created);
    if (fromDumpId != null && fromDumpId.isNotEmpty) {
      dumpRepo.markClearedWithTask(fromDumpId, created);
    }
    return created;
  }
}

class _FakeVoiceService implements VoiceDumpService {
  _FakeVoiceService({
    this.supported = true,
    this.initResult = const VoiceInitResult(VoiceInitStatus.granted),
  });

  bool supported;
  bool knownPermission = false;
  VoiceInitResult initResult;
  void Function(VoiceDumpErrorKind kind)? onError;
  void Function(String status)? onStatus;
  void Function(String words, {required bool isFinal})? onResult;
  void Function(double level)? onSoundLevel;

  @override
  bool get isPlatformSupported => supported;

  @override
  bool get hasKnownPermission => knownPermission;

  @override
  Future<VoiceInitResult> initializeAndRequestPermission({
    void Function(VoiceDumpErrorKind kind)? onError,
    void Function(String status)? onStatus,
  }) async {
    this.onError = onError;
    this.onStatus = onStatus;
    if (initResult.isGranted) knownPermission = true;
    return initResult;
  }

  @override
  Future<bool> startListening({
    required void Function(String words, {required bool isFinal}) onResult,
    void Function(double normalizedLevel)? onSoundLevelChange,
  }) async {
    this.onResult = onResult;
    onSoundLevel = onSoundLevelChange;
    return true;
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancelListening() async {}
}

class _FakeSettingsOpener implements SystemSettingsOpener {
  int openCalls = 0;

  @override
  Future<bool> openAppSettings() async {
    openCalls += 1;
    return true;
  }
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
  final anchorNow = DateTime.utc(2026, 12, 15, 10);

  final sampleProfile = ProfileModel(
    id: userId,
    userId: userId,
    displayName: 'Saba',
    onboardingDone: true,
    createdAt: anchorNow,
    updatedAt: anchorNow,
  );

  group('TaskDumpScreen', () {
    testWidgets(
      'empty state shows copy, focuses input on Dump a task, and shows footer',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(anchorNow);
        final repo = _FakeDumpRepository(clock: clock, idGenerator: _SeqIds());
        addTearDown(repo.dispose);
        final voice = _FakeVoiceService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(voice),
              clockProvider.overrideWithValue(clock),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.text('A Safehouse for your Unplanned Tasks'),
          findsOneWidget,
        );
        expect(find.text('Save it now. Plan it later!'), findsOneWidget);
        expect(find.text('Nothing logged yet'), findsOneWidget);
        expect(find.text("Your brain's\nsecond pocket!"), findsOneWidget);
        expect(find.byKey(const Key('dump_mic_button')), findsOneWidget);

        await tester.tap(find.text('Dump a task').first);
        await tester.pump(const Duration(milliseconds: 50));

        final field = tester.widget<TextField>(
          find.byKey(const Key('dump_input_field')),
        );
        expect(field.focusNode?.hasFocus, isTrue);
      },
    );

    testWidgets('hides mic button when speech recognition is unavailable', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = FakeClock(anchorNow);
      final repo = _FakeDumpRepository(clock: clock, idGenerator: _SeqIds());
      addTearDown(repo.dispose);
      final unsupportedVoice = _FakeVoiceService(supported: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dumpTaskRepositoryProvider.overrideWithValue(repo),
            voiceDumpServiceProvider.overrideWithValue(unsupportedVoice),
            clockProvider.overrideWithValue(clock),
            currentProfileProvider.overrideWith(
              (ref) => Stream<ProfileModel?>.value(sampleProfile),
            ),
          ],
          child: _wrapApp(const TaskDumpScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Mic hidden on Firefox / Brave; typing still works.
      expect(find.byKey(const Key('dump_mic_button')), findsNothing);
      expect(find.byKey(const Key('dump_input_field')), findsOneWidget);
    });

    testWidgets('error state renders calm message and Retry button', (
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
            clockProvider.overrideWithValue(FakeClock(anchorNow)),
            voiceDumpServiceProvider.overrideWithValue(_FakeVoiceService()),
            dumpListSnapshotProvider.overrideWith(
              (ref) => Stream<DumpListSnapshot>.error(Exception('disk err')),
            ),
          ],
          child: _wrapApp(const TaskDumpScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text("Couldn't load your Task Dump"), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets(
      'typed CRUD flow: add, inline edit, delete + Undo, drag reorder, '
      'privacy-safe analytics',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 3, 19, 10));
        final ids = _SeqIds();
        final analytics = RecordingPlanBAnalytics();
        final repo = _FakeDumpRepository(clock: clock, idGenerator: ids);
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(_FakeVoiceService()),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              planBAnalyticsProvider.overrideWithValue(analytics),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // 1. Add first item via Add button.
        await tester.enterText(
          find.byKey(const Key('dump_input_field')),
          'Meet the tech founder',
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const Key('dump_add_button')));
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Meet the tech founder'), findsOneWidget);
        expect(find.text('Added on 19 Mar'), findsOneWidget);

        // 2. Add second item via Enter key.
        await tester.enterText(
          find.byKey(const Key('dump_input_field')),
          'Follow up with client',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Follow up with client'), findsOneWidget);

        // 3. Inline edit via ⋮ menu -> Edit.
        final snap = await repo.getDumpListSnapshot();
        final founder = snap.activeItems.firstWhere(
          (e) => e.title == 'Meet the tech founder',
        );
        await tester.tap(find.byKey(Key('dump_menu_${founder.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('Edit'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.enterText(
          find.byKey(Key('dump_edit_field_${founder.id}')),
          'Meet the startup CEO',
        );
        await tester.tap(find.byKey(Key('dump_edit_save_${founder.id}')));
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Meet the startup CEO'), findsOneWidget);

        // 4. Drag to reorder: drag top item ('Follow up with client') down
        // below 'Meet the startup CEO'.
        final topCenter = tester.getCenter(find.text('Follow up with client'));
        final bottomCenter = tester.getCenter(
          find.text('Meet the startup CEO'),
        );
        final gesture = await tester.startGesture(topCenter);
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await tester.pump();
        await gesture.moveTo(
          Offset(topCenter.dx, (topCenter.dy + bottomCenter.dy) / 2),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.moveTo(Offset(bottomCenter.dx, bottomCenter.dy + 20));
        await tester.pump(const Duration(milliseconds: 250));
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 100));

        final reordered = await repo.getDumpListSnapshot();
        expect(reordered.activeItems.first.title, 'Meet the startup CEO');

        // 5. Delete via ⋮ menu -> Undo restores item.
        await tester.tap(find.byKey(Key('dump_menu_${founder.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('Delete'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Meet the startup CEO'), findsNothing);
        expect(find.text('Dump task deleted'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('Meet the startup CEO'), findsOneWidget);

        // 6. Privacy: analytics never contain dump titles.
        expect(
          analytics.events.map((e) => e.event),
          containsAll(<String>['dump_created', 'dump_deleted']),
        );
        for (final ev in analytics.events) {
          final serialized = ev.properties.toString();
          expect(serialized, isNot(contains('founder')));
          expect(serialized, isNot(contains('CEO')));
          expect(serialized, isNot(contains('client')));
        }
      },
    );

    testWidgets(
      'Add to Calendar opens Schedule Dump Task, clears without deleting, '
      'emits dump_converted, and shows Cleared view',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(DateTime.utc(2026, 12, 15, 10));
        final ids = _SeqIds();
        final analytics = RecordingPlanBAnalytics();
        final dumpRepo = _FakeDumpRepository(
          clock: clock,
          idGenerator: ids,
          initial: [
            DumpTaskModel(
              id: 'dump-1',
              userId: userId,
              title: 'Book dentist appointment',
              createdAt: DateTime.utc(2026, 12, 12, 9),
              updatedAt: DateTime.utc(2026, 12, 12, 9),
            ),
          ],
        );
        addTearDown(dumpRepo.dispose);
        final taskRepo = _FakeTaskRepository(
          dumpRepo: dumpRepo,
          clock: clock,
          idGenerator: ids,
        );

        final router = createAppRouter(initialLocation: '/dump');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(dumpRepo),
              taskRepositoryProvider.overrideWithValue(taskRepo),
              labelsStreamProvider.overrideWith(
                (ref) => Stream<List<LabelModel>>.value(const <LabelModel>[]),
              ),
              voiceDumpServiceProvider.overrideWithValue(_FakeVoiceService()),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              planBAnalyticsProvider.overrideWithValue(analytics),
              homeLiveTickerEnabledProvider.overrideWithValue(false),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: PlanBApp(routerOverride: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Book dentist appointment'), findsOneWidget);

        // Tap leading calendar icon to open Add to Calendar.
        await tester.tap(find.byKey(const Key('dump_calendar_action_dump-1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Schedule Dump Task'), findsOneWidget);
        expect(find.text('From Task Dump'), findsOneWidget);
        expect(find.text('Add to Calendar'), findsOneWidget);

        // Save the scheduled task.
        await tester.tap(find.text('Add to Calendar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Back on Task Dump: toast appears, item moved out of active into
        // Cleared · 1.
        expect(find.textContaining('moved to Cleared'), findsOneWidget);
        expect(find.text('Cleared · 1'), findsOneWidget);

        // Tap View on toast -> expands Cleared section showing what it became.
        await tester.tap(find.text('View'));
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Book dentist appointment'), findsOneWidget);
        expect(find.textContaining('Scheduled for'), findsOneWidget);

        // Analytics: dump_converted fired with zero titles.
        final converted = analytics.events
            .where((e) => e.event == 'dump_converted')
            .toList();
        expect(converted, hasLength(1));
        expect(
          converted.first.properties.toString(),
          isNot(contains('dentist')),
        );
      },
    );

    testWidgets(
      'Voice Dump happy path: permission -> listening -> review edit -> save '
      'with source=voice and Undo toast',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(anchorNow);
        final ids = _SeqIds();
        final analytics = RecordingPlanBAnalytics();
        final repo = _FakeDumpRepository(clock: clock, idGenerator: ids);
        addTearDown(repo.dispose);
        final voice = _FakeVoiceService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(voice),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              planBAnalyticsProvider.overrideWithValue(analytics),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        // 1. Tap orange mic button -> Permission explainer.
        await tester.tap(find.byKey(const Key('dump_mic_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Let Plan B use your microphone?'), findsOneWidget);
        expect(find.text('Allow microphone'), findsOneWidget);

        // 2. Tap Allow microphone -> Listening state.
        await tester.tap(find.byKey(const Key('voice_allow_button')));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Listening…'), findsOneWidget);

        // 3. Simulate live speech partial words.
        voice.onSoundLevel?.call(0.7);
        voice.onResult?.call('Call the plumber', isFinal: false);
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Call the plumber'), findsOneWidget);

        // 4. Tap Stop -> Review state.
        await tester.tap(find.byKey(const Key('voice_stop_button')));
        await tester.pump(const Duration(milliseconds: 150));

        expect(find.text('Review your dump task'), findsOneWidget);

        // 5. Edit transcript in Review and tap Save to Dump.
        await tester.enterText(
          find.byKey(const Key('voice_review_field')),
          'Call the plumber about kitchen sink',
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const Key('voice_save_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Saved as voice dump task with highlight & toast.
        expect(
          find.text('Call the plumber about kitchen sink'),
          findsOneWidget,
        );
        expect(find.text('Added just now · by voice'), findsOneWidget);
        expect(find.text('Saved to Task Dump'), findsOneWidget);

        final saved = (await repo.getDumpListSnapshot()).activeItems.first;
        expect(saved.source, DumpTaskSource.voice);

        final createdEvents = analytics.events
            .where((e) => e.event == 'dump_created')
            .toList();
        expect(createdEvents, hasLength(1));
        expect(createdEvents.first.properties['source'], 'voice');
        expect(
          createdEvents.first.properties.toString(),
          isNot(contains('plumber')),
        );
      },
    );

    testWidgets(
      'Voice Dump denied permission shows Open Settings and Type instead keeps '
      'typing working',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(anchorNow);
        final ids = _SeqIds();
        final repo = _FakeDumpRepository(clock: clock, idGenerator: ids);
        addTearDown(repo.dispose);
        final voice = _FakeVoiceService(
          initResult: const VoiceInitResult(VoiceInitStatus.permissionDenied),
        );
        final settings = _FakeSettingsOpener();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(voice),
              systemSettingsOpenerProvider.overrideWithValue(settings),
              clockProvider.overrideWithValue(clock),
              idGeneratorProvider.overrideWithValue(ids),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.byKey(const Key('dump_mic_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.byKey(const Key('voice_allow_button')));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Microphone access is off'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);

        // Open Settings calls native opener.
        await tester.tap(find.byKey(const Key('voice_open_settings_button')));
        await tester.pump(const Duration(milliseconds: 50));
        expect(settings.openCalls, 1);

        // Type instead closes sheet, focuses input, and typing saves normally.
        await tester.tap(find.byKey(const Key('voice_type_instead_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.enterText(
          find.byKey(const Key('dump_input_field')),
          'Typed while mic denied',
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const Key('dump_add_button')));
        await tester.pump(const Duration(milliseconds: 80));

        expect(find.text('Typed while mic denied'), findsOneWidget);
      },
    );

    testWidgets(
      'Voice Dump offline error explains network needed while typing still '
      'works offline',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(anchorNow);
        final repo = _FakeDumpRepository(clock: clock, idGenerator: _SeqIds());
        addTearDown(repo.dispose);
        final voice = _FakeVoiceService(
          initResult: const VoiceInitResult(VoiceInitStatus.networkRequired),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(voice),
              clockProvider.overrideWithValue(clock),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        await tester.tap(find.byKey(const Key('dump_mic_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.byKey(const Key('voice_allow_button')));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Voice needs a connection'), findsOneWidget);
        expect(
          find.textContaining('typed Task Dump still works offline'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders cleanly at 200% text scale with >= 44px tap targets and no '
      'overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FakeClock(anchorNow);
        final repo = _FakeDumpRepository(
          clock: clock,
          idGenerator: _SeqIds(),
          initial: [
            DumpTaskModel(
              id: 'd1',
              userId: userId,
              title: 'Follow up with the product design team',
              createdAt: DateTime.utc(2026, 12, 12, 9),
              updatedAt: DateTime.utc(2026, 12, 12, 9),
            ),
          ],
        );
        addTearDown(repo.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dumpTaskRepositoryProvider.overrideWithValue(repo),
              voiceDumpServiceProvider.overrideWithValue(_FakeVoiceService()),
              clockProvider.overrideWithValue(clock),
              currentProfileProvider.overrideWith(
                (ref) => Stream<ProfileModel?>.value(sampleProfile),
              ),
            ],
            child: _wrapApp(const TaskDumpScreen(), textScale: 2),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));

        expect(tester.takeException(), isNull);

        final micSize = tester.getSize(
          find.byKey(const Key('dump_mic_button')),
        );
        expect(micSize.width, greaterThanOrEqualTo(44));
        expect(micSize.height, greaterThanOrEqualTo(44));

        final addSize = tester.getSize(
          find.byKey(const Key('dump_add_button')),
        );
        expect(addSize.height, greaterThanOrEqualTo(44));

        // The P13b review card sits above the list; scroll the row into view.
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);

        final calBtnSize = tester.getSize(
          find.byKey(const Key('dump_calendar_action_d1')),
        );
        expect(calBtnSize.width, greaterThanOrEqualTo(44));
        expect(calBtnSize.height, greaterThanOrEqualTo(44));
      },
    );
  });
}
