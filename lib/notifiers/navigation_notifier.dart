import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:cordada/models/navigation_state.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/notifiers/imported_track_notifier.dart';
import 'package:cordada/notifiers/location_notifier.dart';
import 'package:cordada/services/navigation_sounds.dart';
import 'package:cordada/services/track_navigation_engine.dart';
import 'package:cordada/utils/geo_utils.dart';

class NavigationNotifier extends Notifier<NavigationState> {
  final TrackNavigationEngine _engine = TrackNavigationEngine();
  final NavigationSounds sounds = NavigationSounds();

  bool _wasOffTrack = false;
  bool _endOfTrackPlayed = false;

  @override
  NavigationState build() {
    ref.listen<UserPosition?>(locationProvider, (previous, next) {
      if (next == null || !state.isFollowing || state.isPaused) return;
      _evaluatePosition(next.position);
    });

    return NavigationState(
      isFollowing: false,
      isPaused: false,
      isOffTrack: false,
      distanceToTrackLine: 0.0,
      showOffTrackSnackbar: false,
      showBackOnTrackSnackbar: false,
      showEndOfTrackSnackbar: false,
      showReverseTrackDialog: false,
      mode: FollowMode.notFollowing,
    );
  }

  void startFollowing() {
    final planned = ref.read(importedTrackProvider);
    final route = planned.track;
    if (route == null || route.points.isEmpty) return;

    _engine.configure(track: route, waypoints: planned.waypoints);
    _wasOffTrack = false;
    _endOfTrackPlayed = false;

    state = state.copyWith(
      isFollowing: true,
      isPaused: false,
      isOffTrack: false,
      mode: FollowMode.onTrack,
    );
  }

  void pauseFollowing() {
    if (!state.isFollowing) return;
    state = state.copyWith(isPaused: true);
  }

  void resumeFollowing() {
    if (!state.isFollowing) return;
    state = state.copyWith(isPaused: false);
  }

  void stopFollowing() {
    _engine.resetProgress();
    _wasOffTrack = false;
    _endOfTrackPlayed = false;
    state = state.copyWith(
      isFollowing: false,
      isPaused: false,
      isOffTrack: false,
      distanceToTrackLine: 0.0,
      showOffTrackSnackbar: false,
      showBackOnTrackSnackbar: false,
      showEndOfTrackSnackbar: false,
      showReverseTrackDialog: false,
      mode: FollowMode.notFollowing,
    );
  }

  void _evaluatePosition(LatLng userPos) {
    final route = ref.read(importedTrackProvider).track;
    if (route == null || route.points.length < 2) return;

    final distToTrack = distanceToTrack(userPos, route.coordinates);
    final offTrack = distToTrack > 35.0;
    final backOnTrack = !offTrack && _wasOffTrack && distToTrack < 15.0;

    if (offTrack && !_wasOffTrack) {
      _wasOffTrack = true;
      sounds.playOffTrackSound();
    } else if (backOnTrack) {
      _wasOffTrack = false;
      sounds.playBackOnTrackSound();
    }

    final distToEnd = distanceInMeters(userPos, route.points.last.position);
    final reachedEnd = distToEnd <= 20.0;
    if (reachedEnd && !_endOfTrackPlayed) {
      _endOfTrackPlayed = true;
      sounds.playEndTrackSound();
    }

    state = state.copyWith(
      isOffTrack: offTrack,
      distanceToTrackLine: distToTrack,
      mode: offTrack ? FollowMode.offTrack : FollowMode.onTrack,
      showOffTrackSnackbar: offTrack,
      showBackOnTrackSnackbar: backOnTrack,
      showEndOfTrackSnackbar: reachedEnd,
    );
  }
}

final navigationProvider =
    NotifierProvider<NavigationNotifier, NavigationState>(
      NavigationNotifier.new,
    );
