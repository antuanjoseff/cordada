import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/services/api_client.dart';

/// Servei per consultar les posicions dels companys d'una sortida o club.
/// Connecta amb `GET /api/sortides/{id}/companys/` i ofereix dades simulades
/// quan encara no hi ha altres usuaris actius o sense cobertura.
class PeersService {
  final ApiClient _api;

  PeersService(this._api);

  /// Llista els membres actius dels centres excursionistes de l'usuari.
  Future<List<ClubMember>> fetchClubMembers() async {
    final data = await _api.get('/grups/companys/', authenticated: true);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ClubMember.fromJson)
        .toList();
  }

  Future<List<PeerLocation>> fetchPeersForOuting({
    required int outingId,
    String? clubName,
    int? excludeUserId,
    List<List<double>>? fallbackRouteCoords,
  }) async {
    try {
      final data = await _api.get(
        '/sortides/$outingId/companys/',
        authenticated: true,
      );
      if (data is List) {
        final live = data
            .whereType<Map<String, dynamic>>()
            .map(
              (item) => PeerLocation.fromApiJson(
                item,
                outingId: outingId,
                clubName: clubName,
              ),
            )
            .where((p) => excludeUserId == null || p.userId != excludeUserId)
            .toList();
        if (live.isNotEmpty) return live;
      }
    } catch (_) {
      // Fallback a companys de mostra si l'endpoint no retorna dades o offline
    }

    return _buildMockPeers(
      outingId: outingId,
      clubName: clubName ?? 'Grup Excursionista',
      routeCoords: fallbackRouteCoords,
    );
  }

  Future<List<PeerLocation>> fetchActivePeers({
    String? clubName,
    int? excludeUserId,
    double? centerLat,
    double? centerLon,
  }) async {
    // Hook llest per connectar a un endpoint general de companys actius
    return _buildMockPeers(
      clubName: clubName ?? 'Grup Excursionista de les Gavarres',
      centerLat: centerLat,
      centerLon: centerLon,
    ).where((p) => excludeUserId == null || p.userId != excludeUserId).toList();
  }

  List<PeerLocation> _buildMockPeers({
    int? outingId,
    required String clubName,
    List<List<double>>? routeCoords,
    double? centerLat,
    double? centerLon,
  }) {
    final now = DateTime.now();

    (double, double, double) pointAtFraction(double fraction, double dLat, double dLon) {
      if (routeCoords != null && routeCoords.isNotEmpty) {
        final idx = ((routeCoords.length - 1) * fraction).round().clamp(
              0,
              routeCoords.length - 1,
            );
        final pt = routeCoords[idx];
        return (pt[1], pt[0], pt.length > 2 ? pt[2] : 350.0);
      }
      final baseLat = centerLat ?? 41.9794;
      final baseLon = centerLon ?? 2.8214;
      return (baseLat + dLat, baseLon + dLon, 420.0);
    }

    final p1 = pointAtFraction(0.25, 0.004, 0.005);
    final p2 = pointAtFraction(0.55, -0.003, 0.007);
    final p3 = pointAtFraction(0.78, 0.006, -0.004);

    return [
      PeerLocation(
        userId: 101,
        username: 'marc',
        displayName: 'Marc Soler',
        clubName: clubName,
        outingId: outingId,
        latitude: p1.$1,
        longitude: p1.$2,
        elevation: p1.$3,
        updatedAt: now.subtract(const Duration(minutes: 1)),
        status: 'en_curs',
      ),
      PeerLocation(
        userId: 102,
        username: 'laia',
        displayName: 'Laia Puig',
        clubName: clubName,
        outingId: outingId,
        latitude: p2.$1,
        longitude: p2.$2,
        elevation: p2.$3,
        updatedAt: now.subtract(const Duration(minutes: 2)),
        status: 'en_curs',
      ),
      PeerLocation(
        userId: 103,
        username: 'anna',
        displayName: 'Anna Vidal',
        clubName: clubName,
        outingId: outingId,
        latitude: p3.$1,
        longitude: p3.$2,
        elevation: p3.$3,
        updatedAt: now.subtract(const Duration(minutes: 9)),
        status: 'en_curs',
      ),
    ];
  }
}
