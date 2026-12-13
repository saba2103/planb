import 'package:flutter_test/flutter_test.dart';
import 'package:planb/core/db/sync_status.dart';

void main() {
  group('SyncStatusSnapshot', () {
    test('maps connected idle state', () {
      final snapshot = SyncStatusSnapshot.fromFlags(
        connected: true,
        connecting: false,
        downloading: false,
        uploading: false,
        hasSynced: true,
        lastSyncedAt: DateTime.utc(2026, 12, 13, 8),
      );

      expect(snapshot.indicator, SyncIndicatorState.connected);
      expect(snapshot.label, 'Synced');
      expect(snapshot.errorMessage, isNull);
    });

    test('maps syncing when downloading, uploading, or connecting', () {
      for (final flags in const [
        (connecting: true, downloading: false, uploading: false),
        (connecting: false, downloading: true, uploading: false),
        (connecting: false, downloading: false, uploading: true),
      ]) {
        final snapshot = SyncStatusSnapshot.fromFlags(
          connected: true,
          connecting: flags.connecting,
          downloading: flags.downloading,
          uploading: flags.uploading,
          hasSynced: false,
        );
        expect(snapshot.indicator, SyncIndicatorState.syncing);
        expect(snapshot.label, 'Syncing');
      }
    });

    test('maps offline when disconnected without error', () {
      final snapshot = SyncStatusSnapshot.fromFlags(
        connected: false,
        connecting: false,
        downloading: false,
        uploading: false,
        hasSynced: false,
      );

      expect(snapshot.indicator, SyncIndicatorState.offline);
      expect(snapshot.label, 'Offline');
    });

    test('prioritizes error state when upload or download error is set', () {
      final uploadErr = SyncStatusSnapshot.fromFlags(
        connected: true,
        connecting: false,
        downloading: false,
        uploading: true,
        hasSynced: true,
        uploadError: StateError('Upload failed'),
      );
      expect(uploadErr.indicator, SyncIndicatorState.error);
      expect(uploadErr.label, 'Sync paused');
      expect(uploadErr.errorMessage, contains('Upload failed'));

      final downloadErr = SyncStatusSnapshot.fromFlags(
        connected: false,
        connecting: false,
        downloading: false,
        uploading: false,
        hasSynced: false,
        downloadError: Exception('Stream closed'),
      );
      expect(downloadErr.indicator, SyncIndicatorState.error);
      expect(downloadErr.errorMessage, contains('Stream closed'));
    });
  });
}
