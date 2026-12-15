import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cordada/main.dart';
import 'package:cordada/models/auth_user.dart';
import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/notifiers/peers_notifier.dart';
import 'package:cordada/services/api_client.dart';
import 'package:cordada/services/track_points_queue.dart';
import 'package:cordada/services/track_sync_service.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? access;
  String? refresh;

  _InMemoryTokenStorage({this.access, this.refresh});

  @override
  Future<void> clearTokens() async {
    access = null;
    refresh = null;
  }

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({required String access, String? refresh}) async {
    this.access = access;
    if (refresh != null && refresh.isNotEmpty) {
      this.refresh = refresh;
    }
  }
}

class _InMemoryPointsQueue implements TrackPointsQueueStore {
  final List<({QueuedTrackPoint point, bool synced})> _rows = [];
  int _nextId = 1;

  @override
  Future<void> enqueuePoint({
    required int outingId,
    required double lat,
    required double lon,
    required double ele,
    required DateTime timestamp,
  }) async {
    _rows.add((
      point: QueuedTrackPoint(
        id: _nextId++,
        outingId: outingId,
        lat: lat,
        lon: lon,
        ele: ele,
        timestamp: timestamp,
      ),
      synced: false,
    ));
  }

  @override
  Future<List<int>> fetchOutingIdsWithPendingPoints() async {
    return _rows
        .where((r) => !r.synced)
        .map((r) => r.point.outingId)
        .toSet()
        .toList()
      ..sort();
  }

  @override
  Future<List<QueuedTrackPoint>> fetchUnsyncedBatch({
    required int outingId,
    required int limit,
  }) async {
    return _rows
        .where((r) => !r.synced && r.point.outingId == outingId)
        .take(limit)
        .map((r) => r.point)
        .toList();
  }

  @override
  Future<void> markSynced(List<int> ids) async {
    final idSet = ids.toSet();
    for (int i = 0; i < _rows.length; i++) {
      if (idSet.contains(_rows[i].point.id)) {
        _rows[i] = (point: _rows[i].point, synced: true);
      }
    }
  }

  @override
  Future<int> countUnsynced({int? outingId}) async {
    return _rows
        .where(
          (r) =>
              !r.synced &&
              (outingId == null || r.point.outingId == outingId),
        )
        .length;
  }

  @override
  Future<void> purgeSynced() async {
    _rows.removeWhere((r) => r.synced);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AuthUser.fromJson parses Django /api/auth/me/ payload', () {
    final user = AuthUser.fromJson({
      'id': 2,
      'username': 'marc',
      'email': 'marc@cordada.cat',
      'first_name': 'Marc',
      'last_name': 'Soler',
      'telefon': '+34600100101',
      'contacte_emergencia': 'Laia',
      'idioma': 'ca',
    });

    expect(user.id, 2);
    expect(user.username, 'marc');
    expect(user.displayName, 'Marc Soler');
    expect(user.telefon, '+34600100101');
    expect(user.contacteEmergencia, 'Laia');
    expect(user.idioma, 'ca');
  });

  test('ApiClient refreshes JWT automatically on 401 and retries once', () async {
    final storage = _InMemoryTokenStorage(
      access: 'expired-access',
      refresh: 'valid-refresh',
    );
    var meCalls = 0;

    final mockHttp = MockClient((request) async {
      if (request.url.path.endsWith('/auth/me/')) {
        meCalls++;
        if (request.headers['Authorization'] == 'Bearer expired-access') {
          return http.Response(jsonEncode({'detail': 'Token expired'}), 401);
        }
        if (request.headers['Authorization'] == 'Bearer new-access') {
          return http.Response(
            jsonEncode({'id': 2, 'username': 'marc', 'email': 'm@c.cat'}),
            200,
          );
        }
      }
      if (request.url.path.endsWith('/auth/refresh/')) {
        return http.Response(jsonEncode({'access': 'new-access'}), 200);
      }
      return http.Response('Not found', 404);
    });

    final client = ApiClient(
      baseUrl: 'https://cordada.itracks.es/api',
      tokenStorage: storage,
      httpClient: mockHttp,
    );

    final result = await client.get('/auth/me/') as Map<String, dynamic>;
    expect(result['username'], 'marc');
    expect(meCalls, 2);
    expect(storage.access, 'new-access');
  });

  testWidgets('CordadaApp shows LoginScreen in CA and switches to ES', (
    tester,
  ) async {
    final storage = _InMemoryTokenStorage();
    final mockHttp = MockClient((_) async => http.Response('{}', 200));
    final apiClient = ApiClient(tokenStorage: storage, httpClient: mockHttp);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(apiClient),
        ],
        child: const CordadaApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Cordada'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Usuari o correu electrònic'), findsOneWidget);

    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();

    expect(find.text('Usuario o correo electrónico'), findsOneWidget);
  });

  test(
    'TrackSyncService splits large offline queues into chunks and retries cleanly',
    () async {
      final storage = _InMemoryTokenStorage(access: 'token');
      final queue = _InMemoryPointsQueue();
      final baseTime = DateTime.utc(2026, 12, 20, 9, 0, 0);

      for (int i = 0; i < 7; i++) {
        await queue.enqueuePoint(
          outingId: 42,
          lat: 42.38 + i * 0.0001,
          lon: 2.11 + i * 0.0001,
          ele: 1900.0 + i,
          timestamp: baseTime.add(Duration(seconds: i * 10)),
        );
      }

      final sentBatchSizes = <int>[];
      var callCount = 0;
      final mockHttp = MockClient((request) async {
        callCount++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final punts = body['punts'] as List<dynamic>;
        // Simulem caiguda de cobertura al 2n bloc
        if (callCount == 2) {
          throw http.ClientException('Offline');
        }
        sentBatchSizes.add(punts.length);
        return http.Response(jsonEncode({'rebuts': punts.length}), 200);
      });

      final api = ApiClient(tokenStorage: storage, httpClient: mockHttp);
      final sync = TrackSyncService(api, queue: queue, maxBatchSize: 3);

      // 1r intent: envia bloc de 3, falla al 2n bloc -> queden 4 pendents
      final firstRun = await sync.syncAllPending();
      expect(firstRun.completedAll, isFalse);
      expect(firstRun.pointsSent, 3);
      expect(await queue.countUnsynced(), 4);

      // 2n intent (torna la cobertura): envia blocs de 3 i 1 -> cua buida
      final secondRun = await sync.syncAllPending();
      expect(secondRun.completedAll, isTrue);
      expect(secondRun.pointsSent, 4);
      expect(await queue.countUnsynced(), 0);
      expect(sentBatchSizes, [3, 3, 1]);
    },
  );

  test(
    'PeersNotifier manages broadcast toggle, session override, and outing filter',
    () async {
      final storage = _InMemoryTokenStorage();
      final mockHttp = MockClient((_) async => http.Response('[]', 200));
      final api = ApiClient(tokenStorage: storage, httpClient: mockHttp);

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(api),
        ],
      );
      addTearDown(container.dispose);

      // Estat inicial: club per defecte (broadcast actiu, peers amagats)
      expect(container.read(peersProvider).broadcastEnabled, isTrue);
      expect(container.read(peersProvider).showPeersOnMap, isFalse);

      // Toggle broadcast OFF -> Ningú (només local)
      container.read(peersProvider.notifier).toggleBroadcast();
      expect(container.read(peersProvider).broadcastEnabled, isFalse);
      expect(
        container.read(peersProvider).shareLocationPermission,
        SessionShareScope.none,
      );

      // Override manual d'abast de sessió
      container
          .read(peersProvider.notifier)
          .setSessionScope(SessionShareScope.outingGroup);
      expect(container.read(peersProvider).broadcastEnabled, isTrue);
      expect(
        container.read(peersProvider).shareLocationPermission,
        SessionShareScope.outingGroup,
      );

      // Activar des d'Explorar ("Veure ruta al mapa") filtra pel club/sortida
      await container.read(peersProvider.notifier).enablePeersForOuting(
            outingId: 7,
            clubName: 'Grup Excursionista de les Gavarres',
            routeCoords: const [
              [2.82, 41.97, 100.0],
              [2.85, 41.99, 400.0],
            ],
          );
      final afterOuting = container.read(peersProvider);
      expect(afterOuting.showPeersOnMap, isTrue);
      expect(afterOuting.filterOutingId, 7);
      expect(afterOuting.filterClubName, 'Grup Excursionista de les Gavarres');
      expect(afterOuting.peers, isNotEmpty);
    },
  );
}
