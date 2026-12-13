import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cordada/main.dart';
import 'package:cordada/models/auth_user.dart';
import 'package:cordada/notifiers/auth_notifier.dart';
import 'package:cordada/services/api_client.dart';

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
}
