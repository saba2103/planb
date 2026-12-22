import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/db/powersync_schema.dart';
import 'package:planb/core/db/supabase_connector.dart';
import 'package:planb/core/db/sync_status.dart';
import 'package:planb/core/time/clock.dart';
import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Default database filename used on native platforms and web OPFS/IndexedDB.
const planBDatabaseFilename = 'planb.db';

/// Resolves the platform-appropriate SQLite path for PowerSync.
///
/// On web, PowerSync uses `sqlite3.wasm` and `powersync_db.worker.js` with
/// OPFS (falling back to IndexedDB), keyed by the filename. On native
/// platforms, the SQLite file lives in application support storage.
Future<String> resolvePlanBDatabasePath({
  String filename = planBDatabaseFilename,
}) async {
  if (kIsWeb) {
    return filename;
  }
  final dir = await getApplicationSupportDirectory();
  return p.join(dir.path, filename);
}

/// Opens and initializes a [PowerSyncDatabase] configured with
/// [planBPowerSyncSchema].
Future<PowerSyncDatabase> openPlanBDatabase({String? pathOverride}) async {
  final dbPath = pathOverride ?? await resolvePlanBDatabasePath();
  final database = PowerSyncDatabase(
    schema: planBPowerSyncSchema,
    path: dbPath,
  );
  await database.initialize();
  return database;
}

/// Maps a PowerSync [SyncStatus] into PlanB's pure-Dart [SyncStatusSnapshot].
SyncStatusSnapshot mapPowerSyncStatus(SyncStatus status) {
  return SyncStatusSnapshot.fromFlags(
    connected: status.connected,
    connecting: status.connecting,
    downloading: status.downloading,
    uploading: status.uploading,
    hasSynced: status.hasSynced ?? false,
    lastSyncedAt: status.lastSyncedAt,
    uploadError: status.uploadError,
    downloadError: status.downloadError,
  );
}

/// Manages the lifecycle of PlanB's local PowerSync SQLite database across
/// sign-in, user switches, and sign-out.
class PlanBDatabaseManager {
  PlanBDatabaseManager({
    required this.config,
    this.supabaseClient,
    this.clock = const SystemClock(),
    Future<PowerSyncDatabase> Function()? openDatabase,
  }) : _openDatabase = openDatabase ?? openPlanBDatabase;

  final AppConfig config;
  final SupabaseClient? supabaseClient;
  final Clock clock;
  final Future<PowerSyncDatabase> Function() _openDatabase;

  final StreamController<SyncStatusSnapshot> _statusController =
      StreamController<SyncStatusSnapshot>.broadcast();
  StreamSubscription<SyncStatus>? _statusSubscription;

  PowerSyncDatabase? _database;
  SupabaseConnector? _connector;
  String? _activeUserId;
  SyncStatusSnapshot _currentStatus = const SyncStatusSnapshot.offline();
  bool _isDisposed = false;

  /// Serialises [openForUser] and [disconnectAndClear]. Sign-in calls
  /// [openForUser] from two places at once (the sign-in result and the auth
  /// stream); without this they each opened their own [PowerSyncDatabase] on
  /// the same file, and the status badge listened to the one that never got
  /// the sync lock, so it showed "offline" while the other one synced.
  Future<void> _queue = Future<void>.value();

  PowerSyncDatabase? get database => _database;
  String? get activeUserId => _activeUserId;
  SyncStatusSnapshot get currentStatus => _currentStatus;
  Stream<SyncStatusSnapshot> get statusStream => _statusController.stream;

  /// Ensures the local PowerSync database is open for [userId].
  ///
  /// - If a different user was previously active, clears all local rows first
  ///   via `disconnectAndClear()` so user A's rows are never visible to user B.
  /// - If `POWERSYNC_URL` is configured (non-placeholder) and a
  ///   [SupabaseClient] is available, connects PowerSync for bidirectional
  ///   sync.
  /// - If `POWERSYNC_URL` is not yet configured, keeps the local SQLite
  ///   database open in offline-first mode (and if local Supabase is available,
  ///   allows manual/upload-only queue flushes in tests and `/dev/sync`).
  Future<PowerSyncDatabase> openForUser(String userId) =>
      _serialised(() => _openForUser(userId));

  Future<PowerSyncDatabase> _openForUser(String userId) async {
    final db = await _ensureDatabaseOpen();

    if (_activeUserId == userId && _connector != null) {
      // Already open and connected for this user (e.g. the auth stream
      // re-emitting after a token refresh): keep the live connection.
      return db;
    }

    if (_activeUserId != null && _activeUserId != userId) {
      await db.disconnectAndClear();
    }
    _activeUserId = userId;

    final client = supabaseClient;
    if (client != null && config.hasPowerSyncConfig) {
      _connector = SupabaseConnector.fromClient(
        client: client,
        powerSyncEndpoint: config.powerSyncUrl,
        clock: clock,
      );
      await db.connect(connector: _connector!);
    } else if (client != null && config.hasSupabaseConfig) {
      // Local Supabase available without a hosted PowerSync instance yet:
      // connect upload-only so local offline writes still upload to local
      // Supabase Postgres once online.
      _connector = SupabaseConnector.fromClient(
        client: client,
        powerSyncEndpoint: '',
        clock: clock,
      );
      await db.connect(
        connector: ConnectRequest.uploadOnly(
          MutationUploader(_connector!.uploadData),
        ),
      );
    }

    _emitStatus(mapPowerSyncStatus(db.currentStatus));
    return db;
  }

  /// Disconnects PowerSync and wipes all local tables and upload queues.
  ///
  /// Called on sign-out so a subsequent sign-in by another user starts from a
  /// completely clean local database.
  Future<void> disconnectAndClear() => _serialised(_disconnectAndClear);

  Future<void> _disconnectAndClear() async {
    _activeUserId = null;
    _connector = null;
    final db = _database;
    if (db != null && !db.closed) {
      await db.disconnectAndClear();
    }
    _emitStatus(const SyncStatusSnapshot.offline());
  }

  /// Returns the count of pending local CRUD operations awaiting upload.
  Future<int> pendingUploadCount() async {
    final db = _database;
    if (db == null || db.closed) return 0;
    final row = await db.getOptional('SELECT count(*) AS cnt FROM ps_crud');
    return (row?['cnt'] as int?) ?? 0;
  }

  /// Manually flushes any pending CRUD transactions through [_connector]
  /// (useful for local Supabase tests and `/dev/sync`).
  Future<void> flushPendingUploads() async {
    final db = _database;
    final connector = _connector;
    if (db == null || db.closed || connector == null) return;
    while (await db.getNextCrudTransaction() != null) {
      await connector.uploadData(db);
    }
  }

  Future<T> _serialised<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<PowerSyncDatabase> _ensureDatabaseOpen() async {
    final existing = _database;
    if (existing != null && !existing.closed) {
      return existing;
    }

    final db = await _openDatabase();
    _database = db;
    await _statusSubscription?.cancel();
    _statusSubscription = db.statusStream.listen((status) {
      _emitStatus(mapPowerSyncStatus(status));
    });
    _emitStatus(mapPowerSyncStatus(db.currentStatus));
    return db;
  }

  void _emitStatus(SyncStatusSnapshot snapshot) {
    _currentStatus = snapshot;
    if (!_isDisposed && !_statusController.isClosed) {
      _statusController.add(snapshot);
    }
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await _statusSubscription?.cancel();
    _statusSubscription = null;
    final db = _database;
    _database = null;
    if (db != null && !db.closed) {
      await db.close();
    }
    await _statusController.close();
  }
}
