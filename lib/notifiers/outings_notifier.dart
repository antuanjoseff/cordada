import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:cordada/models/outing.dart';
import 'package:cordada/models/track.dart';
import 'package:cordada/models/user_position.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/notifiers/imported_track_notifier.dart';
import 'package:cordada/notifiers/peers_notifier.dart';
import 'package:cordada/services/outings_service.dart';

final outingsServiceProvider = Provider<OutingsService>((ref) {
  return OutingsService(ref.watch(apiClientProvider));
});

/// Índex actiu de la barra inferior (0 = Gravar, 1 = Explorar, 2 = Perfil).
class HomeTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void selectTab(int index) {
    state = index;
  }
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(
  HomeTabNotifier.new,
);

/// Senyal que s'incrementa cada cop que l'usuari prem el botó "Gravar" del menú
/// inferior per mostrar temporalment el submenú de gravació sobre el mapa.
class RecordSubmenuTriggerNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void show() {
    state = state + 1;
  }
}

final recordSubmenuTriggerProvider =
    NotifierProvider<RecordSubmenuTriggerNotifier, int>(
  RecordSubmenuTriggerNotifier.new,
);

/// Mode pantalla completa del mapa (activat amb long-press, desactivat amb click).
class MapFullScreenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setFullScreen(bool value) {
    if (state != value) {
      state = value;
    }
  }
}

final mapFullScreenProvider = NotifierProvider<MapFullScreenNotifier, bool>(
  MapFullScreenNotifier.new,
);

/// Sortida seleccionada actualment (amb la seva ruta carregada al mapa).
class SelectedOutingNotifier extends Notifier<Outing?> {
  @override
  Outing? build() => null;

  void setOuting(Outing? outing) {
    state = outing;
  }
}

final selectedOutingProvider = NotifierProvider<SelectedOutingNotifier, Outing?>(
  SelectedOutingNotifier.new,
);

/// Llista de sortides programades dels grups excursionistes de l'usuari.
class OutingsNotifier extends AsyncNotifier<List<Outing>> {
  @override
  Future<List<Outing>> build() async {
    final authState = ref.watch(authProvider);
    if (authState.status != AuthStatus.authenticated) {
      return const [];
    }
    return ref.read(outingsServiceProvider).fetchOutings();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(outingsServiceProvider).fetchOutings(),
    );
  }

  /// Carrega el detall i el traçat 3D d'una sortida al mapa (`importedTrackProvider`).
  Future<bool> loadOutingOnMap(int outingId) async {
    final detail =
        await ref.read(outingsServiceProvider).fetchOutingDetail(outingId);
    if (detail.tracatCoordenades.isEmpty) {
      return false;
    }

    final now = DateTime.now();
    final points = detail.tracatCoordenades
        .map(
          (c) => UserPosition(
            position: LatLng(c[1], c[0]),
            altitude: c.length > 2 ? c[2] : 0.0,
            isHgtFixed: false,
            timestamp: now,
            accuracy: 0.0,
          ),
        )
        .toList();

    final track = Track(
      points: points,
      recordingState: RecordingState.idle,
      stats: TrackStats(
        distance: (detail.ruta.distanciaM ?? 0).toDouble(),
        ascent: (detail.ruta.desnivellPositiuM ?? 0).toDouble(),
        descent: (detail.ruta.desnivellNegatiuM ?? 0).toDouble(),
      ),
    );

    ref.read(importedTrackProvider.notifier).setRoute(track);
    ref.read(selectedOutingProvider.notifier).setOuting(detail);
    ref.read(peersProvider.notifier).enablePeersForOuting(
          outingId: detail.id,
          clubName: detail.grup.nom,
          routeCoords: detail.tracatCoordenades,
        );
    ref.read(homeTabProvider.notifier).selectTab(0);
    return true;
  }
}

final outingsProvider =
    AsyncNotifierProvider<OutingsNotifier, List<Outing>>(
  OutingsNotifier.new,
);
