import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/notifiers/location_notifier.dart';
import 'package:cordada/utils/calculations.dart';

class RecordingNotifier extends Notifier<Track> {
  final IncrementalElevationGain _elevationGain = IncrementalElevationGain();
  DateTime? _recordingStartedAt;
  Duration _accumulatedMoving = Duration.zero;
  DateTime? _lastMoveTime;

  @override
  Track build() {
    ref.listen<UserPosition?>(locationProvider, (previous, next) {
      if (next == null) return;
      state = state.copyWith(
        currentPosition: next.position,
        currentHeading: next.heading,
      );
      if (state.recordingState == RecordingState.recording) {
        _addPoint(next);
      }
    });

    return Track(
      points: const [],
      recordingState: RecordingState.idle,
      stats: TrackStats(),
    );
  }

  void startRecording() {
    _elevationGain.reset();
    _recordingStartedAt = DateTime.now();
    _accumulatedMoving = Duration.zero;
    _lastMoveTime = null;
    state = Track(
      points: const [],
      recordingState: RecordingState.recording,
      stats: TrackStats(),
      currentPosition: state.currentPosition,
      currentHeading: state.currentHeading,
    );
  }

  void pauseRecording() {
    if (state.recordingState != RecordingState.recording) return;
    _lastMoveTime = null;
    state = state.copyWith(recordingState: RecordingState.paused);
  }

  void resumeRecording() {
    if (state.recordingState != RecordingState.paused) return;
    _lastMoveTime = DateTime.now();
    state = state.copyWith(recordingState: RecordingState.recording);
  }

  void stopRecording() {
    _lastMoveTime = null;
    state = state.copyWith(recordingState: RecordingState.idle);
  }

  void clearTrack() {
    _elevationGain.reset();
    _recordingStartedAt = null;
    _accumulatedMoving = Duration.zero;
    _lastMoveTime = null;
    state = Track(
      points: const [],
      recordingState: RecordingState.idle,
      stats: TrackStats(),
      currentPosition: state.currentPosition,
      currentHeading: state.currentHeading,
    );
  }

  void _addPoint(UserPosition newPoint) {
    double distance = state.stats.distance;
    if (state.points.isNotEmpty) {
      final last = state.points.last;
      final step = Geolocator.distanceBetween(
        last.position.latitude,
        last.position.longitude,
        newPoint.position.latitude,
        newPoint.position.longitude,
      );
      if (step.isFinite && step > 0.5 && step < 200) {
        distance += step;
      }
      if (_lastMoveTime != null) {
        final dt = newPoint.timestamp.difference(_lastMoveTime!);
        if (!dt.isNegative && dt.inSeconds < 60) {
          _accumulatedMoving += dt;
        }
      }
    }
    _lastMoveTime = newPoint.timestamp;

    final pointWithDistance = newPoint.copyWith(distanceAtPoint: distance);
    final gain = _elevationGain.add(pointWithDistance.altitude);

    final double lat = pointWithDistance.position.latitude;
    final double lon = pointWithDistance.position.longitude;
    final double alt = pointWithDistance.altitude;

    final double minLat = state.stats.minLat == null
        ? lat
        : (lat < state.stats.minLat! ? lat : state.stats.minLat!);
    final double maxLat = state.stats.maxLat == null
        ? lat
        : (lat > state.stats.maxLat! ? lat : state.stats.maxLat!);
    final double minLon = state.stats.minLon == null
        ? lon
        : (lon < state.stats.minLon! ? lon : state.stats.minLon!);
    final double maxLon = state.stats.maxLon == null
        ? lon
        : (lon > state.stats.maxLon! ? lon : state.stats.maxLon!);

    final double maxEle = state.points.isEmpty
        ? alt
        : (alt > state.stats.maxElevation ? alt : state.stats.maxElevation);
    final double minEle = state.points.isEmpty
        ? alt
        : (alt < state.stats.minElevation ? alt : state.stats.minElevation);

    final totalElapsed = _recordingStartedAt == null
        ? _accumulatedMoving
        : DateTime.now().difference(_recordingStartedAt!);

    final updatedStats = state.stats.copyWith(
      distance: distance,
      ascent: gain.ascent,
      descent: gain.descent,
      maxElevation: maxEle,
      minElevation: minEle,
      duration: _accumulatedMoving,
      stoppedDuration: totalElapsed > _accumulatedMoving
          ? totalElapsed - _accumulatedMoving
          : Duration.zero,
      minLat: minLat,
      maxLat: maxLat,
      minLon: minLon,
      maxLon: maxLon,
    );

    state = state.copyWith(
      points: [...state.points, pointWithDistance],
      stats: updatedStats,
    );
  }
}

final trackRecordingProvider = NotifierProvider<RecordingNotifier, Track>(
  RecordingNotifier.new,
);
