import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/db/planb_database.dart';

const _config = AppConfig(
  environment: 'staging',
  supabaseUrl: '',
  supabaseAnonKey: '',
  powerSyncUrl: '',
  posthogKey: '',
  sentryDsn: '',
  googleWebClientId: '',
  googleIosClientId: '',
);

void main() {
  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('planb_manager_test_');
    dbPath = p.join(tempDir.path, 'planb_test.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('concurrent openForUser calls open one database', () async {
    var opens = 0;
    final manager = PlanBDatabaseManager(
      config: _config,
      openDatabase: () {
        opens += 1;
        return openPlanBDatabase(pathOverride: dbPath);
      },
    );
    addTearDown(manager.dispose);

    const userId = '11111111-1111-4111-8111-111111111111';
    final results = await Future.wait([
      manager.openForUser(userId),
      manager.openForUser(userId),
    ]);

    expect(opens, 1);
    expect(identical(results[0], results[1]), isTrue);
    expect(manager.database, same(results[0]));
  });

  test('sign-out queued behind sign-in still runs in order', () async {
    final manager = PlanBDatabaseManager(
      config: _config,
      openDatabase: () => openPlanBDatabase(pathOverride: dbPath),
    );
    addTearDown(manager.dispose);

    const userId = '11111111-1111-4111-8111-111111111111';
    final open = manager.openForUser(userId);
    final clear = manager.disconnectAndClear();
    await Future.wait([open, clear]);

    expect(manager.activeUserId, isNull);
  });
}
