import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cordada/services/api_client.dart';
import 'package:cordada/services/track_points_queue.dart';

/// Paràmetres configurables de l'enviament per blocs.
const Duration kDefaultTrackSyncInterval = Duration(seconds: 30);
const int kDefaultTrackMaxBatchSize = 100;

/// Resultat d'un cicle de sincronització.
class TrackSyncResult {
  final int pointsSent;
  final int batchesSent;
  final bool completedAll;

  const TrackSyncResult({
    required this.pointsSent,
    required this.batchesSent,
    required this.completedAll,
  });
}

/// Servei que envia periòdicament els punts acumulats a SQLite cap al backend
/// `POST /api/sortides/{id}/punts/`, dividint automàticament blocs grans en
/// sub-blocs de mida màxima [maxBatchSize].
class TrackSyncService {
  final ApiClient _api;
  final TrackPointsQueueStore queue;
  final Duration syncInterval;
  final int maxBatchSize;

  Timer? _timer;
  bool _isSyncing = false;

  TrackSyncService(
    this._api, {
    TrackPointsQueueStore? queue,
    this.syncInterval = kDefaultTrackSyncInterval,
    this.maxBatchSize = kDefaultTrackMaxBatchSize,
  }) : queue = queue ?? SqliteTrackPointsQueue();

  bool get isSyncing => _isSyncing;

  void startPeriodicSync({void Function()? onCycleFinished}) {
    _timer?.cancel();
    _timer = Timer.periodic(syncInterval, (_) async {
      await syncAllPending();
      onCycleFinished?.call();
    });
  }

  void stopPeriodicSync() {
    _timer?.cancel();
    _timer = null;
  }

  /// Buida tota la cua pendent enviant blocs de com a màxim [maxBatchSize] punts.
  /// Si falla la connexió a mig camí, conserva els blocs restants per al pròxim intent.
  Future<TrackSyncResult> syncAllPending() async {
    if (_isSyncing) {
      return const TrackSyncResult(
        pointsSent: 0,
        batchesSent: 0,
        completedAll: false,
      );
    }

    _isSyncing = true;
    int totalSent = 0;
    int totalBatches = 0;
    bool completedAll = true;

    try {
      final outingIds = await queue.fetchOutingIdsWithPendingPoints();
      for (final outingId in outingIds) {
        while (true) {
          final batch = await queue.fetchUnsyncedBatch(
            outingId: outingId,
            limit: maxBatchSize,
          );
          if (batch.isEmpty) break;

          await _api.post(
            '/sortides/$outingId/punts/',
            authenticated: true,
            body: {
              'punts': batch.map((p) => p.toApiJson()).toList(),
            },
          );

          await queue.markSynced(batch.map((p) => p.id).toList());
          totalSent += batch.length;
          totalBatches++;

          if (batch.length < maxBatchSize) {
            break;
          }
        }
      }

      if (totalSent > 0) {
        await queue.purgeSynced();
      }
    } on ApiException catch (e) {
      completedAll = false;
      debugPrint('⚠️ Sync track pausada (${e.statusCode}): ${e.message}');
    } catch (e) {
      completedAll = false;
      debugPrint('⚠️ Error inesperat sincronitzant track: $e');
    } finally {
      _isSyncing = false;
    }

    return TrackSyncResult(
      pointsSent: totalSent,
      batchesSent: totalBatches,
      completedAll: completedAll,
    );
  }

  Future<void> updateTrackStatus(int outingId, String estat) async {
    try {
      await _api.patch(
        '/sortides/$outingId/track/',
        authenticated: true,
        body: {'estat': estat},
      );
    } catch (e) {
      debugPrint('⚠️ No s\'ha pogut actualitzar estat del track ($estat): $e');
    }
  }
}
