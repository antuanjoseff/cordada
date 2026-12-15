import 'package:shared_preferences/shared_preferences.dart';

import 'package:cordada/models/auth_user.dart';
import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/services/api_client.dart';

/// Servei d'autenticació JWT contra `/api/auth/`.
class AuthService {
  static const _privacyPrefsPrefix = 'cordada_share_privacy_';
  final ApiClient _api;

  AuthService(this._api);

  Future<AuthUser> _applyLocalPrivacyFallback(
    AuthUser user,
    Map<String, dynamic> rawJson,
  ) async {
    if (rawJson.containsKey('share_location_permission') &&
        rawJson['share_location_permission'] is String) {
      return user;
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('$_privacyPrefsPrefix${user.id}');
    if (saved == null) return user;
    return user.copyWith(
      shareLocationPermission: DefaultSharePrivacy.fromApiValue(saved),
    );
  }

  Future<void> _saveLocalPrivacy(int userId, DefaultSharePrivacy privacy) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_privacyPrefsPrefix$userId', privacy.apiValue);
  }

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
      return _applyLocalPrivacyFallback(AuthUser.fromJson(userJson), userJson);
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
    return _applyLocalPrivacyFallback(AuthUser.fromJson(data), data);
  }

  Future<AuthUser> updateMe({
    String? email,
    String? firstName,
    String? lastName,
    String? telefon,
    String? contacteEmergencia,
    String? idioma,
    DefaultSharePrivacy? shareLocationPermission,
    List<int>? allowedLocationUserIds,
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
    if (shareLocationPermission != null) {
      payload['share_location_permission'] = shareLocationPermission.apiValue;
    }
    if (allowedLocationUserIds != null) {
      payload['ubicacio_usuaris_permesos'] = allowedLocationUserIds;
    }

    final data = await _api.patch(
      '/auth/me/',
      authenticated: true,
      body: payload,
    );
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    var user = AuthUser.fromJson(data);
    if (shareLocationPermission != null) {
      await _saveLocalPrivacy(user.id, shareLocationPermission);
      user = user.copyWith(
        shareLocationPermission: shareLocationPermission,
        allowedLocationUserIds:
            allowedLocationUserIds ?? user.allowedLocationUserIds,
      );
    } else {
      user = await _applyLocalPrivacyFallback(user, data);
    }
    return user;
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
