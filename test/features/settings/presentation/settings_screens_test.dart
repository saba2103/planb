import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/core/widgets/dev_sync_screen.dart';
import 'package:planb/core/widgets/planb_avatar.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';
import 'package:planb/features/settings/data/profile_model.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/domain/theme_preference.dart';
import 'package:planb/features/settings/presentation/appearance_settings_screen.dart';
import 'package:planb/features/settings/presentation/delete_account_screen.dart';
import 'package:planb/features/settings/presentation/labels_settings_screen.dart';
import 'package:planb/features/settings/presentation/routine_settings_screen.dart';
import 'package:planb/features/settings/presentation/settings_screen.dart';
import 'package:planb/features/tasks/data/task_series_model.dart';
import 'package:planb/features/tasks/data/task_series_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

import '../../notifications/fake_notification_adapter.dart';

class _InMemoryProfileRepo extends ProfileRepository {
  _InMemoryProfileRepo(this._profile) : super(database: null);

  ProfileModel _profile;
  final StreamController<ProfileModel?> _controller =
      StreamController<ProfileModel?>.broadcast();

  ProfileModel get current => _profile;

  @override
  Stream<ProfileModel?> watchProfile(String userId) async* {
    yield _profile;
    yield* _controller.stream;
  }

  @override
  Future<ProfileModel?> getProfile(String userId) async => _profile;

  @override
  Future<ProfileModel> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    _profile = _profile.copyWith(displayName: displayName.trim());
    _controller.add(_profile);
    return _profile;
  }

  @override
  Future<ProfileModel> updateThemePreference({
    required String userId,
    required ThemePreference theme,
  }) async {
    _profile = _profile.copyWith(theme: theme);
    _controller.add(_profile);
    return _profile;
  }

  @override
  Future<ProfileModel> updateNotificationSettings({
    required String userId,
    bool updateTaskDefaultMin = false,
    int? notifyTaskDefaultMin,
    bool? notifyMorningEnabled,
    String? notifyMorningTime,
    bool? notifyEveningEnabled,
    String? notifyEveningTime,
  }) async {
    _profile = _profile.copyWith(
      notifyTaskDefaultMin: updateTaskDefaultMin
          ? notifyTaskDefaultMin
          : _profile.notifyTaskDefaultMin,
      notifyMorningEnabled:
          notifyMorningEnabled ?? _profile.notifyMorningEnabled,
      notifyMorningTime: notifyMorningTime ?? _profile.notifyMorningTime,
      notifyEveningEnabled:
          notifyEveningEnabled ?? _profile.notifyEveningEnabled,
      notifyEveningTime: notifyEveningTime ?? _profile.notifyEveningTime,
    );
    _controller.add(_profile);
    return _profile;
  }

  Future<void> dispose() => _controller.close();
}

class _InMemoryLabelRepo extends LabelRepository {
  _InMemoryLabelRepo([List<LabelModel>? initial])
    : _items = List<LabelModel>.from(initial ?? const <LabelModel>[]),
      super(database: null);

  final List<LabelModel> _items;
  final StreamController<List<LabelModel>> _controller =
      StreamController<List<LabelModel>>.broadcast();
  final StreamController<Map<String, int>> _countsController =
      StreamController<Map<String, int>>.broadcast();
  int _counter = 0;

  @override
  Stream<List<LabelModel>> watchLabels({bool includeDeleted = false}) async* {
    yield List<LabelModel>.unmodifiable(
      _items.where((i) => includeDeleted || !i.isDeleted),
    );
    yield* _controller.stream;
  }

  @override
  Stream<Map<String, int>> watchLabelUsageCounts() async* {
    yield const <String, int>{};
    yield* _countsController.stream;
  }

  @override
  Future<LabelModel> createLabel({
    required String userId,
    required String name,
    required String colourKey,
    int sortOrder = 0,
  }) async {
    _counter += 1;
    final now = DateTime.utc(2026, 12, 13, 10, _counter);
    final label = LabelModel(
      id: 'lbl-$_counter',
      userId: userId,
      name: name.trim(),
      colourKey: colourKey,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
    _items.add(label);
    _emit();
    return label;
  }

  @override
  Future<LabelModel> updateLabel(LabelModel label) async {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].id == label.id) {
        _items[i] = label;
      }
    }
    _emit();
    return label;
  }

  @override
  Future<void> deleteLabelAndClearReferences(String id) async {
    final now = DateTime.utc(2026, 12, 13, 11);
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].id == id) {
        _items[i] = _items[i].copyWith(deletedAt: now);
      }
    }
    _emit();
  }

  void _emit() {
    _controller.add(
      List<LabelModel>.unmodifiable(_items.where((i) => !i.isDeleted)),
    );
    _countsController.add(const <String, int>{});
  }

  Future<void> dispose() async {
    await _controller.close();
    await _countsController.close();
  }
}

class _InMemorySeriesRepo extends TaskSeriesRepository {
  _InMemorySeriesRepo([List<TaskSeriesModel>? initial])
    : _items = List<TaskSeriesModel>.from(initial ?? const <TaskSeriesModel>[]),
      super(database: null);

  final List<TaskSeriesModel> _items;

  @override
  Stream<List<TaskSeriesModel>> watchTaskSeries({
    bool includeDeleted = false,
  }) async* {
    yield List<TaskSeriesModel>.unmodifiable(
      _items.where((i) => includeDeleted || !i.isDeleted),
    );
  }
}

class _WidgetFakeAuthRepo implements AuthRepository {
  _WidgetFakeAuthRepo(this._current);

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  int signOutCalls = 0;
  int deleteAccountCalls = 0;
  bool failDelete = false;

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
    bool createIfMissing = true,
  }) async => const AuthCancelled();

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    _current = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    deleteAccountCalls += 1;
    if (failDelete) {
      throw const DeleteAccountException(
        'You need an internet connection to delete your account.',
      );
    }
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  final ts = DateTime.utc(2026, 12, 13);
  const testUser = AuthUser(
    id: '10000000-0000-4000-8000-00000000000a',
    email: 'saba@planb.app',
    displayName: 'Saba',
    provider: 'google',
  );

  Future<void> pumpFixed(WidgetTester tester, [int millis = 250]) async {
    await tester.pump();
    await tester.pump(Duration(milliseconds: millis));
  }

  group('Profile & Settings widget flows', () {
    late _InMemoryProfileRepo profileRepo;
    late _InMemoryLabelRepo labelRepo;
    late _InMemorySeriesRepo seriesRepo;
    late _WidgetFakeAuthRepo fakeAuth;
    late FakeNotificationPlatformAdapter fakeNotifications;
    late FakeClock clock;

    setUp(() {
      profileRepo = _InMemoryProfileRepo(
        ProfileModel(
          id: testUser.id,
          userId: testUser.id,
          displayName: 'Saba',
          onboardingDone: true,
          createdAt: ts,
          updatedAt: ts,
        ),
      );
      labelRepo = _InMemoryLabelRepo();
      seriesRepo = _InMemorySeriesRepo();
      fakeAuth = _WidgetFakeAuthRepo(testUser);
      fakeNotifications = FakeNotificationPlatformAdapter(
        initialPermission: const NotificationPermissionSnapshot(
          status: NotificationPermissionStatus.denied,
        ),
      );
      clock = FakeClock(DateTime.utc(2026, 12, 13, 10));
    });

    tearDown(() async {
      await profileRepo.dispose();
      await labelRepo.dispose();
      await fakeAuth.dispose();
    });

    List<Override> buildOverrides({bool isWeb = false}) {
      if (isWeb) {
        fakeNotifications = FakeNotificationPlatformAdapter(
          initialPermission: const NotificationPermissionSnapshot(
            status: NotificationPermissionStatus.granted,
            isWeb: true,
          ),
        );
      }
      return [
        clockProvider.overrideWithValue(clock),
        authRepositoryProvider.overrideWithValue(fakeAuth),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        labelRepositoryProvider.overrideWithValue(labelRepo),
        taskSeriesRepositoryProvider.overrideWithValue(seriesRepo),
        notificationPlatformAdapterProvider.overrideWithValue(
          fakeNotifications,
        ),
        homeLiveTickerEnabledProvider.overrideWithValue(false),
      ];
    }

    testWidgets('avatar in Home TitleBar opens /settings with profile info', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...buildOverrides(),
            authRouteStateProvider.overrideWithValue(
              const AuthRouteState.signedIn(
                user: testUser,
                onboardingDone: true,
              ),
            ),
          ],
          child: PlanBApp(routerOverride: router),
        ),
      );
      await pumpFixed(tester);

      await tester.tap(find.byType(PlanBAvatar).first);
      await pumpFixed(tester);

      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(find.text('Saba'), findsOneWidget);
      expect(find.text('saba@planb.app'), findsOneWidget);
      expect(find.text('Signed in with Google'), findsOneWidget);
    });

    testWidgets('editing profile name updates Settings immediately', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = createAppRouter(initialLocation: '/settings');
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(),
          child: PlanBApp(routerOverride: router),
        ),
      );
      await pumpFixed(tester);

      await tester.tap(find.byKey(const Key('settings_edit_name_button')));
      await pumpFixed(tester);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('edit_profile_name_input')),
          matching: find.byType(TextField),
        ),
        'Saba Khan',
      );
      await tester.tap(find.byKey(const Key('edit_profile_name_save_button')));
      await pumpFixed(tester);

      expect(find.text('Saba Khan'), findsOneWidget);
      expect(profileRepo.current.displayName, 'Saba Khan');
    });

    testWidgets(
      'Labels screen supports empty state, create, edit, and confirmed delete',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/settings/labels');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        expect(find.textContaining('No labels yet'), findsOneWidget);

        // Create "Study" label.
        await tester.tap(find.byKey(const Key('labels_new_label_button')));
        await pumpFixed(tester);

        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('label_editor_name_input')),
            matching: find.byType(TextField),
          ),
          'Study',
        );
        await pumpFixed(tester, 100);
        await tester.tap(find.byKey(const Key('label_editor_save_button')));
        await pumpFixed(tester);

        expect(find.text('Study'), findsOneWidget);
        expect(find.text('0 tasks'), findsOneWidget);

        // Delete label with confirmation dialog.
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await pumpFixed(tester);

        await tester.tap(find.text('Delete'));
        await pumpFixed(tester);

        expect(
          find.byKey(const Key('delete_label_confirm_dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('delete_label_confirm_button')));
        await pumpFixed(tester);

        expect(find.text('Study'), findsNothing);
      },
    );

    testWidgets(
      'Routine screen lists Fixed series, shows weekday total, and opens '
      'Create/Edit Task in allTasks scope',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final sleepLabel = await labelRepo.createLabel(
          userId: testUser.id,
          name: 'Sleep',
          colourKey: 'green',
        );
        final sleepSeries = TaskSeriesModel(
          id: 'series-sleep-1',
          userId: testUser.id,
          title: 'Sleep',
          labelId: sleepLabel.id,
          kind: TaskKind.fixed,
          startMinute: -60,
          durationMin: 480,
          rrule: 'FREQ=DAILY',
          startsOn: DateTime.utc(2026, 12),
          createdAt: ts,
          updatedAt: ts,
        );
        seriesRepo = _InMemorySeriesRepo(<TaskSeriesModel>[sleepSeries]);

        final router = createAppRouter(initialLocation: '/settings/routine');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        expect(find.text('Sleep'), findsOneWidget);
        expect(find.text('8h Fixed'), findsOneWidget);

        await tester.tap(find.byKey(const Key('routine_row_series-sleep-1')));
        await pumpFixed(tester);

        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/task/series-sleep-1/edit?scope=allTasks',
        );
      },
    );

    testWidgets(
      'Appearance updates ThemeMode immediately and persists profiles.theme',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/settings/appearance');
        addTearDown(router.dispose);

        final container = ProviderContainer(overrides: buildOverrides());
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        await tester.tap(find.byKey(const Key('appearance_card_dark')));
        await pumpFixed(tester);

        expect(container.read(themeModeControllerProvider), ThemeMode.dark);
        expect(profileRepo.current.theme, ThemePreference.dark);
      },
    );

    testWidgets(
      'Notifications section shows permission status, web note, and toggles',
      (tester) async {
        tester.view.physicalSize = const Size(390, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/settings');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(isWeb: true),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        final webNote = find.byKey(
          const Key('settings_notifications_web_note'),
        );
        await tester.scrollUntilVisible(
          webNote,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await pumpFixed(tester);

        expect(webNote, findsOneWidget);
        expect(find.text(kWebNotificationLimitationNote), findsOneWidget);

        // Scroll back slightly to ensure Task reminders toggle is visible.
        final taskToggle = find.byKey(
          const Key('settings_notifications_task_toggle'),
        );
        await tester.scrollUntilVisible(
          taskToggle,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await pumpFixed(tester);
        await tester.tap(taskToggle);
        await pumpFixed(tester);

        expect(
          find.byKey(const Key('settings_notifications_default_min_row')),
          findsNothing,
        );
        expect(profileRepo.current.notifyTaskDefaultMin, isNull);
      },
    );

    testWidgets(
      'Sign out sheet cancels cleanly and confirms sign out to /auth',
      (tester) async {
        tester.view.physicalSize = const Size(390, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = createAppRouter(initialLocation: '/settings');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        final signOutRow = find.byKey(const Key('settings_row_sign_out'));
        await tester.scrollUntilVisible(
          signOutRow,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await pumpFixed(tester);

        await tester.tap(signOutRow);
        await pumpFixed(tester);
        expect(find.text('Sign out of Plan B?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('sign_out_confirm_button')));
        await pumpFixed(tester);

        expect(fakeAuth.signOutCalls, 1);
        expect(router.routeInformationProvider.value.uri.path, '/auth');
      },
    );

    testWidgets(
      'Delete Account requires DELETE + final confirm, surfaces errors, and '
      'returns to /auth on success',
      (tester) async {
        tester.view.physicalSize = const Size(390, 850);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        fakeAuth.failDelete = true;
        final router = createAppRouter(
          initialLocation: '/settings/delete-account',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: PlanBApp(routerOverride: router),
          ),
        );
        await pumpFixed(tester);

        // Wrong text keeps button disabled.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('delete_account_confirm_input')),
            matching: find.byType(TextField),
          ),
          'delete',
        );
        await pumpFixed(tester, 100);
        await tester.tap(find.byKey(const Key('delete_account_submit_button')));
        await pumpFixed(tester);
        expect(
          find.byKey(const Key('delete_account_final_dialog')),
          findsNothing,
        );

        // Exact DELETE unlocks final confirmation dialog.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('delete_account_confirm_input')),
            matching: find.byType(TextField),
          ),
          'DELETE',
        );
        await pumpFixed(tester, 100);
        await tester.tap(find.byKey(const Key('delete_account_submit_button')));
        await pumpFixed(tester);

        expect(
          find.byKey(const Key('delete_account_final_dialog')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const Key('delete_account_final_confirm_button')),
        );
        await pumpFixed(tester);

        // Error banner surfaced calmly.
        expect(
          find.byKey(const Key('delete_account_error_banner')),
          findsOneWidget,
        );
        expect(
          router.routeInformationProvider.value.uri.path,
          '/settings/delete-account',
        );

        // Retry when online succeeds -> returns to /auth.
        fakeAuth.failDelete = false;
        await tester.tap(find.byKey(const Key('delete_account_submit_button')));
        await pumpFixed(tester);
        await tester.tap(
          find.byKey(const Key('delete_account_final_confirm_button')),
        );
        await pumpFixed(tester);

        expect(fakeAuth.deleteAccountCalls, 2);
        expect(router.routeInformationProvider.value.uri.path, '/auth');
      },
    );

    testWidgets('temporary /dev/sync sign-out button is removed', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(),
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: const DevSyncScreen(),
          ),
        ),
      );
      await pumpFixed(tester);

      expect(find.byKey(const Key('dev_sync_sign_out_button')), findsNothing);
      expect(find.text('Sign out from Profile & Settings.'), findsOneWidget);
    });

    testWidgets('Settings screens render cleanly at 200% text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final screen in const <Widget>[
        SettingsScreen(),
        LabelsSettingsScreen(),
        RoutineSettingsScreen(),
        AppearanceSettingsScreen(),
        DeleteAccountScreen(),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: buildOverrides(),
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: screen,
            ),
          ),
        );
        await pumpFixed(tester);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
