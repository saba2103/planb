import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/app.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/router/app_router.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/widgets/dev_sync_screen.dart';
import 'package:planb/core/widgets/planb_title_bar.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/settings/data/label_model.dart';
import 'package:planb/features/settings/data/label_repository.dart';

class _InMemoryLabelRepository extends LabelRepository {
  _InMemoryLabelRepository() : super(database: null);

  final List<LabelModel> _items = <LabelModel>[];
  final StreamController<List<LabelModel>> _controller =
      StreamController<List<LabelModel>>.broadcast();
  int _counter = 0;

  @override
  Stream<List<LabelModel>> watchLabels({bool includeDeleted = false}) async* {
    yield _snapshot(includeDeleted: includeDeleted);
    yield* _controller.stream.map(
      (_) => _snapshot(includeDeleted: includeDeleted),
    );
  }

  List<LabelModel> _snapshot({required bool includeDeleted}) => _items
      .where((item) => includeDeleted || !item.isDeleted)
      .toList(growable: false);

  @override
  Future<LabelModel> createLabel({
    required String userId,
    required String name,
    required String colourKey,
    int sortOrder = 0,
  }) async {
    _counter += 1;
    final now = DateTime.utc(2026, 12, 13, 9, _counter);
    final label = LabelModel(
      id: '00000000-0000-4000-8000-${_counter.toString().padLeft(12, '0')}',
      userId: userId,
      name: name.trim(),
      colourKey: colourKey,
      sortOrder: sortOrder,
      createdAt: now,
      updatedAt: now,
    );
    _items.add(label);
    _controller.add(_snapshot(includeDeleted: false));
    return label;
  }

  @override
  Future<void> softDeleteLabel(String id) async {
    final now = DateTime.utc(2026, 12, 13, 10);
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].id == id) {
        _items[i] = _items[i].copyWith(deletedAt: now, updatedAt: now);
      }
    }
    _controller.add(_snapshot(includeDeleted: false));
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  group('TitleBar sync status indicator', () {
    testWidgets('shows subtle sync dot for all 4 states and hides when null', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: const Scaffold(body: PlanBTitleBar.brand()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planb_sync_status_dot')), findsNothing);

      for (final state in SyncIndicatorState.values) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: Scaffold(
                body: PlanBTitleBar.brand(syncStateOverride: state),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('planb_sync_status_dot')), findsOneWidget);
      }
    });
  });

  group('appRouterProvider auth redirects', () {
    const testUser = AuthUser(
      id: '11111111-1111-4111-8111-111111111111',
      email: 'saba@planb.app',
      displayName: 'Saba',
    );

    testWidgets('redirects signed-out user to /auth', (tester) async {
      final container = ProviderContainer(
        overrides: [
          authRouteStateProvider.overrideWithValue(
            const AuthRouteState.signedOut(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PlanBApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/auth',
      );
    });

    testWidgets(
      'redirects signed-in user with onboardingDone=false to /onboarding',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            authRouteStateProvider.overrideWithValue(
              const AuthRouteState.signedIn(
                user: testUser,
                onboardingDone: false,
              ),
            ),
            authUserStreamProvider.overrideWith(
              (ref) => Stream<AuthUser?>.value(testUser),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const PlanBApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('What should we call you?'), findsOneWidget);
        expect(
          container
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/onboarding',
        );
      },
    );

    testWidgets('routes signed-in user with onboardingDone=true to /home', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          authRouteStateProvider.overrideWithValue(
            const AuthRouteState.signedIn(user: testUser, onboardingDone: true),
          ),
          homeLiveTickerEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PlanBApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Plan B'), findsOneWidget);
      expect(
        container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/home',
      );
    });
  });

  group('DevSyncScreen', () {
    const testUser = AuthUser(
      id: '11111111-1111-4111-8111-111111111111',
      email: 'saba@planb.app',
      displayName: 'Saba',
    );

    testWidgets(
      'lists empty state, adds a label, shows it live, and soft-deletes it',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeLabels = _InMemoryLabelRepository();
        addTearDown(fakeLabels.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              labelRepositoryProvider.overrideWithValue(fakeLabels),
              authUserStreamProvider.overrideWith(
                (ref) => Stream<AuthUser?>.value(testUser),
              ),
              syncStatusProvider.overrideWith(
                (ref) => Stream<SyncStatusSnapshot>.value(
                  const SyncStatusSnapshot.offline(),
                ),
              ),
            ],
            child: MaterialApp(
              theme: buildPlanBThemeData(Brightness.light),
              home: const DevSyncScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sync Status: Offline'), findsOneWidget);
        expect(
          find.text(
            'No labels yet. Add a label above to verify offline SQLite writes.',
          ),
          findsOneWidget,
        );

        // Add a label via the debug screen input.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('dev_sync_label_input')),
            matching: find.byType(TextField),
          ),
          'Focus Work',
        );
        await tester.tap(find.byKey(const Key('dev_sync_add_label_button')));
        await tester.pumpAndSettle();

        expect(find.text('Focus Work'), findsOneWidget);

        // Scroll to the delete button if needed and soft-delete the label.
        final deleteIcon = find.byIcon(Icons.delete_outline_rounded);
        await tester.ensureVisible(deleteIcon);
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        expect(find.text('Focus Work'), findsNothing);
      },
    );

    testWidgets('shows sync error state cleanly', (tester) async {
      final fakeLabels = _InMemoryLabelRepository();
      addTearDown(fakeLabels.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            labelRepositoryProvider.overrideWithValue(fakeLabels),
            authUserStreamProvider.overrideWith(
              (ref) => Stream<AuthUser?>.value(testUser),
            ),
            syncStatusProvider.overrideWith(
              (ref) => Stream<SyncStatusSnapshot>.value(
                const SyncStatusSnapshot(
                  indicator: SyncIndicatorState.error,
                  errorMessage: 'Network unreachable',
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: buildPlanBThemeData(Brightness.light),
            home: const DevSyncScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sync Status: Sync paused'), findsOneWidget);
      expect(find.text('Last error: Network unreachable'), findsOneWidget);
    });
  });
}
