import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/day_task.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_permission_explainer_dialog.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/data/onboarding_repository.dart';
import 'package:planb/features/onboarding/domain/onboarding_models.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/onboarding/presentation/onboarding_screen.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/task_dump/data/dump_task_repository.dart';
import 'package:planb/features/tasks/data/task_model.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_form_state.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:powersync/powersync.dart';

import '../fake_notification_adapter.dart';

class _NoOpDbNotifier extends ActivePowerSyncDatabase {
  @override
  PowerSyncDatabase? build() => null;

  @override
  Future<void> disconnectAndClear() async {}
}

class _MemoryOnboardingRepo extends OnboardingRepository {
  _MemoryOnboardingRepo() : super(database: null);
  OnboardingDraft? draft;

  @override
  Future<OnboardingDraft?> loadDraft(String userId) async => draft;

  @override
  Future<void> saveDraft({
    required String userId,
    required OnboardingDraft draft,
  }) async {
    this.draft = draft;
  }

  @override
  Future<void> saveProfileIdentity({
    required String userId,
    required String? displayName,
    required String timeZone,
  }) async {}
}

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this._controller, this._current);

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
  Future<void> signOut() async => emit(null);
}

class _StubTaskRepository extends TaskRepository {
  _StubTaskRepository(this._tasks) : super(database: null);
  final List<DayTask> _tasks;

  @override
  Stream<List<DayTask>> watchDay(DateTime date) => watchRange(date, date);

  @override
  Stream<List<DayTask>> watchRange(DateTime from, DateTime to) {
    final f = dateOnly(from);
    final t = dateOnly(to);
    final filtered = _tasks
        .where((task) => !task.date.isBefore(f) && !task.date.isAfter(t))
        .toList(growable: false);
    return Stream<List<DayTask>>.value(filtered);
  }

  @override
  Future<List<DayTask>> getRange(DateTime from, DateTime to) async {
    final f = dateOnly(from);
    final t = dateOnly(to);
    return _tasks
        .where((task) => !task.date.isBefore(f) && !task.date.isAfter(t))
        .toList(growable: false);
  }

  @override
  Future<TaskEditTarget?> resolveEditTarget({
    required String id,
    DateTime? occurrenceDate,
  }) async {
    for (final task in _tasks) {
      if (task.id == id) {
        return TaskEditTarget.oneOff(
          TaskModel(
            id: task.id,
            userId: 'user-1',
            title: task.title,
            kind: task.kind,
            date: task.date,
            startMinute: task.startMinute,
            durationMin: task.durationMin,
            remindOffsetMin: task.remindOffsetMin,
            createdAt: DateTime.utc(2026, 12, 15),
            updatedAt: DateTime.utc(2026, 12, 15),
          ),
        );
      }
    }
    return null;
  }
}

class _StubTodoRepository extends TodoRepository {
  _StubTodoRepository(this._todos) : super(database: null);
  final List<TodoModel> _todos;

  @override
  Stream<List<TodoModel>> watchTodos({bool includeDeleted = false}) =>
      Stream<List<TodoModel>>.value(_todos);

  @override
  Future<List<TodoModel>> getActiveTodos() async => _todos;
}

class _StubProfileRepository extends ProfileRepository {
  _StubProfileRepository(this._profile) : super(database: null);
  final ProfileModel _profile;

  @override
  Stream<ProfileModel?> watchProfile(String userId) =>
      Stream<ProfileModel?>.value(_profile);

  @override
  Future<ProfileModel?> getProfile(String userId) async => _profile;
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 5}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  const testUser = AuthUser(
    id: 'user-1',
    email: 'saba@planb.app',
    displayName: 'Saba',
  );
  final clock = FixedClock(DateTime.utc(2026, 12, 15, 8));

  group('NotificationPermissionExplainerDialog & Onboarding integration', () {
    testWidgets(
      'renders cleanly in dark mode at 200% text scale with web note and '
      '>= 44 px tap targets',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            darkTheme: buildPlanBThemeData(Brightness.dark),
            themeMode: ThemeMode.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const Scaffold(
              body: NotificationPermissionExplainerDialog(isWeb: true),
            ),
          ),
        );
        await _pumpFrames(tester);

        expect(find.text('Stay gently on track'), findsOneWidget);
        expect(find.text(kWebNotificationLimitationNote), findsOneWidget);

        final allowSize = tester.getSize(
          find.byKey(const Key('notification_explainer_allow_button')),
        );
        final notNowSize = tester.getSize(
          find.byKey(const Key('notification_explainer_not_now_button')),
        );
        expect(allowSize.height, greaterThanOrEqualTo(44));
        expect(notNowSize.height, greaterThanOrEqualTo(44));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Onboarding Notifications step (after Routine) skips OS prompt on Not '
      'now and requests permission on Allow notifications',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Case 1: User taps "Not now" -> no OS permission request.
        final adapterNotNow = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.notDetermined,
          ),
        );
        addTearDown(adapterNotNow.dispose);

        final repo1 = _MemoryOnboardingRepo()
          ..draft = OnboardingDraft.initial(displayName: 'Saba')
              .copyWith(step: OnboardingStep.routine);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('onboarding-explainer-not-now'),
            overrides: [
              clockProvider.overrideWithValue(clock),
              authUserStreamProvider.overrideWith(
                (ref) => Stream<AuthUser?>.value(testUser),
              ),
              activePowerSyncDatabaseProvider.overrideWith(_NoOpDbNotifier.new),
              onboardingRepositoryProvider.overrideWithValue(repo1),
              deviceTimeZoneResolverProvider.overrideWithValue(
                const FixedDeviceTimeZoneResolver('UTC'),
              ),
              notificationPlatformAdapterProvider.overrideWithValue(
                adapterNotNow,
              ),
            ],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const OnboardingScreen(),
            ),
          ),
        );
        await _pumpFrames(tester);

        expect(find.text('What else happens every day?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await _pumpFrames(tester);

        // R5 Notifications step explains before any OS prompt.
        expect(find.text('Want a nudge at the right moments?'), findsOneWidget);
        expect(adapterNotNow.requestPermissionCalls, 0);

        await tester.tap(
          find.byKey(const Key('onboarding_notifications_not_now')),
        );
        await _pumpFrames(tester);

        expect(adapterNotNow.requestPermissionCalls, 0);
        expect(
          find.byKey(const Key('onboarding_head_start_title')),
          findsOneWidget,
        );

        // Case 2: User taps "Allow notifications" -> OS request fired!
        final adapterAllow = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.notDetermined,
          ),
        );
        addTearDown(adapterAllow.dispose);

        final repo2 = _MemoryOnboardingRepo()
          ..draft = OnboardingDraft.initial(displayName: 'Saba')
              .copyWith(step: OnboardingStep.routine);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('onboarding-explainer-allow'),
            overrides: [
              clockProvider.overrideWithValue(clock),
              authUserStreamProvider.overrideWith(
                (ref) => Stream<AuthUser?>.value(testUser),
              ),
              activePowerSyncDatabaseProvider.overrideWith(_NoOpDbNotifier.new),
              onboardingRepositoryProvider.overrideWithValue(repo2),
              deviceTimeZoneResolverProvider.overrideWithValue(
                const FixedDeviceTimeZoneResolver('UTC'),
              ),
              notificationPlatformAdapterProvider.overrideWithValue(
                adapterAllow,
              ),
            ],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const OnboardingScreen(),
            ),
          ),
        );
        await _pumpFrames(tester);

        await tester.tap(find.byKey(const Key('onboarding_primary_cta')));
        await _pumpFrames(tester);
        expect(adapterAllow.requestPermissionCalls, 0);

        await tester.tap(find.text('Allow notifications'));
        await _pumpFrames(tester);

        expect(adapterAllow.requestPermissionCalls, 1);
        expect(
          find.byKey(const Key('onboarding_head_start_title')),
          findsOneWidget,
        );

        // Case 3: Already granted -> Allow moves on without a duplicate
        // OS prompt.
        final adapterGranted = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
          ),
        );
        addTearDown(adapterGranted.dispose);

        final repo3 = _MemoryOnboardingRepo()
          ..draft = OnboardingDraft.initial(displayName: 'Saba')
              .copyWith(step: OnboardingStep.notifications);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('onboarding-notifications-granted'),
            overrides: [
              clockProvider.overrideWithValue(clock),
              authUserStreamProvider.overrideWith(
                (ref) => Stream<AuthUser?>.value(testUser),
              ),
              activePowerSyncDatabaseProvider.overrideWith(_NoOpDbNotifier.new),
              onboardingRepositoryProvider.overrideWithValue(repo3),
              deviceTimeZoneResolverProvider.overrideWithValue(
                const FixedDeviceTimeZoneResolver('UTC'),
              ),
              notificationPlatformAdapterProvider.overrideWithValue(
                adapterGranted,
              ),
            ],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const OnboardingScreen(),
            ),
          ),
        );
        await _pumpFrames(tester);

        await tester.tap(find.text('Allow notifications'));
        await _pumpFrames(tester);
        expect(adapterGranted.requestPermissionCalls, 0);
        expect(
          find.byKey(const Key('onboarding_head_start_title')),
          findsOneWidget,
        );
      },
    );
  });

  group('Notification deep-linking & web Settings note', () {
    testWidgets(
      'tapping task, morning, and evening notifications deep-links to Task '
      'Detail, Home, and Todo (including cold-start launch payload)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final profile = ProfileModel(
          id: testUser.id,
          userId: testUser.id,
          displayName: 'Saba',
          onboardingDone: true,
          createdAt: DateTime.utc(2026, 12, 15),
          updatedAt: DateTime.utc(2026, 12, 15),
        );
        final gymTask = DayTask(
          id: 'task-gym-1',
          title: 'Gym Session',
          kind: TaskKind.fixed,
          date: DateTime.utc(2026, 12, 15),
          startMinute: 9 * 60,
          durationMin: 60,
          remindOffsetMin: 10,
        );

        // Cold-start launch payload -> Evening todo nudge -> /todo.
        final adapter = FakeNotificationPlatformAdapter(
          launchPayload: NotificationPayload.evening(
            date: DateTime.utc(2026, 12, 15),
          ),
        );
        addTearDown(adapter.dispose);

        final authController = StreamController<AuthUser?>.broadcast();
        addTearDown(authController.close);
        final fakeAuth = _FakeAuthRepo(authController, testUser);
        final router = createAppRouter();
        addTearDown(router.dispose);

        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            homeLiveTickerEnabledProvider.overrideWithValue(false),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            activePowerSyncDatabaseProvider.overrideWith(_NoOpDbNotifier.new),
            profileRepositoryProvider.overrideWithValue(
              _StubProfileRepository(profile),
            ),
            taskRepositoryProvider.overrideWithValue(
              _StubTaskRepository(<DayTask>[gymTask]),
            ),
            taskSeriesRepositoryProvider.overrideWithValue(
              TaskSeriesRepository(database: null, clock: clock),
            ),
            todoRepositoryProvider.overrideWithValue(
              _StubTodoRepository(<TodoModel>[
                TodoModel(
                  id: 'todo-1',
                  userId: testUser.id,
                  title: 'Submit expense report',
                  date: DateTime.utc(2026, 12, 15),
                  createdAt: DateTime.utc(2026, 12, 15),
                  updatedAt: DateTime.utc(2026, 12, 15),
                ),
              ]),
            ),
            dumpTaskRepositoryProvider.overrideWithValue(
              DumpTaskRepository(database: null, clock: clock),
            ),
            notificationPlatformAdapterProvider.overrideWithValue(adapter),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await _pumpFrames(tester, count: 8);

        // Cold-start evening launch navigated straight to /todo!
        expect(router.routeInformationProvider.value.uri.path, '/todo');
        expect(find.text('Submit expense report'), findsOneWidget);

        // Tap morning notification -> /home.
        adapter.emitTap(
          NotificationPayload.morning(date: DateTime.utc(2026, 12, 15)),
        );
        await _pumpFrames(tester, count: 6);
        expect(router.routeInformationProvider.value.uri.path, '/home');

        // Tap task reminder -> /task/task-gym-1?date=2026-12-15 (Task Detail).
        adapter.emitTap(
          NotificationPayload.task(
            taskId: gymTask.id,
            date: DateTime.utc(2026, 12, 15),
          ),
        );
        await _pumpFrames(tester, count: 8);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/task/task-gym-1?date=2026-12-15',
        );
        expect(find.text('Gym Session'), findsWidgets);
      },
    );

    test(
      'notificationWebNoteProvider exposes web limitation note only on web',
      () {
        final mobileAdapter = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
          ),
        );
        final webAdapter = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
            isWeb: true,
          ),
        );
        addTearDown(mobileAdapter.dispose);
        addTearDown(webAdapter.dispose);

        final mobileContainer = ProviderContainer(
          overrides: [
            notificationPlatformAdapterProvider.overrideWithValue(
              mobileAdapter,
            ),
          ],
        );
        final webContainer = ProviderContainer(
          overrides: [
            notificationPlatformAdapterProvider.overrideWithValue(webAdapter),
          ],
        );
        addTearDown(mobileContainer.dispose);
        addTearDown(webContainer.dispose);

        expect(mobileContainer.read(notificationWebNoteProvider), isNull);
        expect(
          webContainer.read(notificationWebNoteProvider),
          kWebNotificationLimitationNote,
        );
      },
    );
  });
}
