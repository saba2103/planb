import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/supabase_connector.dart';
import 'package:planb/core/time/clock.dart';
import 'package:powersync/powersync.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSessionSource implements SupabaseSessionSource {
  _FakeSessionSource(this.session);

  SupabaseSessionSnapshot? session;

  @override
  Future<SupabaseSessionSnapshot?> currentSession() async => session;
}

class _RecordedOp {
  _RecordedOp(this.kind, this.table, this.id, this.data);

  final String kind;
  final String table;
  final String? id;
  final Map<String, Object?>? data;
}

class _FakeCrudTransport implements SupabaseCrudTransport {
  final List<_RecordedOp> ops = <_RecordedOp>[];
  Exception? errorToThrow;

  @override
  Future<void> upsert(String table, Map<String, Object?> data) async {
    if (errorToThrow != null) throw errorToThrow!;
    ops.add(_RecordedOp('upsert', table, data['id'] as String?, data));
  }

  @override
  Future<void> patch(String table, String id, Map<String, Object?> data) async {
    if (errorToThrow != null) throw errorToThrow!;
    ops.add(_RecordedOp('patch', table, id, data));
  }

  @override
  Future<void> softDelete(String table, String id, DateTime deletedAt) async {
    if (errorToThrow != null) throw errorToThrow!;
    ops.add(
      _RecordedOp('softDelete', table, id, <String, Object?>{
        'deleted_at': deletedAt.toUtc().toIso8601String(),
      }),
    );
  }
}

void main() {
  group('SupabaseConnector', () {
    final fixedNow = DateTime.utc(2026, 12, 13, 10, 30);

    test('fetchCredentials returns null when signed out', () async {
      final connector = SupabaseConnector(
        powerSyncEndpoint: 'https://staging.powersync.example.com',
        sessionSource: _FakeSessionSource(null),
        transport: _FakeCrudTransport(),
        clock: FixedClock(fixedNow),
      );

      expect(await connector.fetchCredentials(), isNull);
    });

    test('fetchCredentials returns null when endpoint is empty', () async {
      final connector = SupabaseConnector(
        powerSyncEndpoint: '',
        sessionSource: _FakeSessionSource(
          const SupabaseSessionSnapshot(
            accessToken: 'jwt-token',
            userId: 'user-1',
          ),
        ),
        transport: _FakeCrudTransport(),
        clock: FixedClock(fixedNow),
      );

      expect(await connector.fetchCredentials(), isNull);
    });

    test(
      'fetchCredentials returns PowerSyncCredentials when signed in',
      () async {
        final expiry = DateTime.utc(2026, 12, 13, 11, 30);
        final connector = SupabaseConnector(
          powerSyncEndpoint: 'https://staging.powersync.example.com',
          sessionSource: _FakeSessionSource(
            SupabaseSessionSnapshot(
              accessToken: 'jwt-token',
              userId: 'user-1',
              expiresAt: expiry,
            ),
          ),
          transport: _FakeCrudTransport(),
          clock: FixedClock(fixedNow),
        );

        final creds = await connector.fetchCredentials();
        expect(creds, isNotNull);
        expect(creds!.endpoint, 'https://staging.powersync.example.com');
        expect(creds.token, 'jwt-token');
        expect(creds.userId, 'user-1');
        expect(creds.expiresAt, expiry);
      },
    );

    test(
      'uploadTransaction applies put (upsert), patch, and delete (softDelete) '
      'and converts SQLite integer booleans to Postgres bools',
      () async {
        final transport = _FakeCrudTransport();
        final connector = SupabaseConnector(
          powerSyncEndpoint: 'https://staging.powersync.example.com',
          sessionSource: _FakeSessionSource(null),
          transport: transport,
          clock: FixedClock(fixedNow),
        );

        var completed = false;
        final tx = CrudTransaction(
          transactionId: 1,
          crud: <CrudEntry>[
            CrudEntry(
              1,
              UpdateType.put,
              'profiles',
              'user-1',
              1,
              <String, dynamic>{
                'user_id': 'user-1',
                'onboarding_done': 1,
                'notify_morning_enabled': 0,
                'notify_evening_enabled': 1,
                'evening_dump_enabled': 0,
                'new_week_prompt_enabled': 1,
                'checkin_enabled': 0,
                'slack_note_enabled': 1,
              },
            ),
            CrudEntry(
              2,
              UpdateType.patch,
              'tasks',
              'task-1',
              1,
              <String, dynamic>{'title': 'Updated Task', 'is_cancelled': 1},
            ),
            CrudEntry(3, UpdateType.delete, 'labels', 'label-1', 1, null),
          ],
          complete: ({writeCheckpoint}) async {
            completed = true;
          },
        );

        await connector.uploadTransaction(tx);

        expect(completed, isTrue);
        expect(transport.ops, hasLength(3));

        expect(transport.ops[0].kind, 'upsert');
        expect(transport.ops[0].table, 'profiles');
        expect(transport.ops[0].data?['id'], 'user-1');
        expect(transport.ops[0].data?['onboarding_done'], isTrue);
        expect(transport.ops[0].data?['notify_morning_enabled'], isFalse);
        expect(transport.ops[0].data?['notify_evening_enabled'], isTrue);
        expect(transport.ops[0].data?['evening_dump_enabled'], isFalse);
        expect(transport.ops[0].data?['new_week_prompt_enabled'], isTrue);
        expect(transport.ops[0].data?['checkin_enabled'], isFalse);
        expect(transport.ops[0].data?['slack_note_enabled'], isTrue);

        expect(transport.ops[1].kind, 'patch');
        expect(transport.ops[1].table, 'tasks');
        expect(transport.ops[1].id, 'task-1');
        expect(transport.ops[1].data?['is_cancelled'], isTrue);

        expect(transport.ops[2].kind, 'softDelete');
        expect(transport.ops[2].table, 'labels');
        expect(transport.ops[2].id, 'label-1');
        expect(
          transport.ops[2].data?['deleted_at'],
          fixedNow.toIso8601String(),
        );
      },
    );

    test('uploadTransaction discards fatal Postgres constraint errors after '
        'reporting so the queue does not stall', () async {
      final transport = _FakeCrudTransport()
        ..errorToThrow = const PostgrestException(
          message: 'violates check constraint',
          code: '23514',
        );
      Object? reportedError;

      final connector = SupabaseConnector(
        powerSyncEndpoint: 'https://staging.powersync.example.com',
        sessionSource: _FakeSessionSource(null),
        transport: transport,
        clock: FixedClock(fixedNow),
        onFatalError: (error, _) async {
          reportedError = error;
        },
      );

      var completed = false;
      final tx = CrudTransaction(
        transactionId: 2,
        crud: <CrudEntry>[
          CrudEntry(1, UpdateType.put, 'labels', 'label-bad', 2, const {
            'colour_key': '#FF0000',
          }),
        ],
        complete: ({writeCheckpoint}) async {
          completed = true;
        },
      );

      await connector.uploadTransaction(tx);

      expect(completed, isTrue);
      expect(reportedError, isA<PostgrestException>());
    });

    test('uploadTransaction rethrows transient errors without completing '
        'transaction so PowerSync retries automatically', () async {
      final transport = _FakeCrudTransport()
        ..errorToThrow = Exception('Network offline');

      final connector = SupabaseConnector(
        powerSyncEndpoint: 'https://staging.powersync.example.com',
        sessionSource: _FakeSessionSource(null),
        transport: transport,
        clock: FixedClock(fixedNow),
      );

      var completed = false;
      final tx = CrudTransaction(
        transactionId: 3,
        crud: <CrudEntry>[
          CrudEntry(1, UpdateType.put, 'labels', 'label-1', 3, const {
            'name': 'Work',
            'colour_key': 'blue',
          }),
        ],
        complete: ({writeCheckpoint}) async {
          completed = true;
        },
      );

      await expectLater(
        () => connector.uploadTransaction(tx),
        throwsA(isA<Exception>()),
      );
      expect(completed, isFalse);
    });
  });
}
