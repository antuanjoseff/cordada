import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:permission_handler/permission_handler.dart' as perm;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cordada/models/gps_permission.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/notifiers/recording_notifier.dart';

class PermissionsNotifier extends Notifier<GpsPermissionState> {
  StreamSubscription<geo.ServiceStatus>? _serviceSub;

  @override
  GpsPermissionState build() {
    ref.onDispose(() {
      _serviceSub?.cancel();
    });

    _init();

    return const GpsPermissionState(
      hasPermission: false,
      serviceEnabled: false,
    );
  }

  Future<void> _init() async {
    await checkPermissions();
    await checkServiceStatus();

    _serviceSub = geo.Geolocator.getServiceStatusStream().listen((status) async {
      final enabled = status == geo.ServiceStatus.enabled;
      if (state.serviceEnabled == enabled) return;

      if (enabled) {
        await checkServiceStatus();
      } else {
        state = state.copyWith(serviceEnabled: false);
        final recordingState = ref.read(trackRecordingProvider).recordingState;
        if (recordingState == RecordingState.recording) {
          ref.read(trackRecordingProvider.notifier).pauseRecording();
          await setPendingRecording(true);
        }
      }
    });
  }

  Future<void> setPendingRecording(bool pending) async {
    state = state.copyWith(shouldResumeRecording: pending);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pending_rec', pending);
  }

  Future<void> consumeRecordingSignal() async {
    state = state.copyWith(shouldResumeRecording: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pending_rec');
  }

  Future<void> checkServiceStatus() async {
    final enabled = await geo.Geolocator.isLocationServiceEnabled();
    final prefs = await SharedPreferences.getInstance();
    final pendingRec = prefs.getBool('pending_rec') ?? false;

    state = state.copyWith(
      serviceEnabled: enabled,
      shouldResumeRecording: enabled && pendingRec,
    );
  }

  Future<void> checkPermissions() async {
    final statusAlways = await perm.Permission.locationAlways.status;
    final statusInUse = await perm.Permission.locationWhenInUse.status;

    state = state.copyWith(
      hasPermission: statusAlways.isGranted || statusInUse.isGranted,
    );
  }
}

final permissionsProvider =
    NotifierProvider<PermissionsNotifier, GpsPermissionState>(
  PermissionsNotifier.new,
);
