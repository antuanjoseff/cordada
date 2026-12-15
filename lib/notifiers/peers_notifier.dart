import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/notifiers/imported_track_notifier.dart';
import 'package:cordada/notifiers/location_notifier.dart';
import 'package:cordada/notifiers/outings_notifier.dart';
import 'package:cordada/services/peers_service.dart';

final peersServiceProvider = Provider<PeersService>((ref) {
  return PeersService(ref.watch(apiClientProvider));
});

/// Membres actius dels centres excursionistes de l'usuari (per a selecció individual).
final clubMembersProvider = FutureProvider<List<ClubMember>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.status != AuthStatus.authenticated) return const [];
  return ref.read(peersServiceProvider).fetchClubMembers();
});

class PeersState {
  final SessionShareScope shareLocationPermission;
  final bool showPeersOnMap;
  final int? filterOutingId;
  final String? filterClubName;
  final List<PeerLocation> peers;
  final PeerLocation? selectedPeer;
  final bool isLoading;

  const PeersState({
    this.shareLocationPermission = SessionShareScope.club,
    this.showPeersOnMap = false,
    this.filterOutingId,
    this.filterClubName,
    this.peers = const [],
    this.selectedPeer,
    this.isLoading = false,
  });

  bool get broadcastEnabled => shareLocationPermission.isSharing;

  PeersState copyWith({
    SessionShareScope? shareLocationPermission,
    bool? showPeersOnMap,
    int? filterOutingId,
    bool clearFilterOuting = false,
    String? filterClubName,
    bool clearFilterClub = false,
    List<PeerLocation>? peers,
    PeerLocation? selectedPeer,
    bool clearSelectedPeer = false,
    bool? isLoading,
  }) {
    return PeersState(
      shareLocationPermission:
          shareLocationPermission ?? this.shareLocationPermission,
      showPeersOnMap: showPeersOnMap ?? this.showPeersOnMap,
      filterOutingId:
          clearFilterOuting ? null : (filterOutingId ?? this.filterOutingId),
      filterClubName:
          clearFilterClub ? null : (filterClubName ?? this.filterClubName),
      peers: peers ?? this.peers,
      selectedPeer:
          clearSelectedPeer ? null : (selectedPeer ?? this.selectedPeer),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Gestiona la compartició d'ubicació de la sessió (`shareLocationPermission`)
/// i la visibilitat dels companys al mapa (`showPeersOnMap`).
class PeersNotifier extends Notifier<PeersState> {
  Timer? _pollTimer;
  List<List<double>>? _cachedRouteCoords;
  bool _hasManualSessionOverride = false;

  @override
  PeersState build() {
    ref.onDispose(() {
      _pollTimer?.cancel();
    });

    final authState = ref.read(authProvider);
    final defaultPrivacy =
        authState.user?.shareLocationPermission ?? DefaultSharePrivacy.club;

    ref.listen<AuthState>(authProvider, (prev, next) {
      final prevPrivacy = prev?.user?.shareLocationPermission;
      final nextPrivacy = next.user?.shareLocationPermission;
      if (nextPrivacy != null &&
          nextPrivacy != prevPrivacy &&
          !_hasManualSessionOverride) {
        state = state.copyWith(
          shareLocationPermission: nextPrivacy.toSessionScope(),
        );
      }
    });

    return PeersState(
      shareLocationPermission: defaultPrivacy.toSessionScope(),
    );
  }

  /// Activa o desactiva la retransmissió d'ubicació per a la sessió actual.
  void toggleBroadcast() {
    _hasManualSessionOverride = true;
    if (state.broadcastEnabled) {
      state = state.copyWith(shareLocationPermission: SessionShareScope.none);
    } else {
      final userDefault = ref.read(authProvider).user?.shareLocationPermission ??
          DefaultSharePrivacy.club;
      final nextScope = userDefault == DefaultSharePrivacy.none
          ? SessionShareScope.outingGroup
          : userDefault.toSessionScope();
      state = state.copyWith(shareLocationPermission: nextScope);
    }
  }

  /// Sobreescriu l'abast de compartició per a la sessió actual.
  void setSessionScope(SessionShareScope scope) {
    _hasManualSessionOverride = true;
    state = state.copyWith(shareLocationPermission: scope);
  }

  /// Activa o desactiva la capa de companys al mapa.
  Future<void> toggleShowPeers() async {
    final nextVisible = !state.showPeersOnMap;
    if (!nextVisible) {
      _pollTimer?.cancel();
      _pollTimer = null;
      state = state.copyWith(
        showPeersOnMap: false,
        clearSelectedPeer: true,
      );
      return;
    }

    state = state.copyWith(showPeersOnMap: true);
    await refreshPeers();
    _startPolling();
  }

  /// Activa automàticament la capa de companys filtrada per una sortida/club
  /// concreta (en prémer «Veure ruta al mapa» des d'Explorar).
  Future<void> enablePeersForOuting({
    required int outingId,
    required String clubName,
    List<List<double>>? routeCoords,
  }) async {
    _cachedRouteCoords = routeCoords;
    state = state.copyWith(
      showPeersOnMap: true,
      filterOutingId: outingId,
      filterClubName: clubName,
      clearSelectedPeer: true,
    );
    await refreshPeers();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (state.showPeersOnMap) {
        refreshPeers();
      }
    });
  }

  Future<void> refreshPeers() async {
    if (!state.showPeersOnMap) return;
    state = state.copyWith(isLoading: true);

    final service = ref.read(peersServiceProvider);
    final currentUserId = ref.read(authProvider).user?.id;
    final activeOuting = ref.read(selectedOutingProvider);
    final effectiveOutingId = state.filterOutingId ?? activeOuting?.id;
    final effectiveClubName = state.filterClubName ?? activeOuting?.grup.nom;

    List<PeerLocation> fetched;
    if (effectiveOutingId != null) {
      final routeCoords = _cachedRouteCoords ??
          ref.read(importedTrackProvider).track?.coordinates;
      fetched = await service.fetchPeersForOuting(
        outingId: effectiveOutingId,
        clubName: effectiveClubName,
        excludeUserId: currentUserId,
        fallbackRouteCoords: routeCoords,
      );
    } else {
      final userPos = ref.read(locationProvider);
      fetched = await service.fetchActivePeers(
        clubName: effectiveClubName,
        excludeUserId: currentUserId,
        centerLat: userPos?.position.latitude,
        centerLon: userPos?.position.longitude,
      );
    }

    state = state.copyWith(
      peers: fetched,
      isLoading: false,
    );
  }

  void selectPeer(PeerLocation? peer) {
    state = peer == null
        ? state.copyWith(clearSelectedPeer: true)
        : state.copyWith(selectedPeer: peer);
  }

  void selectPeerByUserId(int userId) {
    for (final p in state.peers) {
      if (p.userId == userId) {
        state = state.copyWith(selectedPeer: p);
        return;
      }
    }
  }
}

final peersProvider = NotifierProvider<PeersNotifier, PeersState>(
  PeersNotifier.new,
);
