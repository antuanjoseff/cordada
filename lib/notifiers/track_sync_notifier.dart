import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/models/track.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/notifiers/peers_notifier.dart';
import 'package:cordada/notifiers/recording_notifier.dart';
import 'package:cordada/services/track_sync_service.dart';

class TrackSyncState {
  final int pendingCount;
  final bool isSyncing;
  final DateTime? lastSyncedAt;

  const TrackSyncState({
    this.pendingCount = 0,
    this.isSyncing = false,
    this.lastSyncedAt,
  });

  TrackSyncState copyWith({
    int? pendingCount,
    bool? isSyncing,
    DateTime? lastSyncedAt,
  }) {
    return TrackSyncState(
      pendingCount: pendingCount ?? this.pendingCount,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

final trackSyncServiceProvider = Provider<TrackSyncService>((ref) {
  final service = TrackSyncService(ref.watch(apiClientProvider));
  ref.onDispose(service.stopPeriodicSync);
  return service;
});

/// Connecta la gravació local (`trackRecordingProvider`) amb la cua offline
/// SQLite i l'enviament periòdic per blocs cap a Django.
class TrackSyncNotifier extends Notifier<TrackSyncState> {
  int _lastEnqueuedPointCount = 0;

  @override
  TrackSyncState build() {
    final service = ref.watch(trackSyncServiceProvider);

    ref.listen<Track>(trackRecordingProvider, (prev, next) {
      _handleTrackUpdate(prev, next);
    });

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.status == AuthStatus.authenticated) {
        syncNow();
      }
    });

    Future.microtask(() async {
      await refreshPendingCount();
      if (ref.read(authProvider).status == AuthStatus.authenticated) {
        await syncNow();
      }
    });

    ref.onDispose(service.stopPeriodicSync);

    return const TrackSyncState();
  }

  Future<void> _handleTrackUpdate(Track? prev, Track next) async {
    final service = ref.read(trackSyncServiceProvider);
    final activeOuting = ref.read(selectedOutingProvider);
    final broadcastEnabled = ref.read(peersProvider).broadcastEnabled;

    // Transicions d'estat de gravació
    final prevState = prev?.recordingState;
    final nextState = next.recordingState;

    if (prevState != RecordingState.recording &&
        nextState == RecordingState.recording) {
      if (prevState == RecordingState.idle) {
        _lastEnqueuedPointCount = 0;
      }
      if (broadcastEnabled) {
        service.startPeriodicSync(onCycleFinished: refreshPendingCount);
        if (activeOuting != null) {
          service.updateTrackStatus(activeOuting.id, 'en_curs');
        }
      }
    }

    // Encolar punts nous a SQLite només si la compartició està activa i hi ha sortida
    if (nextState == RecordingState.recording &&
        next.points.length > _lastEnqueuedPointCount) {
      final newPoints = next.points.sublist(_lastEnqueuedPointCount);
      _lastEnqueuedPointCount = next.points.length;

      if (broadcastEnabled && activeOuting != null) {
        for (final pt in newPoints) {
          await service.queue.enqueuePoint(
            outingId: activeOuting.id,
            lat: pt.position.latitude,
            lon: pt.position.longitude,
            ele: pt.altitude,
            timestamp: pt.timestamp,
          );
        }
        await refreshPendingCount();
      }
    }

    // En pausar: buidem cua pendent i informem l'estat al backend
    if (prevState == RecordingState.recording &&
        nextState == RecordingState.paused) {
      if (broadcastEnabled) {
        await syncNow();
        if (activeOuting != null) {
          await service.updateTrackStatus(activeOuting.id, 'pausat');
        }
      }
    }

    // En aturar: aturem temporitzador, buidem cua pendent i marquem finalitzat
    if (prevState != RecordingState.idle && nextState == RecordingState.idle) {
      service.stopPeriodicSync();
      if (broadcastEnabled) {
        await syncNow();
        if (activeOuting != null) {
          await service.updateTrackStatus(activeOuting.id, 'finalitzat');
        }
      }
      _lastEnqueuedPointCount = 0;
    }
  }

  Future<void> refreshPendingCount() async {
    final service = ref.read(trackSyncServiceProvider);
    final count = await service.queue.countUnsynced();
    state = state.copyWith(pendingCount: count, isSyncing: service.isSyncing);
  }

  Future<void> syncNow() async {
    final service = ref.read(trackSyncServiceProvider);
    state = state.copyWith(isSyncing: true);
    final result = await service.syncAllPending();
    final remaining = await service.queue.countUnsynced();
    state = state.copyWith(
      pendingCount: remaining,
      isSyncing: false,
      lastSyncedAt: result.pointsSent > 0 ? DateTime.now() : state.lastSyncedAt,
    );
  }
}

final trackSyncProvider =
    NotifierProvider<TrackSyncNotifier, TrackSyncState>(
  TrackSyncNotifier.new,
);
