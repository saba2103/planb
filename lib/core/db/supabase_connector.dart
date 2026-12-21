import 'dart:async';

import 'package:meta/meta.dart';
import 'package:planb/core/monitoring/sentry_bootstrap.dart';
import 'package:planb/core/time/clock.dart';
import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Postgres error code prefixes that indicate a non-retryable client/schema
/// constraint failure (data exception, integrity constraint violation, or
/// insufficient privilege / RLS violation).
const _fatalPostgresPrefixes = <String>['22', '23', '42501'];

/// Columns stored as `0`/`1` integers in local SQLite that must be converted to
/// Dart `bool` values before sending to Supabase Postgres via PostgREST.
const _postgresBooleanColumns = <String>{
  'onboarding_done',
  'notify_morning_enabled',
  'notify_evening_enabled',
  'is_cancelled',
  'evening_dump_enabled',
  'new_week_prompt_enabled',
  'checkin_enabled',
  'slack_note_enabled',
};

/// Minimal session snapshot required by [SupabaseConnector.fetchCredentials].
@immutable
class SupabaseSessionSnapshot {
  const SupabaseSessionSnapshot({
    required this.accessToken,
    required this.userId,
    this.expiresAt,
  });

  final String accessToken;
  final String userId;
  final DateTime? expiresAt;
}

/// Abstraction for fetching the active Supabase Auth session (injectable for
/// unit tests).
abstract interface class SupabaseSessionSource {
  Future<SupabaseSessionSnapshot?> currentSession();
}

/// Production [SupabaseSessionSource] backed by [SupabaseClient].
class LiveSupabaseSessionSource implements SupabaseSessionSource {
  LiveSupabaseSessionSource(this._client);

  final SupabaseClient _client;

  @override
  Future<SupabaseSessionSnapshot?> currentSession() async {
    var session = _client.auth.currentSession;
    if (session == null) return null;

    if (session.isExpired) {
      final refreshed = await _client.auth.refreshSession();
      session = refreshed.session;
      if (session == null) return null;
    }

    return SupabaseSessionSnapshot(
      accessToken: session.accessToken,
      userId: session.user.id,
      expiresAt: session.expiresAt != null
          ? DateTime.fromMillisecondsSinceEpoch(
              session.expiresAt! * 1000,
              isUtc: true,
            )
          : null,
    );
  }
}

/// Abstraction for applying PowerSync CRUD operations to Supabase Postgres
/// (injectable for unit tests).
abstract interface class SupabaseCrudTransport {
  Future<void> upsert(String table, Map<String, Object?> data);

  Future<void> patch(String table, String id, Map<String, Object?> data);

  Future<void> softDelete(String table, String id, DateTime deletedAt);
}

/// Production [SupabaseCrudTransport] backed by [SupabaseClient].
class LiveSupabaseCrudTransport implements SupabaseCrudTransport {
  LiveSupabaseCrudTransport(this._client);

  final SupabaseClient _client;

  @override
  Future<void> upsert(String table, Map<String, Object?> data) async {
    await _client.from(table).upsert(data);
  }

  @override
  Future<void> patch(String table, String id, Map<String, Object?> data) async {
    await _client.from(table).update(data).eq('id', id);
  }

  @override
  Future<void> softDelete(String table, String id, DateTime deletedAt) async {
    final timestamp = deletedAt.toUtc().toIso8601String();
    await _client
        .from(table)
        .update(<String, Object?>{
          'deleted_at': timestamp,
          'updated_at': timestamp,
        })
        .eq('id', id);
  }
}

/// Converts a raw PowerSync SQLite CRUD map to Postgres-compatible JSON types
/// (notably coercing `0`/`1` integers on boolean columns into `bool`).
Map<String, Object?> normalizeCrudPayloadForPostgres(Map<String, Object?> raw) {
  final normalized = <String, Object?>{};
  for (final entry in raw.entries) {
    final key = entry.key;
    final value = entry.value;
    if (_postgresBooleanColumns.contains(key) && value != null) {
      if (value is bool) {
        normalized[key] = value;
      } else if (value is int) {
        normalized[key] = value != 0;
      } else if (value is String) {
        normalized[key] = value == '1' || value.toLowerCase() == 'true';
      } else {
        normalized[key] = value;
      }
    } else {
      normalized[key] = value;
    }
  }
  return normalized;
}

/// Returns `true` when [error] is a non-retryable Postgres constraint/RLS error
/// that should be discarded after reporting so the upload queue never stalls.
bool isFatalPostgresError(Object error) {
  if (error is PostgrestException) {
    final code = error.code;
    if (code == null) return false;
    return _fatalPostgresPrefixes.any(code.startsWith);
  }
  return false;
}

/// Connects PlanB's local PowerSync SQLite database to Supabase Auth and
/// Supabase Postgres.
class SupabaseConnector extends PowerSyncBackendConnector {
  SupabaseConnector({
    required this.powerSyncEndpoint,
    required this.sessionSource,
    required this.transport,
    this.clock = const SystemClock(),
    this.onFatalError,
  });

  factory SupabaseConnector.fromClient({
    required SupabaseClient client,
    required String powerSyncEndpoint,
    Clock clock = const SystemClock(),
  }) {
    return SupabaseConnector(
      powerSyncEndpoint: powerSyncEndpoint,
      sessionSource: LiveSupabaseSessionSource(client),
      transport: LiveSupabaseCrudTransport(client),
      clock: clock,
    );
  }

  final String powerSyncEndpoint;
  final SupabaseSessionSource sessionSource;
  final SupabaseCrudTransport transport;
  final Clock clock;
  final Future<void> Function(Object error, StackTrace stackTrace)?
  onFatalError;

  @override
  Future<PowerSyncCredentials?> fetchCredentials() async {
    if (powerSyncEndpoint.trim().isEmpty) {
      return null;
    }

    final session = await sessionSource.currentSession();
    if (session == null) {
      return null;
    }

    return PowerSyncCredentials(
      endpoint: powerSyncEndpoint,
      token: session.accessToken,
      userId: session.userId,
      expiresAt: session.expiresAt,
    );
  }

  @override
  Future<void> uploadData(PowerSyncDatabase database) async {
    final transaction = await database.getNextCrudTransaction();
    if (transaction == null) {
      return;
    }

    await uploadTransaction(transaction);
  }

  /// Applies a single [CrudTransaction] to Supabase Postgres.
  ///
  /// Exposed for unit testing against fake transactions and transports.
  @visibleForTesting
  Future<void> uploadTransaction(CrudTransaction transaction) async {
    try {
      for (final op in transaction.crud) {
        final rawData = Map<String, Object?>.from(
          op.opData ?? const <String, Object?>{},
        );
        final payload = normalizeCrudPayloadForPostgres(rawData);

        switch (op.op) {
          case UpdateType.put:
            payload['id'] = op.id;
            await transport.upsert(op.table, payload);
          case UpdateType.patch:
            if (payload.isNotEmpty) {
              await transport.patch(op.table, op.id, payload);
            }
          case UpdateType.delete:
            // PlanB is soft-delete only; translate any local delete op into a
            // remote soft-delete rather than hard deleting the row.
            await transport.softDelete(op.table, op.id, clock.nowUtc());
        }
      }

      await transaction.complete();
    } catch (error, stackTrace) {
      if (isFatalPostgresError(error)) {
        final handler = onFatalError;
        if (handler != null) {
          await handler(error, stackTrace);
        } else {
          await reportError(error, stackTrace, context: 'powersync_upload');
        }
        await transaction.complete();
        return;
      }
      rethrow;
    }
  }
}
