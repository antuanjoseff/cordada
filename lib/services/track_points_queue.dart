import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Punt GPS en cua pendent d'enviar al backend.
class QueuedTrackPoint {
  final int id;
  final int outingId;
  final double lat;
  final double lon;
  final double ele;
  final DateTime timestamp;

  const QueuedTrackPoint({
    required this.id,
    required this.outingId,
    required this.lat,
    required this.lon,
    required this.ele,
    required this.timestamp,
  });

  Map<String, dynamic> toApiJson() => {
        'lat': lat,
        'lon': lon,
        'ele': ele,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory QueuedTrackPoint.fromRow(Map<String, Object?> row) {
    return QueuedTrackPoint(
      id: (row['id'] as int),
      outingId: (row['outing_id'] as int),
      lat: (row['lat'] as num).toDouble(),
      lon: (row['lon'] as num).toDouble(),
      ele: (row['ele'] as num).toDouble(),
      timestamp: DateTime.parse(row['timestamp'] as String),
    );
  }
}

/// Interfície de la cua offline de punts (implementació SQLite + mock per tests).
abstract class TrackPointsQueueStore {
  Future<void> enqueuePoint({
    required int outingId,
    required double lat,
    required double lon,
    required double ele,
    required DateTime timestamp,
  });

  Future<List<int>> fetchOutingIdsWithPendingPoints();

  Future<List<QueuedTrackPoint>> fetchUnsyncedBatch({
    required int outingId,
    required int limit,
  });

  Future<void> markSynced(List<int> ids);

  Future<int> countUnsynced({int? outingId});

  Future<void> purgeSynced();
}

/// Cua offline persistent en SQLite (`pending_points`).
class SqliteTrackPointsQueue implements TrackPointsQueueStore {
  static const _dbName = 'cordada_track_sync.db';
  static const _table = 'pending_points';

  Database? _db;

  Future<Database> _getDb() async {
    if (_db != null) return _db!;
    final databasesPath = await getDatabasesPath();
    final path = p.join(databasesPath, _dbName);
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            outing_id INTEGER NOT NULL,
            lat REAL NOT NULL,
            lon REAL NOT NULL,
            ele REAL NOT NULL,
            timestamp TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE INDEX idx_pending_points_sync
          ON $_table (synced, outing_id, id)
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<void> enqueuePoint({
    required int outingId,
    required double lat,
    required double lon,
    required double ele,
    required DateTime timestamp,
  }) async {
    final db = await _getDb();
    await db.insert(_table, {
      'outing_id': outingId,
      'lat': lat,
      'lon': lon,
      'ele': ele,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'synced': 0,
    });
  }

  @override
  Future<List<int>> fetchOutingIdsWithPendingPoints() async {
    final db = await _getDb();
    final rows = await db.rawQuery(
      'SELECT DISTINCT outing_id FROM $_table WHERE synced = 0 ORDER BY outing_id ASC',
    );
    return rows.map((r) => r['outing_id'] as int).toList();
  }

  @override
  Future<List<QueuedTrackPoint>> fetchUnsyncedBatch({
    required int outingId,
    required int limit,
  }) async {
    final db = await _getDb();
    final rows = await db.query(
      _table,
      where: 'synced = 0 AND outing_id = ?',
      whereArgs: [outingId],
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(QueuedTrackPoint.fromRow).toList();
  }

  @override
  Future<void> markSynced(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _getDb();
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
      'UPDATE $_table SET synced = 1 WHERE id IN ($placeholders)',
      ids,
    );
  }

  @override
  Future<int> countUnsynced({int? outingId}) async {
    final db = await _getDb();
    final rows = outingId == null
        ? await db.rawQuery('SELECT COUNT(*) AS cnt FROM $_table WHERE synced = 0')
        : await db.rawQuery(
            'SELECT COUNT(*) AS cnt FROM $_table WHERE synced = 0 AND outing_id = ?',
            [outingId],
          );
    return (rows.first['cnt'] as int?) ?? 0;
  }

  @override
  Future<void> purgeSynced() async {
    final db = await _getDb();
    await db.delete(_table, where: 'synced = 1');
  }
}
