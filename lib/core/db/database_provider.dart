import 'dart:async';

import 'package:planb/core/config/app_config_provider.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/db/supabase_client_provider.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:powersync/powersync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database_provider.g.dart';

/// Singleton manager owning the local PowerSync SQLite database lifecycle.
@Riverpod(keepAlive: true)
PlanBDatabaseManager planBDatabaseManager(Ref ref) {
  final config = ref.watch(appConfigProvider);
  final supabase = ref.watch(supabaseClientProvider);
  final clock = ref.watch(clockProvider);

  final manager = PlanBDatabaseManager(
    config: config,
    supabaseClient: supabase,
    clock: clock,
  );
  ref.onDispose(() {
    unawaited(manager.dispose());
  });
  return manager;
}

/// Exposes the currently open [PowerSyncDatabase] (or `null` when signed out
/// or before database initialization completes).
///
/// Overridable in tests with an isolated local SQLite [PowerSyncDatabase].
@Riverpod(keepAlive: true)
class ActivePowerSyncDatabase extends _$ActivePowerSyncDatabase {
  @override
  PowerSyncDatabase? build() {
    return ref.watch(planBDatabaseManagerProvider).database;
  }

  Future<PowerSyncDatabase> openForUser(String userId) async {
    final manager = ref.read(planBDatabaseManagerProvider);
    final db = await manager.openForUser(userId);
    state = db;
    return db;
  }

  Future<void> disconnectAndClear() async {
    final manager = ref.read(planBDatabaseManagerProvider);
    await manager.disconnectAndClear();
    state = null;
  }
}

/// Live stream of PlanB's sync status snapshot (connected, syncing, offline,
/// error).
@riverpod
Stream<SyncStatusSnapshot> syncStatus(Ref ref) async* {
  final manager = ref.watch(planBDatabaseManagerProvider);
  yield manager.currentStatus;
  yield* manager.statusStream;
}

/// Sync indicator state shown in the TitleBar avatar area.
///
/// Returns `null` when no user database is active (e.g. signed out or isolated
/// widget/golden tests without a session), and returns the live
/// [SyncIndicatorState] whenever a user is signed in.
@riverpod
SyncIndicatorState? titleBarSyncIndicator(Ref ref) {
  final db = ref.watch(activePowerSyncDatabaseProvider);
  if (db == null) {
    return null;
  }
  final snapshot = ref.watch(syncStatusProvider).asData?.value;
  return (snapshot ?? const SyncStatusSnapshot.offline()).indicator;
}
