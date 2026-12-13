import 'package:cordada/models/auth_user.dart';
import 'package:cordada/services/api_client.dart';

/// Servei d'autenticació JWT contra `/api/auth/`.
class AuthService {
  final ApiClient _api;

  AuthService(this._api);

  Future<bool> hasStoredTokens() async {
    final access = await _api.tokenStorage.readAccessToken();
    final refresh = await _api.tokenStorage.readRefreshToken();
    return (access != null && access.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }

  Future<AuthUser> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final data = await _api.post(
      '/auth/login/',
      authenticated: false,
      body: {
        'username': usernameOrEmail.trim(),
        'password': password,
      },
    );

    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }

    final access = data['access'] as String?;
    final refresh = data['refresh'] as String?;
    if (access == null || access.isEmpty) {
      throw const ApiException(message: 'unexpected_error');
    }

    await _api.tokenStorage.saveTokens(access: access, refresh: refresh);

    final userJson = data['usuari'];
    if (userJson is Map<String, dynamic>) {
      return AuthUser.fromJson(userJson);
    }
    return fetchMe();
  }

  Future<AuthUser> register({
    required String username,
    required String email,
    required String password,
    String firstName = '',
    String lastName = '',
    String telefon = '',
    String contacteEmergencia = '',
    String idioma = 'ca',
  }) async {
    final data = await _api.post(
      '/auth/register/',
      authenticated: false,
      body: {
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'telefon': telefon.trim(),
        'contacte_emergencia': contacteEmergencia.trim(),
        'idioma': idioma,
      },
    );

    if (data is Map<String, dynamic>) {
      final access = data['access'] as String?;
      final refresh = data['refresh'] as String?;
      if (access != null && access.isNotEmpty) {
        await _api.tokenStorage.saveTokens(access: access, refresh: refresh);
        final userJson = data['usuari'];
        if (userJson is Map<String, dynamic>) {
          return AuthUser.fromJson(userJson);
        }
        return fetchMe();
      }
    }

    return login(usernameOrEmail: username.trim(), password: password);
  }

  Future<AuthUser> fetchMe() async {
    final data = await _api.get('/auth/me/', authenticated: true);
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    return AuthUser.fromJson(data);
  }

  Future<AuthUser> updateMe({
    String? email,
    String? firstName,
    String? lastName,
    String? telefon,
    String? contacteEmergencia,
    String? idioma,
  }) async {
    final payload = <String, dynamic>{};
    if (email != null) payload['email'] = email.trim();
    if (firstName != null) payload['first_name'] = firstName.trim();
    if (lastName != null) payload['last_name'] = lastName.trim();
    if (telefon != null) payload['telefon'] = telefon.trim();
    if (contacteEmergencia != null) {
      payload['contacte_emergencia'] = contacteEmergencia.trim();
    }
    if (idioma != null) payload['idioma'] = idioma;

    final data = await _api.patch(
      '/auth/me/',
      authenticated: true,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    return AuthUser.fromJson(data);
  }

  Future<AuthUser> uploadAvatar(String filePath) async {
    final data = await _api.patchMultipart(
      '/auth/me/',
      fileField: 'avatar',
      filePath: filePath,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    return AuthUser.fromJson(data);
  }

  Future<AuthUser> removeAvatar() async {
    final data = await _api.patch(
      '/auth/me/',
      authenticated: true,
      body: {'avatar': null},
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    return AuthUser.fromJson(data);
  }

  Future<void> logout() async {
    final refresh = await _api.tokenStorage.readRefreshToken();
    try {
      if (refresh != null && refresh.isNotEmpty) {
        await _api.post(
          '/auth/logout/',
          authenticated: true,
          body: {'refresh': refresh},
        );
      }
    } catch (_) {
      // Sempre netegem la sessió local encara que no hi hagi cobertura.
    } finally {
      await _api.tokenStorage.clearTokens();
    }
  }
}
