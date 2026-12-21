import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/analytics/analytics_consent_store.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/config/app_config.dart';
import 'package:planb/core/config/app_config_provider.dart';
import 'package:planb/core/db/database_provider.dart';
import 'package:planb/core/db/planb_database.dart';
import 'package:planb/core/db/supabase_connector.dart';
import 'package:planb/core/time/clock.dart';
import 'package:planb/core/time/clock_provider.dart';
import 'package:planb/features/auth/data/auth_repository.dart';
import 'package:planb/features/auth/domain/auth_models.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/notifications/domain/notification_payload.dart';
import 'package:planb/features/notifications/domain/notification_permission_state.dart';
import 'package:planb/features/notifications/domain/notification_platform_adapter.dart';
import 'package:planb/features/notifications/domain/planned_notification.dart';
import 'package:planb/features/notifications/presentation/notification_providers.dart';
import 'package:planb/features/onboarding/data/device_time_zone_resolver.dart';
import 'package:planb/features/onboarding/presentation/onboarding_providers.dart';

/// Deterministic test account used across CI integration tests on Android,
/// iOS, and Chrome Web.
const AuthUser kE2eTestUser = AuthUser(
  id: '00000000-0000-4000-8000-00000000e2e1',
  email: 'e2e@planb.app',
  displayName: 'E2E Planner',
  provider: 'google',
);

/// Deterministic fake auth repository for unattended CI E2E flows.
class E2eAuthRepository implements AuthRepository {
  E2eAuthRepository({this.testUser = kE2eTestUser});

  final AuthUser testUser;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> watchAuthUser() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    _currentUser = testUser;
    _controller.add(_currentUser);
    return AuthSuccess(testUser);
  }

  @override
  Future<AuthResult> signInWithApple() async {
    _currentUser = testUser;
    _controller.add(_currentUser);
    return AuthSuccess(testUser);
  }

  @override
  Future<AuthResult> signInWithEmailForDev({
    required String email,
    required String password,
    bool createIfMissing = false,
  }) async {
    _currentUser = testUser;
    _controller.add(_currentUser);
    return AuthSuccess(testUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount() async {
    await signOut();
  }

  Future<void> dispose() => _controller.close();
}

class _StaticSessionSource implements SupabaseSessionSource {
  const _StaticSessionSource(this.userId);

  final String userId;

  @override
  Future<SupabaseSessionSnapshot?> currentSession() async {
    return SupabaseSessionSnapshot(accessToken: 'e2e-token', userId: userId);
  }
}

/// Captures uploaded PowerSync CRUD operations when simulating offline->online
/// sync in integration tests.
class RecordingRemoteCrudTransport implements SupabaseCrudTransport {
  final List<({String op, String table, Map<String, Object?> data})>
  uploadedOps = <({String op, String table, Map<String, Object?> data})>[];

  @override
  Future<void> upsert(String table, Map<String, Object?> data) async {
    uploadedOps.add((op: 'upsert', table: table, data: Map.of(data)));
  }

  @override
  Future<void> patch(String table, String id, Map<String, Object?> data) async {
    uploadedOps.add((
      op: 'patch',
      table: table,
      data: <String, Object?>{'id': id, ...data},
    ));
  }

  @override
  Future<void> softDelete(String table, String id, DateTime deletedAt) async {
    uploadedOps.add((
      op: 'softDelete',
      table: table,
      data: <String, Object?>{
        'id': id,
        'deleted_at': deletedAt.toIso8601String(),
      },
    ));
  }
}

class _SilentNotificationAdapter implements NotificationPlatformAdapter {
  final StreamController<NotificationPayload> _tapController =
      StreamController<NotificationPayload>.broadcast();

  @override
  bool get isWeb => kIsWeb;

  @override
  Stream<NotificationPayload> get onNotificationTap => _tapController.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermissionSnapshot> checkPermission() async =>
      NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.granted,
        isWeb: isWeb,
      );

  @override
  Future<NotificationPermissionSnapshot> requestPermission() async =>
      NotificationPermissionSnapshot(
        status: NotificationPermissionStatus.granted,
        isWeb: isWeb,
      );

  @override
  Future<bool> openSystemNotificationSettings() async => true;

  @override
  Future<NotificationPayload?> getLaunchPayload() async => null;

  @override
  Future<List<int>> getPendingNotificationIds() async => const <int>[];

  @override
  Future<void> cancelById(int id) async {}

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool useExactAlarms,
  }) async {}

  @override
  void dispose() {
    unawaited(_tapController.close());
  }
}

class _FixedTimeZoneResolver implements DeviceTimeZoneResolver {
  const _FixedTimeZoneResolver(this.timeZone);

  final String timeZone;

  @override
  Future<String> resolveTimeZone() async => timeZone;
}

/// Container holding all live E2E test dependencies (real PowerSync SQLite DB,
/// fake auth, recording remote sync uploader, recording analytics, fixed
/// clock).
class E2eTestHarness {
  E2eTestHarness._({
    required this.authRepository,
    required this.databaseManager,
    required this.remoteTransport,
    required this.connector,
    required this.analytics,
    required this.consentStore,
    required this.clock,
    required this.config,
  });

  final E2eAuthRepository authRepository;
  final PlanBDatabaseManager databaseManager;
  final RecordingRemoteCrudTransport remoteTransport;
  final SupabaseConnector connector;
  final RecordingPlanBAnalytics analytics;
  final InMemoryAnalyticsConsentStore consentStore;
  final FixedClock clock;
  final AppConfig config;

  static Future<E2eTestHarness> create() async {
    // Monday 14 Dec 2026 at 09:30 UTC (deterministic weekday across all CIs).
    final clock = FixedClock(DateTime.utc(2026, 12, 14, 9, 30));
    const config = AppConfig(
      environment: 'staging',
      supabaseUrl: '',
      supabaseAnonKey: '',
      powerSyncUrl: '',
      posthogKey: '',
      sentryDsn: '',
      googleWebClientId: '',
      googleIosClientId: '',
    );

    final runSuffix = DateTime.now().microsecondsSinceEpoch;
    final dbFilename = 'planb_e2e_$runSuffix.db';

    final databaseManager = PlanBDatabaseManager(
      config: config,
      clock: clock,
      openDatabase: () async {
        final path = await resolvePlanBDatabasePath(filename: dbFilename);
        final db = await openPlanBDatabase(pathOverride: path);
        // Guarantee clean state on reuse.
        await db.disconnectAndClear();
        return db;
      },
    );

    final remoteTransport = RecordingRemoteCrudTransport();
    final connector = SupabaseConnector(
      powerSyncEndpoint: 'https://e2e.powersync.local',
      sessionSource: _StaticSessionSource(kE2eTestUser.id),
      transport: remoteTransport,
      clock: clock,
    );

    return E2eTestHarness._(
      authRepository: E2eAuthRepository(),
      databaseManager: databaseManager,
      remoteTransport: remoteTransport,
      connector: connector,
      analytics: RecordingPlanBAnalytics(
        initiallyEnabled: false,
        respectConsentToggle: true,
      ),
      consentStore: InMemoryAnalyticsConsentStore(),
      clock: clock,
      config: config,
    );
  }

  List<Override> buildOverrides() {
    return <Override>[
      appConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(clock),
      authRepositoryProvider.overrideWithValue(authRepository),
      planBDatabaseManagerProvider.overrideWithValue(databaseManager),
      analyticsConsentStoreProvider.overrideWithValue(consentStore),
      planBAnalyticsProvider.overrideWithValue(analytics),
      homeLiveTickerEnabledProvider.overrideWithValue(false),
      deviceTimeZoneResolverProvider.overrideWithValue(
        const _FixedTimeZoneResolver('UTC'),
      ),
      notificationPlatformAdapterProvider.overrideWithValue(
        _SilentNotificationAdapter(),
      ),
    ];
  }

  /// Flushes every queued local `ps_crud` transaction through [connector] into
  /// [remoteTransport], proving real offline-to-online SQLite sync.
  Future<int> flushOfflineQueueToRemote() async {
    final db = databaseManager.database;
    if (db == null || db.closed) return 0;
    final before = await databaseManager.pendingUploadCount();
    while (await db.getNextCrudTransaction() != null) {
      await connector.uploadData(db);
    }
    return before;
  }

  Future<void> dispose() async {
    await databaseManager.disconnectAndClear();
    await databaseManager.dispose();
    await authRepository.dispose();
  }
}

/// Pumps fixed frames until [finder] matches at least one widget or [timeout]
/// elapses (never uses `pumpAndSettle`, safe with streams and timers).
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  expect(
    finder,
    findsWidgets,
    reason: 'Timed out waiting for $finder. ${describeVisibleText()}',
  );
}

/// Lists the on-screen text so a CI timeout shows where the flow stopped.
String describeVisibleText() {
  final texts = find
      .byType(Text)
      .hitTestable()
      .evaluate()
      .map((element) => (element.widget as Text).data)
      .whereType<String>()
      .toList();
  return 'On screen: $texts';
}

/// Pumps fixed frames until [condition] returns `true` or [timeout] elapses.
Future<void> pumpUntilCondition(
  WidgetTester tester,
  Future<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (await condition()) {
      return;
    }
  }
  fail('Timed out waiting for async condition. ${describeVisibleText()}');
}

/// Pumps fixed frames until [finder] matches nothing or [timeout] elapses.
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder to close. ${describeVisibleText()}');
}

/// Scrolls [target] into view (if inside a scrollable), waits until it can
/// receive taps and has stopped moving, then taps it.
///
/// A sheet's contents exist from its first frame, while it is still sliding in
/// from off screen. Tapping then misses on slow devices.
Future<void> tapVisible(
  WidgetTester tester,
  Finder target, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  await pumpUntilFound(tester, target);
  await tester.ensureVisible(target.first);

  final hittable = target.hitTestable();
  final end = DateTime.now().add(timeout);
  Offset? previous;
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 60));
    final current = hittable.evaluate().isEmpty
        ? null
        : tester.getCenter(hittable.first);
    if (current != null && current == previous) {
      await tester.tapAt(current);
      await tester.pump(const Duration(milliseconds: 250));
      return;
    }
    previous = current;
  }
  fail('Timed out waiting to tap $target. ${describeVisibleText()}');
}

/// Enters text into a [TextField] inside [target] (either the field itself or
/// an ancestor wrapper like `PlanBTextInput`).
Future<void> enterTextInField(
  WidgetTester tester,
  Finder target,
  String text,
) async {
  await pumpUntilFound(tester, target);
  final editable = find.descendant(
    of: target.first,
    matching: find.byType(EditableText),
  );
  final resolved = editable.evaluate().isNotEmpty
      ? editable.first
      : target.first;
  await tester.ensureVisible(resolved);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(resolved, warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.enterText(resolved, text);
  await tester.pump(const Duration(milliseconds: 150));
}
