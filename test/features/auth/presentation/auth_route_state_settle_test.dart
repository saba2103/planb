import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/domain/auth_route_state.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:powersync/powersync.dart';

class _TestActiveDatabase extends ActivePowerSyncDatabase {
  @override
  PowerSyncDatabase? build() => null;

  // ignore: use_setters_to_change_properties, mirrors openForUser.
  void open(PowerSyncDatabase db) => state = db;
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  late Directory tempDir;
  late PowerSyncDatabase db;
  final clock = FixedClock(DateTime.utc(2026, 12, 22, 9));

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('planb_route_state_');
    db = await openPlanBDatabase(
      pathOverride: p.join(tempDir.path, 'planb_test.db'),
    );
    final repo = ProfileRepository(database: db, clock: clock);
    await repo.upsertProfile(userId: userId, timeZone: 'Asia/Kolkata');
    await repo.setOnboardingDone(userId: userId, done: true);
  });

  tearDown(() async {
    if (!db.closed) await db.close();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test(
    'returning user never routes to onboarding while the database opens',
    () async {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          authDatabaseLifecycleProvider.overrideWith((ref) {}),
          authUserStreamProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(const AuthUser(id: userId)),
          ),
          activePowerSyncDatabaseProvider.overrideWith(_TestActiveDatabase.new),
        ],
      );
      addTearDown(container.dispose);

      final states = <AuthRouteState>[];
      // The app shell reads the profile before the database is open, which
      // caches a `null` profile.
      container
        ..listen<AuthRouteState>(
          authRouteStateProvider,
          (_, next) => states.add(next),
          fireImmediately: true,
        )
        ..listen(currentProfileProvider, (_, _) {});
      await pumpEventQueue();

      (container.read(
        activePowerSyncDatabaseProvider.notifier,
      ) as _TestActiveDatabase).open(db);
      for (var i = 0; i < 50; i++) {
        await pumpEventQueue();
        final last = states.last;
        if (last.status == AuthStatus.signedIn && last.onboardingDone) break;
      }

      expect(states.last.status, AuthStatus.signedIn);
      expect(states.last.onboardingDone, isTrue);
      expect(
        states.where(
          (s) => s.status == AuthStatus.signedIn && !s.onboardingDone,
        ),
        isEmpty,
        reason:
            'a transient "onboarding not done" bounces /home -> '
            '/onboarding -> /home and mounts the tab shell twice',
      );
    },
  );

  test('editing a setting while signed in never leaves signedIn', () async {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        authDatabaseLifecycleProvider.overrideWith((ref) {}),
        authUserStreamProvider.overrideWith(
          (ref) => Stream<AuthUser?>.value(const AuthUser(id: userId)),
        ),
        activePowerSyncDatabaseProvider.overrideWith(_TestActiveDatabase.new),
      ],
    );
    addTearDown(container.dispose);
    (container.read(
      activePowerSyncDatabaseProvider.notifier,
    ) as _TestActiveDatabase).open(db);

    final states = <AuthRouteState>[];
    container.listen<AuthRouteState>(
      authRouteStateProvider,
      (_, next) => states.add(next),
      fireImmediately: true,
    );
    for (var i = 0; i < 50; i++) {
      await pumpEventQueue();
      if (states.last.status == AuthStatus.signedIn) break;
    }
    expect(states.last.onboardingDone, isTrue);
    states.clear();

    // A settings edit writes the profile row; the watch stream emits new
    // data without a reload, so the router never sees loading.
    await ProfileRepository(
      database: db,
      clock: clock,
    ).updateDisplayName(userId: userId, displayName: 'Saba Edited');
    for (var i = 0; i < 20; i++) {
      await pumpEventQueue();
    }

    expect(
      states.where((s) => s.status != AuthStatus.signedIn || !s.onboardingDone),
      isEmpty,
    );
    expect(
      computeAuthRedirect(
        location: '/settings',
        authState: const AuthRouteState.loading(),
      ),
      isNull,
      reason: 'even a loading state keeps the current route',
    );
  });
}
