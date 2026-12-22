import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/id_generator.dart';
import 'package:planb/core/recurrence/recurrence.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_policy.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/data/onboarding_repository.dart';
import 'package:planb/features/onboarding/domain/notification_permission_hook.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';

class _SequentialIds implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() {
    _counter += 1;
    return '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}';
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._controller);

  final StreamController<AuthUser?> _controller;
  AuthUser? _current;

  void emit(AuthUser? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> watchAuthUser() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthResult> signInWithGoogle() async => const AuthCancelled();

  @override
  Future<AuthResult> signInWithApple() async => const AuthCancelled();

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = false,
  }) async => const AuthCancelled();

  @override
  Future<void> deleteAccount() async {
    emit(null);
  }

  @override
  Future<void> signOut() async {
    emit(null);
  }
}

class _NoOpDatabaseNotifier extends ActivePowerSyncDatabase {
  @override
  PowerSyncDatabase? build() => null;

  @override
  Future<PowerSyncDatabase> openForUser(String userId) {
    throw UnimplementedError('Not needed in FakeAsync widget tests');
  }

  @override
  Future<void> disconnectAndClear() async {}
}

class _RecordingNotificationRequester
    implements NotificationPermissionRequester {
  int callCount = 0;

  @override
  Future<bool> requestPermissionAfterRoutine() async {
    callCount += 1;
    return true;
  }
}

/// Shared in-memory store for FakeAsync widget tests (real PowerSync SQLite
/// file persistence, close/reopen resume, and `ps_crud` sync queueing are
/// verified in `test/features/onboarding/data/onboarding_repository_test.dart`).
class _InMemoryPlanBStore {
  _InMemoryPlanBStore({required this.clock});

  final Clock clock;
  final IdGenerator idGen = _SequentialIds();
  final RecurrenceEngine recurrenceEngine = const RruleRecurrenceEngine();

  final Map<String, OnboardingDraft> drafts = <String, OnboardingDraft>{};
  final Map<String, ProfileModel> profiles = <String, ProfileModel>{};
  final List<LabelModel> labels = <LabelModel>[];
  final List<TaskSeriesModel> series = <TaskSeriesModel>[];
  final List<TaskModel> tasks = <TaskModel>[];

  final StreamController<void> _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  void notify() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  List<DayTask> resolveRange(DateTime from, DateTime to) {
    final labelsById = <String, LabelModel>{for (final l in labels) l.id: l};
    return recurrenceEngine.resolveRange(
      from: from,
      to: to,
      seriesList: series,
      tasks: tasks,
      labelsById: labelsById,
    );
  }

  void dispose() {
    unawaited(_changes.close());
  }
}

class _InMemoryOnboardingRepository extends OnboardingRepository {
  _InMemoryOnboardingRepository(this.store)
    : super(
        database: null,
        clock: store.clock,
        idGenerator: store.idGen,
        recurrenceEngine: store.recurrenceEngine,
      );

  final _InMemoryPlanBStore store;

  @override
  Future<OnboardingDraft?> loadDraft(String userId) async =>
      store.drafts[userId];

  @override
  Future<void> saveDraft({
    required String userId,
    required OnboardingDraft draft,
  }) async {
    store.drafts[userId] = draft;
  }

  @override
  Future<void> clearDraft(String userId) async {
    store.drafts.remove(userId);
  }

  @override
  Future<void> saveProfileIdentity({
    required String userId,
    required String? displayName,
    required String timeZone,
  }) async {
    final now = store.clock.nowUtc();
    final existing = store.profiles[userId];
    store.profiles[userId] = existing == null
        ? ProfileModel(
            id: userId,
            userId: userId,
            displayName: displayName,
            timeZone: DayPolicy.normalizeTimeZone(timeZone),
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            displayName: displayName,
            timeZone: DayPolicy.normalizeTimeZone(timeZone),
            updatedAt: now,
          );
    store.notify();
  }

  @override
  Future<OnboardingCommitResult> completeOnboarding({
    required String userId,
    required OnboardingDraft draft,
    required String timeZone,
  }) async {
    final tz = DayPolicy.normalizeTimeZone(timeZone);
    final today = DayPolicy(timeZone: tz).today(store.clock);
    final now = store.clock.nowUtc();

    final existing = store.profiles[userId];
    store.profiles[userId] = existing == null
        ? ProfileModel(
            id: userId,
            userId: userId,
            displayName: draft.normalizedDisplayName,
            timeZone: tz,
            onboardingDone: true,
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            displayName: draft.normalizedDisplayName,
            timeZone: tz,
            onboardingDone: true,
            updatedAt: now,
          );

    final labelIdByKey = <String, String>{};
    for (var i = 0; i < draft.labels.length; i++) {
      final l = draft.labels[i];
      final id = store.idGen.nextId();
      labelIdByKey[l.key] = id;
      store.labels.add(
        LabelModel(
          id: id,
          userId: userId,
          name: l.name.trim(),
          colourKey: l.colourKey,
          sortOrder: i,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    var seriesCount = 0;
    if (draft.sleep.isValid) {
      store.series.add(
        TaskSeriesModel(
          id: store.idGen.nextId(),
          userId: userId,
          title: 'Sleep',
          labelId: labelIdByKey[OnboardingDraft.sleepLabelKey],
          kind: TaskKind.fixed,
          startMinute: draft.sleep.storageStartMinute,
          durationMin: draft.sleep.durationMin,
          rrule: store.recurrenceEngine.buildRrule(RecurrenceSpec.daily()),
          startsOn: today,
          createdAt: now,
          updatedAt: now,
        ),
      );
      seriesCount += 1;
    }

    for (final item in draft.enabledRoutineItems) {
      store.series.add(
        TaskSeriesModel(
          id: store.idGen.nextId(),
          userId: userId,
          title: item.title.trim(),
          labelId: item.labelKey == null ? null : labelIdByKey[item.labelKey!],
          kind: item.kind,
          startMinute: item.storageStartMinute,
          durationMin: item.durationMin,
          rrule: store.recurrenceEngine.buildRrule(item.toRecurrenceSpec()),
          startsOn: today,
          remindOffsetMin: item.kind == TaskKind.fixed ? 10 : null,
          createdAt: now,
          updatedAt: now,
        ),
      );
      seriesCount += 1;
    }

    store.drafts.remove(userId);
    store.notify();

    return OnboardingCommitResult(
      labelCount: draft.labels.length,
      seriesCount: seriesCount,
      sleepDurationMin: draft.sleep.durationMin,
      timeZone: tz,
      startsOn: today,
    );
  }
}

class _InMemoryProfileRepository extends ProfileRepository {
  _InMemoryProfileRepository(this.store)
    : super(database: null, clock: store.clock);

  final _InMemoryPlanBStore store;

  @override
  Stream<ProfileModel?> watchProfile(String userId) async* {
    yield store.profiles[userId];
    await for (final _ in store.changes) {
      yield store.profiles[userId];
    }
  }

  @override
  Future<ProfileModel?> getProfile(String userId) async =>
      store.profiles[userId];
}

class _InMemoryTaskRepository extends TaskRepository {
  _InMemoryTaskRepository(this.store)
    : super(
        database: null,
        clock: store.clock,
        idGenerator: store.idGen,
        recurrenceEngine: store.recurrenceEngine,
      );

  final _InMemoryPlanBStore store;

  @override
  Future<List<DayTask>> getDay(DateTime date) async =>
      store.resolveRange(dateOnly(date), dateOnly(date));

  @override
  Future<List<DayTask>> getRange(DateTime from, DateTime to) async =>
      store.resolveRange(dateOnly(from), dateOnly(to));

  @override
  Stream<List<DayTask>> watchRange(DateTime from, DateTime to) async* {
    yield store.resolveRange(dateOnly(from), dateOnly(to));
    await for (final _ in store.changes) {
      yield store.resolveRange(dateOnly(from), dateOnly(to));
    }
  }
}

class _FailingOnboardingRepository extends OnboardingRepository {
  _FailingOnboardingRepository() : super(database: null);

  @override
  Future<OnboardingDraft?> loadDraft(String userId) async => null;

  @override
  Future<void> saveDraft({
    required String userId,
    required OnboardingDraft draft,
  }) async {}

  @override
  Future<void> saveProfileIdentity({
    required String userId,
    required String? displayName,
    required String timeZone,
  }) async {}

  @override
  Future<OnboardingCommitResult> completeOnboarding({
    required String userId,
    required OnboardingDraft draft,
    required String timeZone,
  }) async {
    throw StateError('Simulated local write failure');
  }
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 4}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  const testUser = AuthUser(
    id: '11111111-1111-4111-8111-111111111111',
    email: 'saba@planb.app',
  );

  // Tuesday 2026-12-15 04:00 UTC (09:30 Asia/Kolkata) so today (Tue) and
  // tomorrow (Wed) are both weekdays.
  late FixedClock clock;
  late _InMemoryPlanBStore store;

  setUp(() {
    clock = FixedClock(DateTime.utc(2026, 12, 15, 4));
    store = _InMemoryPlanBStore(clock: clock);
  });

  tearDown(() {
    store.dispose();
  });

  /// Builds overrides wiring the full app (Auth -> Onboarding -> Home) to
  /// [store] without opening real PowerSync background isolate timers inside
  /// FakeAsync.
  List<Override> buildAppOverrides({
    required _FakeAuthRepository fakeAuth,
    required _RecordingNotificationRequester notifHook,
    required RecordingPlanBAnalytics analytics,
  }) {
    return [
      authRepositoryProvider.overrideWithValue(fakeAuth),
      activePowerSyncDatabaseProvider.overrideWith(_NoOpDatabaseNotifier.new),
      authRouteStateProvider.overrideWith((ref) {
        final authAsync = ref.watch(authUserStreamProvider);
        if (authAsync.isLoading && !authAsync.hasValue) {
          return const AuthRouteState.loading();
        }
        final user = authAsync.asData?.value;
        if (user == null) {
          return const AuthRouteState.signedOut();
        }
        final profileAsync = ref.watch(currentProfileProvider);
        if (profileAsync.isLoading && !profileAsync.hasValue) {
          return const AuthRouteState.loading();
        }
        final profile = profileAsync.asData?.value;
        return AuthRouteState.signedIn(
          user: user,
          onboardingDone: profile?.onboardingDone ?? false,
        );
      }),
      clockProvider.overrideWithValue(clock),
      deviceTimeZoneResolverProvider.overrideWithValue(
        const FixedDeviceTimeZoneResolver('Asia/Kolkata'),
      ),
      notificationPermissionRequesterProvider.overrideWithValue(notifHook),
      planBAnalyticsProvider.overrideWithValue(analytics),
      onboardingRepositoryProvider.overrideWithValue(
        _InMemoryOnboardingRepository(store),
      ),
      profileRepositoryProvider.overrideWithValue(
        _InMemoryProfileRepository(store),
      ),
      taskRepositoryProvider.overrideWithValue(_InMemoryTaskRepository(store)),
      dumpTaskRepositoryProvider.overrideWithValue(
        DumpTaskRepository(database: null, clock: clock),
      ),
      homeLiveTickerEnabledProvider.overrideWithValue(false),
    ];
  }

  testWidgets(
    'new account goes Auth -> Onboarding -> Home with routine tasks for '
    'today and tomorrow, calling notification hook after Routine',
    (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authStreamController = StreamController<AuthUser?>.broadcast();
      addTearDown(authStreamController.close);
      final fakeAuth = _FakeAuthRepository(authStreamController);
      final notifHook = _RecordingNotificationRequester();
      final analytics = RecordingPlanBAnalytics();

      final container = ProviderContainer(
        overrides: buildAppOverrides(
          fakeAuth: fakeAuth,
          notifHook: notifHook,
          analytics: analytics,
        ),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PlanBApp(),
        ),
      );
      await _pumpFrames(tester);

      // Starts signed out on /auth.
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/auth',
      );

      // Sign in as a brand-new user -> lands on /onboarding Step 1.
      fakeAuth.emit(testUser);
      await _pumpFrames(tester, count: 6);

      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/onboarding',
      );
      expect(find.text('What should we call you?'), findsOneWidget);
      expect(find.byKey(const Key('onboarding_back_button')), findsNothing);
      expect(find.byKey(const Key('onboarding_skip_button')), findsOneWidget);

      // Step 1: Enter name -> Next.
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_name_input')),
          matching: find.byType(TextField),
        ),
        'Saba',
      );
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 2: Plan Backwards greets by entered name.
      expect(find.text('Start with the 24 hours you have'), findsOneWidget);
      expect(find.text('Saba!'), findsOneWidget);
      expect(find.byKey(const Key('onboarding_back_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 3: Fixed / Flexible.
      expect(find.text('Fixed or Flexible?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 4: Todo & Task Dump.
      expect(find.text('Two places for everything else'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 5: Labels (starter Work blue, Sleep green, etc.).
      expect(find.text('Give your day colour'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 6: Sleep (default 11:00 PM -> 7:00 AM, 8h on wake day, no Skip).
      expect(find.text('When do you usually sleep?'), findsOneWidget);
      expect(find.text('11:00 PM'), findsOneWidget);
      expect(find.text('7:00 AM'), findsOneWidget);
      expect(
        find.text('Sleep \u00B7 8h \u00B7 Fixed \u00B7 Daily'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('onboarding_skip_button')), findsNothing);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 7: Routine. Notification hook hasn't fired yet.
      expect(find.text('What else happens every day?'), findsOneWidget);
      expect(notifHook.callCount, 0);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);

      // Step 8: Notifications ask. Hook still not fired until Allow.
      expect(find.text('Want a nudge at the right moments?'), findsOneWidget);
      expect(find.text('Step 8 of 9'), findsOneWidget);
      expect(notifHook.callCount, 0);
      await tester.tap(find.text('Allow notifications'));
      await _pumpFrames(tester);
      expect(notifHook.callCount, 1);

      // Step 9: Head start shows DayBudget totals (19h 30m Fixed, 1h Flexible
      // Lunch, 3h 30m Available).
      expect(
        find.text('Your weekday is already 20h 30m planned'),
        findsOneWidget,
      );
      expect(find.text('Step 9 of 9'), findsOneWidget);
      expect(find.text('19h 30m'), findsOneWidget);
      expect(find.text('3h 30m'), findsWidgets);
      expect(find.text('Start Planning'), findsOneWidget);

      // Tap Start Planning -> commits & routes to /home.
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester, count: 8);

      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/home',
      );
      expect(find.text('Saba!'), findsOneWidget);
      expect(find.text('Sleep'), findsWidgets);
      expect(find.text('Getting Ready'), findsWidgets);
      expect(find.text('Work'), findsWidgets);

      // Both today (Tue) and tomorrow (Wed) have the repeating routine tasks.
      final taskRepo = container.read(taskRepositoryProvider);
      final todayTasks = await taskRepo.getDay(DateTime.utc(2026, 12, 15));
      final tomorrowTasks = await taskRepo.getDay(DateTime.utc(2026, 12, 16));
      expect(todayTasks.map((t) => t.title), containsAll(['Sleep', 'Work']));
      expect(
        tomorrowTasks.map((t) => t.title),
        containsAll(['Sleep', 'Getting Ready', 'Commute', 'Work', 'Lunch']),
      );

      // Privacy-safe analytics recorded without name or titles.
      final completedEvents = analytics.events
          .where((e) => e.event == 'onboarding_completed')
          .toList();
      expect(completedEvents, hasLength(1));
      expect(completedEvents.first.properties['sleep_duration_min'], 480);
      expect(
        completedEvents.first.properties.toString(),
        isNot(contains('Saba')),
      );
    },
  );

  testWidgets('killing app mid-flow resumes at the exact same step', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _InMemoryOnboardingRepository(store);
    final overrides = [
      authUserStreamProvider.overrideWith(
        (ref) => Stream<AuthUser?>.value(testUser),
      ),
      activePowerSyncDatabaseProvider.overrideWith(_NoOpDatabaseNotifier.new),
      onboardingRepositoryProvider.overrideWithValue(repo),
      clockProvider.overrideWithValue(clock),
      deviceTimeZoneResolverProvider.overrideWithValue(
        const FixedDeviceTimeZoneResolver('UTC'),
      ),
    ];

    // First session: advance to Step 6 via Skip and unmount completely.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await _pumpFrames(tester);

    await tester.tap(find.byKey(const Key('onboarding_skip_button')));
    await _pumpFrames(tester);
    expect(find.text('When do you usually sleep?'), findsOneWidget);

    // Unmount entire widget tree & ProviderScope (simulates app kill).
    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpFrames(tester);

    // Second session: brand-new ProviderScope pointing at the persisted store.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await _pumpFrames(tester);

    // Resumed directly at Step 6!
    expect(find.text('When do you usually sleep?'), findsOneWidget);
    expect(find.text('Step 6 of 9'), findsOneWidget);

    // Back returns to Step 5 (Labels).
    await tester.tap(find.byKey(const Key('onboarding_back_button')));
    await _pumpFrames(tester);
    expect(find.text('Give your day colour'), findsOneWidget);
  });

  testWidgets(
    'second device with synced onboarding_done=true skips onboarding',
    (tester) async {
      final now = clock.nowUtc();
      store.profiles[testUser.id] = ProfileModel(
        id: testUser.id,
        userId: testUser.id,
        displayName: 'Saba',
        timeZone: 'Asia/Kolkata',
        onboardingDone: true,
        createdAt: now,
        updatedAt: now,
      );

      final authStreamController = StreamController<AuthUser?>.broadcast();
      addTearDown(authStreamController.close);
      final fakeAuth = _FakeAuthRepository(authStreamController)
        ..emit(testUser);

      final container = ProviderContainer(
        overrides: buildAppOverrides(
          fakeAuth: fakeAuth,
          notifHook: _RecordingNotificationRequester(),
          analytics: RecordingPlanBAnalytics(),
        ),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PlanBApp(),
        ),
      );
      await _pumpFrames(tester, count: 6);

      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/home',
      );
      expect(find.text('What should we call you?'), findsNothing);
    },
  );

  testWidgets(
    'supports editing starter labels, adding custom routine task, and shows '
    'calm error banner on save failure',
    (tester) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          authUserStreamProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(testUser),
          ),
          activePowerSyncDatabaseProvider.overrideWith(
            _NoOpDatabaseNotifier.new,
          ),
          onboardingRepositoryProvider.overrideWithValue(
            _FailingOnboardingRepository(),
          ),
          deviceTimeZoneResolverProvider.overrideWithValue(
            const FixedDeviceTimeZoneResolver('UTC'),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: const OnboardingScreen(),
          ),
        ),
      );
      await _pumpFrames(tester);

      // Jump to Labels (Step 5): Next x4.
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await _pumpFrames(tester);
      }
      expect(find.text('Give your day colour'), findsOneWidget);

      // Tap "+ Add label" and create "Study".
      await tester.tap(find.byKey(const Key('onboarding_add_label_button')));
      await _pumpFrames(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_label_editor_name')),
          matching: find.byType(TextField),
        ),
        'Study',
      );
      await tester.tap(find.byKey(const Key('onboarding_label_editor_save')));
      await _pumpFrames(tester);
      expect(find.text('Study'), findsOneWidget);

      // Advance to Sleep -> Routine.
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);
      expect(find.text('What else happens every day?'), findsOneWidget);

      // Add a custom routine item.
      await tester.tap(find.byKey(const Key('onboarding_add_routine_button')));
      await _pumpFrames(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_routine_editor_title')),
          matching: find.byType(TextField),
        ),
        'Evening walk',
      );
      final saveRoutineBtn = find.byKey(
        const Key('onboarding_routine_editor_save'),
      );
      await tester.ensureVisible(saveRoutineBtn);
      await _pumpFrames(tester);
      await tester.tap(saveRoutineBtn);
      await _pumpFrames(tester, count: 8);
      expect(find.text('Evening walk'), findsOneWidget);

      // Advance to Notifications -> Not now -> Head start -> tap Start
      // Planning -> failing repo shows calm error banner without throwing.
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);
      await tester.tap(
        find.byKey(const Key('onboarding_notifications_not_now')),
      );
      await _pumpFrames(tester);
      await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
      await _pumpFrames(tester);
      expect(find.byKey(const Key('onboarding_error_banner')), findsOneWidget);
    },
  );

  testWidgets('all 9 steps render without overflow at 200% text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUserStreamProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(testUser),
          ),
          activePowerSyncDatabaseProvider.overrideWith(
            _NoOpDatabaseNotifier.new,
          ),
          onboardingRepositoryProvider.overrideWithValue(
            _InMemoryOnboardingRepository(store),
          ),
          deviceTimeZoneResolverProvider.overrideWithValue(
            const FixedDeviceTimeZoneResolver('UTC'),
          ),
        ],
        child: MaterialApp(
          theme: buildPlanBThemeData(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const OnboardingScreen(),
        ),
      ),
    );
    await _pumpFrames(tester);

    for (var step = 0; step < OnboardingStep.totalSteps; step++) {
      expect(tester.takeException(), isNull);
      if (step < OnboardingStep.totalSteps - 1) {
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await _pumpFrames(tester);
      }
    }
  });
}
