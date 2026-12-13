import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/services/native_gps_channel.dart';

class LocationNotifier extends Notifier<UserPosition?> {
  StreamSubscription<Map<String, dynamic>>? _gpsSub;
  bool gpsActive = false;

  @override
  UserPosition? build() {
    ref.onDispose(() {
      _gpsSub?.cancel();
    });
    return null;
  }

  Future<void> startGps({
    bool useTime = false,
    int seconds = 5,
    double meters = 5.0,
    double accuracy = 30.0,
    bool debug = false,
  }) async {
    await NativeGpsChannel.start(
      useTime: useTime,
      seconds: seconds,
      meters: meters,
      accuracy: accuracy,
      debug: debug,
    );

    if (!gpsActive) {
      _gpsSub?.cancel();
      _gpsSub = NativeGpsChannel.locationStream.listen(_onIncomingPoint);
      gpsActive = true;
    }
  }

  Future<void> stopGps() async {
    await NativeGpsChannel.stop();
    await _gpsSub?.cancel();
    _gpsSub = null;
    gpsActive = false;
    state = null;
  }

  void _onIncomingPoint(Map<String, dynamic> data) {
    final lat = (data['lat'] as num).toDouble();
    final lon = (data['lon'] as num).toDouble();
    final accuracy = (data['accuracy'] as num?)?.toDouble() ?? 0.0;
    final altitude = (data['altitude'] as num?)?.toDouble() ?? 0.0;
    final speed = (data['speed'] as num?)?.toDouble() ?? 0.0;
    final heading = (data['heading'] as num?)?.toDouble() ?? 0.0;
    final vAccuracy = (data['vAccuracy'] as num?)?.toDouble() ?? 0.0;
    final timestampMs = (data['timestamp'] as num?)?.toInt();
    final timestamp = timestampMs != null
        ? DateTime.fromMillisecondsSinceEpoch(timestampMs)
        : DateTime.now();

    state = UserPosition(
      position: LatLng(lat, lon),
      altitude: altitude,
      isHgtFixed: false,
      timestamp: timestamp,
      accuracy: accuracy,
      vAccuracy: vAccuracy,
      speed: speed,
      heading: heading,
      satellites: data['satellites'] as int? ?? 0,
      satellitesUsed: data['sat_used'] as int? ?? 0,
      satellitesInView: data['sat_view'] as int? ?? 0,
    );
  }

  Future<void> saveCurrentPositionToPrefs() async {
    final currentPos = state;
    if (currentPos == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('last_lat', currentPos.position.latitude);
    await prefs.setDouble('last_lon', currentPos.position.longitude);
  }

  Future<void> loadCachePositionFromPrefs() async {
    if (state != null) return;
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('last_lat');
    final lon = prefs.getDouble('last_lon');
    if (lat != null && lon != null && state == null) {
      state = UserPosition(
        position: LatLng(lat, lon),
        altitude: 0.0,
        isHgtFixed: false,
        timestamp: DateTime.now(),
        accuracy: 999.0,
      );
    }
  }
}

final locationProvider = NotifierProvider<LocationNotifier, UserPosition?>(
  LocationNotifier.new,
);
