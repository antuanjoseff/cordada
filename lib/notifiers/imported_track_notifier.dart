import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/waypoint.dart';
import 'package:cordada/services/gpx_import_service.dart';

class PlannedRouteState {
  final Track? track;
  final List<Waypoint> waypoints;

  const PlannedRouteState({this.track, this.waypoints = const []});
}

class ImportedTrackNotifier extends Notifier<PlannedRouteState> {
  @override
  PlannedRouteState build() => const PlannedRouteState();

  bool loadFromGpxXml(String xmlString) {
    final parsed = GpxImportService.parseGpx(xmlString);
    if (parsed == null) return false;
    state = PlannedRouteState(track: parsed.track, waypoints: parsed.waypoints);
    return true;
  }

  void setRoute(Track track, {List<Waypoint> waypoints = const []}) {
    state = PlannedRouteState(track: track, waypoints: waypoints);
  }

  void clear() {
    state = const PlannedRouteState();
  }
}

final importedTrackProvider =
    NotifierProvider<ImportedTrackNotifier, PlannedRouteState>(
      ImportedTrackNotifier.new,
    );
