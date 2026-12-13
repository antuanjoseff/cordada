import 'package:gpx/gpx.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/models/waypoint.dart';
import 'package:cordada/utils/calculations.dart';
import 'package:cordada/utils/geo_utils.dart';

class GpxImportResult {
  final Track track;
  final List<Waypoint> waypoints;

  const GpxImportResult({required this.track, required this.waypoints});
}

class GpxImportService {
  /// Parseja un XML GPX (local o descarregat del backend Django) i retorna el
  /// [Track] i els [Waypoint] associats.
  static GpxImportResult? parseGpx(String xmlString) {
    final gpx = GpxReader().fromString(xmlString);
    if (gpx.trks.isEmpty || gpx.trks.first.trksegs.isEmpty) return null;

    final gpxPoints = gpx.trks.first.trksegs.expand((s) => s.trkpts).toList();
    if (gpxPoints.isEmpty) return null;

    final loadedPoints = <UserPosition>[];
    double accumulatedDistance = 0.0;
    double minLat = 90.0, maxLat = -90.0;
    double minLon = 180.0, maxLon = -180.0;
    double minEle = double.infinity, maxEle = -double.infinity;

    double? lastLat;
    double? lastLon;
    DateTime? lastTime;
    final baseTime = DateTime.now();

    for (int i = 0; i < gpxPoints.length; i++) {
      final p = gpxPoints[i];
      if (p.lat == null || p.lon == null) continue;

      final currentLat = p.lat!;
      final currentLon = p.lon!;
      final currentAlt = p.ele ?? 0.0;
      final normalizedTime =
          p.time?.toLocal() ?? baseTime.add(Duration(seconds: i));

      if (currentLat < minLat) minLat = currentLat;
      if (currentLat > maxLat) maxLat = currentLat;
      if (currentLon < minLon) minLon = currentLon;
      if (currentLon > maxLon) maxLon = currentLon;
      if (currentAlt < minEle) minEle = currentAlt;
      if (currentAlt > maxEle) maxEle = currentAlt;

      double segmentSpeed = 0.0;
      if (lastLat != null && lastLon != null && lastTime != null) {
        final distanceDelta = haversineDistance(
          lastLat,
          lastLon,
          currentLat,
          currentLon,
        );
        accumulatedDistance += distanceDelta;
        final dtSeconds =
            normalizedTime.difference(lastTime).inMilliseconds / 1000.0;
        if (dtSeconds > 0) {
          segmentSpeed = distanceDelta / dtSeconds;
        }
      }

      lastLat = currentLat;
      lastLon = currentLon;
      lastTime = normalizedTime;

      loadedPoints.add(
        UserPosition(
          position: LatLng(currentLat, currentLon),
          altitude: currentAlt,
          isHgtFixed: false,
          timestamp: normalizedTime,
          accuracy: 0.0,
          vAccuracy: 0.0,
          speed: segmentSpeed,
          heading: 0.0,
          satellites: p.sat ?? 0,
          distanceAtPoint: accumulatedDistance,
        ),
      );
    }

    if (loadedPoints.isEmpty) return null;

    final elevation = ElevationUtils.computeGain(
      loadedPoints.map((p) => p.altitude).toList(),
      distances: loadedPoints.map((p) => p.distanceAtPoint).toList(),
    );

    final totalDuration = loadedPoints.length >= 2
        ? loadedPoints.last.timestamp.difference(loadedPoints.first.timestamp)
        : Duration.zero;

    final stats = TrackStats(
      distance: accumulatedDistance,
      ascent: elevation.ascent,
      descent: elevation.descent,
      maxElevation: maxEle.isFinite ? maxEle : 0.0,
      minElevation: minEle.isFinite ? minEle : 0.0,
      duration: totalDuration,
      minLat: minLat,
      maxLat: maxLat,
      minLon: minLon,
      maxLon: maxLon,
    );

    final track = Track(
      points: loadedPoints,
      recordingState: RecordingState.idle,
      stats: stats,
    );

    final waypoints = <Waypoint>[];
    for (int i = 0; i < gpx.wpts.length; i++) {
      final w = gpx.wpts[i];
      if (w.lat == null || w.lon == null) continue;
      final nearestIdx = _findNearestPointIndex(loadedPoints, w.lat!, w.lon!);
      waypoints.add(
        Waypoint(
          id: 'imp_$i',
          lat: w.lat!,
          lon: w.lon!,
          name: w.name ?? 'Waypoint ${i + 1}',
          ele: w.ele,
          time: w.time?.toLocal(),
          trackIndex: nearestIdx,
          distanceAtPoint: loadedPoints[nearestIdx].distanceAtPoint,
        ),
      );
    }

    return GpxImportResult(track: track, waypoints: waypoints);
  }

  static int _findNearestPointIndex(
    List<UserPosition> points,
    double lat,
    double lon,
  ) {
    int bestIndex = 0;
    double minDist = double.infinity;
    for (int i = 0; i < points.length; i++) {
      final d = haversineDistance(
        points[i].position.latitude,
        points[i].position.longitude,
        lat,
        lon,
      );
      if (d < minDist) {
        minDist = d;
        bestIndex = i;
      }
    }
    return bestIndex;
  }
}
