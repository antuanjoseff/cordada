import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/waypoint.dart';

class GpxExporter {
  static String buildGpxFilename({String prefix = 'Cordada'}) {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$prefix-$y-$m-$d.gpx';
  }

  static String buildGpxXml(
    Track track, {
    required String name,
    List<Waypoint> waypoints = const [],
  }) {
    final buffer = StringBuffer();
    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln(
      '<gpx version="1.1" creator="Cordada" xmlns="http://www.topografix.com/GPX/1/1">',
    );

    for (final wp in waypoints) {
      buffer.writeln('  <wpt lat="${wp.lat}" lon="${wp.lon}">');
      buffer.writeln('    <name>${_escapeXml(wp.name)}</name>');
      buffer.writeln('  </wpt>');
    }

    final minLat = track.stats.minLat ?? 0.0;
    final minLon = track.stats.minLon ?? 0.0;
    final maxLat = track.stats.maxLat ?? 0.0;
    final maxLon = track.stats.maxLon ?? 0.0;
    buffer.writeln(
      '  <bounds minlat="$minLat" minlon="$minLon" maxlat="$maxLat" maxlon="$maxLon" />',
    );

    buffer.writeln('  <trk>');
    buffer.writeln('    <name>${_escapeXml(name)}</name>');
    buffer.writeln('    <trkseg>');
    for (final p in track.points) {
      final timeStr = p.timestamp.toUtc().toIso8601String();
      buffer.writeln(
        '      <trkpt lat="${p.position.latitude}" lon="${p.position.longitude}">',
      );
      buffer.writeln('        <ele>${p.altitude}</ele>');
      buffer.writeln('        <time>$timeStr</time>');
      buffer.writeln('      </trkpt>');
    }
    buffer.writeln('    </trkseg>');
    buffer.writeln('  </trk>');
    buffer.writeln('</gpx>');
    return buffer.toString();
  }

  static Future<File> writeGpxFile(
    Track track, {
    String? filename,
    List<Waypoint> waypoints = const [],
  }) async {
    final resolvedName = filename ?? buildGpxFilename();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$resolvedName');
    final xml = buildGpxXml(track, name: resolvedName, waypoints: waypoints);
    await file.writeAsString(xml);
    return file;
  }

  static Future<void> shareTrack(
    Track track, {
    String? filename,
    List<Waypoint> waypoints = const [],
  }) async {
    final file = await writeGpxFile(
      track,
      filename: filename,
      waypoints: waypoints,
    );
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'Track GPX - Cordada'),
    );
  }

  static String _escapeXml(String input) => input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
