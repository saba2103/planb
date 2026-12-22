import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';
import 'package:planb/features/settings/data/profile_repository.dart';
import 'package:planb/features/settings/presentation/profile_time_zone_repair.dart';
import 'package:planb/features/tasks/data/task_repository.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';
import 'package:powersync/powersync.dart';

class _TestActiveDatabase extends ActivePowerSyncDatabase {
  _TestActiveDatabase(this.db);

  final PowerSyncDatabase db;

  @override
  PowerSyncDatabase? build() => db;
}

void main() {
  const userId = '11111111-1111-4111-8111-111111111111';
  // 1:05 AM on 23 December in India.
  final clock = FixedClock(DateTime.utc(2026, 12, 22, 19, 35));
  late Directory tempDir;
  late PowerSyncDatabase db;
  late ProfileRepository profiles;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('planb_zone_repair_');
    db = await openPlanBDatabase(
      pathOverride: p.join(tempDir.path, 'planb_test.db'),
    );
    profiles = ProfileRepository(database: db, clock: clock);
  });

  tearDown(() async {
    if (!db.closed) await db.close();
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  Future<ProviderContainer> run({
    required String stored,
    required String device,
  }) async {
    await profiles.upsertProfile(
      userId: userId,
      timeZone: stored,
      onboardingDone: true,
    );
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        authDatabaseLifecycleProvider.overrideWith((ref) {}),
        authUserStreamProvider.overrideWith(
          (ref) => Stream<AuthUser?>.value(const AuthUser(id: userId)),
        ),
        activePowerSyncDatabaseProvider.overrideWith(
          () => _TestActiveDatabase(db),
        ),
        deviceTimeZoneResolverProvider.overrideWithValue(
          FixedDeviceTimeZoneResolver(device),
        ),
        homeLiveTickerEnabledProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(homeClockProvider, (_, _) {})
      ..listen(profileTimeZoneRepairProvider, (_, _) {});
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return container;
  }

  Future<String> storedZone() async =>
      (await profiles.getProfile(userId))!.timeZone;

  test('a profile stuck on UTC gets the device zone and today moves', () async {
    final container = await run(stored: 'UTC', device: 'Asia/Calcutta');

    expect(await storedZone(), 'Asia/Calcutta');
    final now = container.read(homeClockProvider);
    expect(now.date, DateTime.utc(2026, 12, 23));
    expect(now.minuteOfDay, 65);
  });

  test('the correction leaves tasks and other settings alone', () async {
    final tasks = TaskRepository(database: db, clock: clock);
    await tasks.createTask(
      userId: userId,
      title: 'Gym',
      kind: TaskKind.fixed,
      date: DateTime.utc(2026, 12, 22),
      startMinute: 420,
      durationMin: 60,
    );
    final before = await db.getAll('SELECT * FROM tasks');

    await run(stored: 'UTC', device: 'Asia/Calcutta');

    expect(await storedZone(), 'Asia/Calcutta');
    expect(await db.getAll('SELECT * FROM tasks'), before);
    expect((await profiles.getProfile(userId))!.onboardingDone, isTrue);
  });

  test('a real zone is kept when the device is somewhere else', () async {
    await run(stored: 'America/New_York', device: 'Asia/Calcutta');
    expect(await storedZone(), 'America/New_York');
  });

  test('nothing changes when the device itself is on UTC', () async {
    await run(stored: 'UTC', device: 'UTC');
    expect(await storedZone(), 'UTC');
  });

  test('a zone that arrives by sync first is not overwritten', () async {
    await profiles.upsertProfile(userId: userId, timeZone: 'Europe/Oslo');
    await profiles.replaceUnsetTimeZone(
      userId: userId,
      storedTimeZone: 'UTC',
      timeZone: 'Asia/Calcutta',
    );
    expect(await storedZone(), 'Europe/Oslo');
  });
}
