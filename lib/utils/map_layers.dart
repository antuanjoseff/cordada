import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/theme/app_colors.dart';

class GroupMemberMarker {
  final String userId;
  final String displayName;
  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  const GroupMemberMarker({
    required this.userId,
    required this.displayName,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
  });
}

Future<void> _safeMapAdd(
  MapLibreMapController controller,
  Future<void> Function() action,
  String what, {
  bool Function()? isCurrent,
  bool checkLayerExists = true,
}) async {
  try {
    if (isCurrent?.call() == false) return;
    if (checkLayerExists) {
      final existingLayers = (await controller.getLayerIds()).cast<String>();
      if (isCurrent?.call() == false) return;
      if (existingLayers.contains(what)) return;
    }
    await action();
  } on PlatformException catch (e) {
    if (!(e.message ?? '').contains('already exists')) {
      debugPrint("⚠️ No s'ha pogut donar d'alta $what: ${e.message}");
    }
  } catch (e) {
    debugPrint("⚠️ Error inesperat donant d'alta $what: $e");
  }
}

Future<void> _safeAddGeoJsonSource(
  MapLibreMapController controller,
  String sourceId,
  Map<String, dynamic> data, {
  bool Function()? isCurrent,
}) async {
  try {
    if (isCurrent?.call() == false) return;
    final existingSources = await controller.getSourceIds();
    if (isCurrent?.call() == false) return;
    if (existingSources.contains(sourceId)) return;
    await controller.addSource(sourceId, GeojsonSourceProperties(data: data));
  } on PlatformException catch (e) {
    if (!(e.message ?? '').contains('already exists')) {
      debugPrint("⚠️ No s'ha pogut donar d'alta $sourceId: ${e.message}");
    }
  } catch (e) {
    debugPrint("⚠️ Error inesperat donant d'alta $sourceId: $e");
  }
}

Map<String, dynamic> _safeGeojson(List<Map<String, dynamic>> features) => {
  'type': 'FeatureCollection',
  'features': features,
};

/// Inicialitza les capes base de Cordada:
/// 1) ruta planificada del grup (`imported_track`)
/// 2) track propi consolidat (`track_line`) + cua viva (`track_animating_segment`)
/// 3) recorregut d'un company seleccionat (`selected_member_track`)
/// 4) posicions dels companys del grup (`members_positions`)
/// 5) posició actual de l'usuari (`user_location`)
Future<void> setupCoreMapLayers(
  MapLibreMapController controller, {
  bool Function()? isCurrent,
}) async {
  bool canContinue() => isCurrent?.call() ?? true;

  // 1. Ruta planificada / seguida del grup (halo blanc + línia discontínua gruixuda)
  await _safeAddGeoJsonSource(controller, 'imported_track', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'imported_track',
      'imported_track_casing_layer',
      const LineLayerProperties(
        lineColor: '#FFFFFF',
        lineWidth: 9.5,
        lineOpacity: 0.9,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'imported_track_casing_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'imported_track',
      'imported_track_layer',
      const LineLayerProperties(
        lineColor: '#0091EA',
        lineWidth: 6.0,
        lineDasharray: [2.5, 1.5],
        lineJoin: 'round',
        lineCap: 'butt',
      ),
    ),
    'imported_track_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;

  // 2. Track propi gravat (consolidat + cua animada) amb halo blanc per màxim contrast
  await _safeAddGeoJsonSource(controller, 'track_line', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'track_line',
      'track_line_casing_layer',
      const LineLayerProperties(
        lineColor: '#FFFFFF',
        lineWidth: 10.0,
        lineOpacity: 0.95,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'track_line_casing_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'track_line',
      'track_line_layer',
      const LineLayerProperties(
        lineColor: '#E53935',
        lineWidth: 6.5,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'track_line_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;

  await _safeAddGeoJsonSource(controller, 'track_animating_segment', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'track_animating_segment',
      'track_animating_casing_layer',
      const LineLayerProperties(
        lineColor: '#FFFFFF',
        lineWidth: 10.0,
        lineOpacity: 0.95,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'track_animating_casing_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'track_animating_segment',
      'track_animating_layer',
      const LineLayerProperties(
        lineColor: '#E53935',
        lineWidth: 6.5,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'track_animating_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;

  // 3. Recorregut d'un company seleccionat (halo blanc + morat discontinu)
  await _safeAddGeoJsonSource(controller, 'selected_member_track', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'selected_member_track',
      'selected_member_track_casing_layer',
      const LineLayerProperties(
        lineColor: '#FFFFFF',
        lineWidth: 9.0,
        lineOpacity: 0.9,
        lineJoin: 'round',
        lineCap: 'round',
      ),
    ),
    'selected_member_track_casing_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'selected_member_track',
      'selected_member_track_layer',
      const LineLayerProperties(
        lineColor: '#8E24AA',
        lineWidth: 5.5,
        lineDasharray: [2.0, 1.5],
        lineJoin: 'round',
        lineCap: 'butt',
      ),
    ),
    'selected_member_track_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;

  // 4. Posicions dels companys del grup (pins d'avatar amb punt d'estat)
  await _safeAddGeoJsonSource(controller, 'members_positions', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'members_positions',
      'members_positions_layer',
      const SymbolLayerProperties(
        iconImage: ['get', 'icon_id'],
        iconSize: 0.45,
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
    ),
    'members_positions_layer',
    isCurrent: isCurrent,
  );
  if (!canContinue()) return;

  // 5. Punt blau de la posició actual
  final blueDot = await _createBlueDot();
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addImage('user_icon', blueDot),
    'user_icon',
    isCurrent: isCurrent,
    checkLayerExists: false,
  );
  if (!canContinue()) return;

  await _safeAddGeoJsonSource(controller, 'user_location', const {
    'type': 'FeatureCollection',
    'features': [],
  }, isCurrent: isCurrent);
  if (!canContinue()) return;
  await _safeMapAdd(
    controller,
    () => controller.addLayer(
      'user_location',
      'user_location_layer',
      const SymbolLayerProperties(
        iconImage: 'user_icon',
        iconSize: 1.0,
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
    ),
    'user_location_layer',
    isCurrent: isCurrent,
  );
}

void setImportedTrackGeometry(
  MapLibreMapController controller,
  List<List<double>> coords,
) {
  _setLineSource(controller, 'imported_track', coords);
}

void setTrackLineGeometry(
  MapLibreMapController controller,
  List<List<double>> coords,
) {
  _setLineSource(controller, 'track_line', coords);
}

void setAnimatingSegmentGeometry(
  MapLibreMapController controller,
  List<List<double>> coords,
) {
  _setLineSource(controller, 'track_animating_segment', coords);
}

void setSelectedMemberTrackGeometry(
  MapLibreMapController controller,
  List<List<double>> coords,
) {
  _setLineSource(controller, 'selected_member_track', coords);
}

void setUserLocationGeometry(
  MapLibreMapController controller,
  double lat,
  double lon,
) {
  try {
    controller.setGeoJsonSource(
      'user_location',
      _safeGeojson([
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [lon, lat],
          },
        },
      ]),
    );
  } catch (e) {
    debugPrint('⚠️ Error a setUserLocationGeometry: $e');
  }
}

void updateGroupMembersSource(
  MapLibreMapController controller,
  List<GroupMemberMarker> members, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  try {
    controller.setGeoJsonSource(
      'members_positions',
      _safeGeojson([
        for (final m in members)
          {
            'type': 'Feature',
            'geometry': {
              'type': 'Point',
              'coordinates': [m.longitude, m.latitude],
            },
            'properties': {
              'user_id': m.userId,
              'name': m.displayName,
              'status': _memberStatus(reference.difference(m.recordedAt)),
            },
          },
      ]),
    );
  } catch (e) {
    debugPrint('⚠️ Error a updateGroupMembersSource: $e');
  }
}

String _memberStatus(Duration age) {
  if (age.inMinutes >= 15) return 'stale';
  if (age.inMinutes >= 5) return 'warning';
  return 'live';
}

/// Pinta els avatars dels companys al mapa com a pins personalitzats amb
/// punt d'estat (verd = recent, taronja = retardat / sync offline).
Future<void> syncPeerAvatarMarkers(
  MapLibreMapController controller,
  List<PeerLocation> peers, {
  required bool visible,
  bool Function()? isCurrent,
  DateTime? now,
}) async {
  if (!visible || peers.isEmpty) {
    try {
      controller.setGeoJsonSource('members_positions', _safeGeojson(const []));
    } catch (e) {
      debugPrint('⚠️ Error netejant members_positions: $e');
    }
    return;
  }

  final reference = now ?? DateTime.now();
  final features = <Map<String, dynamic>>[];

  for (final peer in peers) {
    if (isCurrent?.call() == false) return;
    final isRecent = peer.isRecent(now: reference);
    final statusKey = isRecent ? 'recent' : 'delayed';
    final iconId = 'peer_pin_${peer.userId}_$statusKey';

    try {
      final pinBytes = await _createPeerAvatarPin(
        initials: peer.initials,
        avatarUrl: peer.avatarUrl,
        isRecent: isRecent,
      );
      if (isCurrent?.call() == false) return;
      await controller.addImage(iconId, pinBytes);
    } catch (e) {
      debugPrint('⚠️ Error generant pin per ${peer.username}: $e');
    }

    features.add({
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [peer.longitude, peer.latitude],
      },
      'properties': {
        'user_id': peer.userId,
        'name': peer.displayName,
        'icon_id': iconId,
        'status': statusKey,
      },
    });
  }

  if (isCurrent?.call() == false) return;
  try {
    controller.setGeoJsonSource('members_positions', _safeGeojson(features));
  } catch (e) {
    debugPrint('⚠️ Error actualitzant members_positions: $e');
  }
}

Future<Uint8List> _createPeerAvatarPin({
  required String initials,
  String? avatarUrl,
  required bool isRecent,
}) async {
  const int size = 128;
  const double center = size / 2;
  const double radius = 44;

  ui.Image? networkAvatar;
  if (avatarUrl != null && avatarUrl.isNotEmpty) {
    try {
      final response = await http
          .get(Uri.parse(avatarUrl))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(
          response.bodyBytes,
          targetWidth: 112,
          targetHeight: 112,
        );
        final frame = await codec.getNextFrame();
        networkAvatar = frame.image;
      }
    } catch (_) {
      networkAvatar = null;
    }
  }

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  // Ombra suau
  final shadowPaint = Paint()
    ..color = Colors.black.withAlpha(70)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
  canvas.drawCircle(const Offset(center, center + 4), radius + 4, shadowPaint);

  // Vora blanca exterior
  canvas.drawCircle(
    const Offset(center, center),
    radius + 5,
    Paint()..color = Colors.white,
  );

  // Avatar circular (foto o inicials sobre morat)
  final clipPath = Path()
    ..addOval(
      Rect.fromCircle(center: const Offset(center, center), radius: radius),
    );
  canvas.save();
  canvas.clipPath(clipPath);

  if (networkAvatar != null) {
    final src = Rect.fromLTWH(
      0,
      0,
      networkAvatar.width.toDouble(),
      networkAvatar.height.toDouble(),
    );
    final dst = Rect.fromCircle(
      center: const Offset(center, center),
      radius: radius,
    );
    canvas.drawImageRect(networkAvatar, src, dst, Paint());
  } else {
    canvas.drawCircle(
      const Offset(center, center),
      radius,
      Paint()..color = AppColors.primary,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 34,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center - tp.width / 2, center - tp.height / 2));
  }
  canvas.restore();

  // Punt d'estat (verd = recent, taronja = retardat/offline bulk)
  const dotCenter = Offset(center + 33, center + 33);
  canvas.drawCircle(dotCenter, 15, Paint()..color = Colors.white);
  canvas.drawCircle(
    dotCenter,
    11,
    Paint()
      ..color = isRecent ? const Color(0xFF43A047) : const Color(0xFFFB8C00),
  );

  final picture = recorder.endRecording();
  final img = await picture.toImage(size, size);
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void _setLineSource(
  MapLibreMapController controller,
  String sourceId,
  List<List<double>> coords,
) {
  try {
    controller.setGeoJsonSource(
      sourceId,
      _safeGeojson(
        coords.length < 2
            ? []
            : [
                {
                  'type': 'Feature',
                  'geometry': {'type': 'LineString', 'coordinates': coords},
                },
              ],
      ),
    );
  } catch (e) {
    debugPrint('⚠️ Error a _setLineSource($sourceId): $e');
  }
}

Future<Uint8List> _createBlueDot() async {
  const int size = 120;
  const double center = size / 2;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final shadowPaint = Paint()
    ..color = Colors.black.withAlpha(50)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
  canvas.drawCircle(const Offset(center, center + 3), 32, shadowPaint);

  final auraPaint = Paint()..color = const Color(0xFF4A90E2).withAlpha(40);
  canvas.drawCircle(const Offset(center, center), 55, auraPaint);

  final borderPaint = Paint()..color = Colors.white;
  canvas.drawCircle(const Offset(center, center), 34, borderPaint);

  final dotPaint = Paint()
    ..color = const Color(0xFF4A90E2)
    ..style = PaintingStyle.fill;
  canvas.drawCircle(const Offset(center, center), 28, dotPaint);

  final picture = recorder.endRecording();
  final img = await picture.toImage(size, size);
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}
