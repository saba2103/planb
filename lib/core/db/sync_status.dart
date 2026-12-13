import 'package:meta/meta.dart';

/// High-level sync status surfaced in the TitleBar avatar area and `/dev/sync`.
enum SyncIndicatorState { connected, syncing, offline, error }

/// Pure Dart snapshot of PlanB's sync state (no Flutter imports).
@immutable
class SyncStatusSnapshot {
  const SyncStatusSnapshot({
    required this.indicator,
    this.connected = false,
    this.connecting = false,
    this.downloading = false,
    this.uploading = false,
    this.hasSynced = false,
    this.lastSyncedAt,
    this.errorMessage,
  });

  const SyncStatusSnapshot.offline({DateTime? lastSyncedAt})
    : this(indicator: SyncIndicatorState.offline, lastSyncedAt: lastSyncedAt);

  /// Maps raw sync flags (such as those from PowerSync's `SyncStatus`) into a
  /// calm [SyncStatusSnapshot].
  factory SyncStatusSnapshot.fromFlags({
    required bool connected,
    required bool connecting,
    required bool downloading,
    required bool uploading,
    required bool hasSynced,
    DateTime? lastSyncedAt,
    Object? uploadError,
    Object? downloadError,
  }) {
    final activeError = uploadError ?? downloadError;
    final SyncIndicatorState indicator;
    if (activeError != null) {
      indicator = SyncIndicatorState.error;
    } else if (downloading || uploading || connecting) {
      indicator = SyncIndicatorState.syncing;
    } else if (connected) {
      indicator = SyncIndicatorState.connected;
    } else {
      indicator = SyncIndicatorState.offline;
    }

    return SyncStatusSnapshot(
      indicator: indicator,
      connected: connected,
      connecting: connecting,
      downloading: downloading,
      uploading: uploading,
      hasSynced: hasSynced,
      lastSyncedAt: lastSyncedAt,
      errorMessage: activeError?.toString(),
    );
  }

  final SyncIndicatorState indicator;
  final bool connected;
  final bool connecting;
  final bool downloading;
  final bool uploading;
  final bool hasSynced;
  final DateTime? lastSyncedAt;
  final String? errorMessage;

  String get label => switch (indicator) {
    SyncIndicatorState.connected => 'Synced',
    SyncIndicatorState.syncing => 'Syncing',
    SyncIndicatorState.offline => 'Offline',
    SyncIndicatorState.error => 'Sync paused',
  };

  @override
  bool operator ==(Object other) {
    return other is SyncStatusSnapshot &&
        other.indicator == indicator &&
        other.connected == connected &&
        other.connecting == connecting &&
        other.downloading == downloading &&
        other.uploading == uploading &&
        other.hasSynced == hasSynced &&
        other.lastSyncedAt == lastSyncedAt &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(
    indicator,
    connected,
    connecting,
    downloading,
    uploading,
    hasSynced,
    lastSyncedAt,
    errorMessage,
  );
}
