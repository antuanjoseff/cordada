import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Configuració base de l'API Django de Cordada.
const String kDefaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://cordada.itracks.es/api',
);

/// Excepció estructurada per a errors HTTP o de xarxa de l'API.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, List<String>> fieldErrors;
  final bool isNetworkError;
  final bool isUnauthorized;

  const ApiException({
    this.statusCode,
    required this.message,
    this.fieldErrors = const {},
    this.isNetworkError = false,
    this.isUnauthorized = false,
  });

  String? firstFieldError(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Abstracció d'emmagatzematge segur de tokens JWT (facilita els tests).
abstract class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> saveTokens({required String access, String? refresh});
  Future<void> clearTokens();
}

class SecureTokenStorage implements TokenStorage {
  static const _accessKey = 'cordada_jwt_access';
  static const _refreshKey = 'cordada_jwt_refresh';

  final FlutterSecureStorage storage;

  const SecureTokenStorage({
    this.storage = const FlutterSecureStorage(),
  });

  @override
  Future<String?> readAccessToken() => storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() => storage.read(key: _refreshKey);

  @override
  Future<void> saveTokens({required String access, String? refresh}) async {
    await storage.write(key: _accessKey, value: access);
    if (refresh != null && refresh.isNotEmpty) {
      await storage.write(key: _refreshKey, value: refresh);
    }
  }

  @override
  Future<void> clearTokens() async {
    await storage.delete(key: _accessKey);
    await storage.delete(key: _refreshKey);
  }
}

/// Client HTTP centralitzat amb injecció de JWT Bearer i auto-refresh en 401.
class ApiClient {
  final String baseUrl;
  final TokenStorage tokenStorage;
  final http.Client _httpClient;
  final Duration timeout;
  void Function()? onSessionExpired;

  Future<bool>? _refreshInFlight;

  ApiClient({
    this.baseUrl = kDefaultApiBaseUrl,
    TokenStorage? tokenStorage,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
    this.onSessionExpired,
  })  : tokenStorage = tokenStorage ?? const SecureTokenStorage(),
        _httpClient = httpClient ?? http.Client();

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) {
    return _send(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      authenticated: authenticated,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'POST',
      path: path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'PATCH',
      path: path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'PUT',
      path: path,
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'DELETE',
      path: path,
      body: body,
      authenticated: authenticated,
    );
  }

  /// Envia una petició PATCH multipart (p. ex. pujar foto de perfil) amb
  /// autenticació JWT i auto-refresh en 401.
  Future<dynamic> patchMultipart(
    String path, {
    required String fileField,
    required String filePath,
    Map<String, String> fields = const {},
    bool isRetryAfterRefresh = false,
  }) async {
    final uri = _buildUri(path);
    final request = http.MultipartRequest('PATCH', uri)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields);

    final token = await tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(await http.MultipartFile.fromPath(fileField, filePath));

    http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed);
    } on SocketException {
      throw const ApiException(message: 'network_error', isNetworkError: true);
    } on TimeoutException {
      throw const ApiException(message: 'network_error', isNetworkError: true);
    } on http.ClientException {
      throw const ApiException(message: 'network_error', isNetworkError: true);
    }

    if (response.statusCode == 401 && !isRetryAfterRefresh) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        return patchMultipart(
          path,
          fileField: fileField,
          filePath: filePath,
          fields: fields,
          isRetryAfterRefresh: true,
        );
      }
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      throw const ApiException(
        statusCode: 401,
        message: 'session_expired',
        isUnauthorized: true,
      );
    }

    return _handleResponse(response);
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Object? body,
    required bool authenticated,
    bool isRetryAfterRefresh = false,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    if (authenticated) {
      final token = await tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      response = await _execute(method, uri, headers, body).timeout(timeout);
    } on SocketException {
      throw const ApiException(
        message: 'network_error',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        message: 'network_error',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'network_error',
        isNetworkError: true,
      );
    }

    if (response.statusCode == 401 && authenticated && !isRetryAfterRefresh) {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        return _send(
          method: method,
          path: path,
          queryParameters: queryParameters,
          body: body,
          authenticated: true,
          isRetryAfterRefresh: true,
        );
      }
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      throw const ApiException(
        statusCode: 401,
        message: 'session_expired',
        isUnauthorized: true,
      );
    }

    return _handleResponse(response);
  }

  Future<http.Response> _execute(
    String method,
    Uri uri,
    Map<String, String> headers,
    Object? body,
  ) {
    final encodedBody = body != null ? jsonEncode(body) : null;
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers, body: encodedBody);
      default:
        throw UnsupportedError('HTTP method $method not supported');
    }
  }

  /// Refresca el token d'accés fent servir una sola petició concurrent (single-flight).
  Future<bool> refreshAccessToken() {
    _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final uri = _buildUri('/auth/refresh/');
      final response = await _httpClient
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh': refreshToken}),
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final decoded = _decodeJson(response.bodyBytes);
      if (decoded is! Map<String, dynamic>) return false;
      final newAccess = decoded['access'] as String?;
      final newRefresh = decoded['refresh'] as String?;
      if (newAccess == null || newAccess.isEmpty) return false;

      await tokenStorage.saveTokens(access: newAccess, refresh: newRefresh);
      return true;
    } catch (_) {
      return false;
    }
  }

  dynamic _handleResponse(http.Response response) {
    final decoded =
        response.bodyBytes.isEmpty ? null : _decodeJson(response.bodyBytes);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final parsed = _parseErrorBody(decoded);
    throw ApiException(
      statusCode: response.statusCode,
      message: parsed.message,
      fieldErrors: parsed.fieldErrors,
      isUnauthorized: response.statusCode == 401,
    );
  }

  dynamic _decodeJson(List<int> bodyBytes) {
    try {
      return jsonDecode(utf8.decode(bodyBytes));
    } catch (_) {
      return null;
    }
  }

  ({String message, Map<String, List<String>> fieldErrors}) _parseErrorBody(
    dynamic decoded,
  ) {
    if (decoded is Map<String, dynamic>) {
      final fieldErrors = <String, List<String>>{};
      String? primaryMessage;

      if (decoded['detail'] is String) {
        primaryMessage = decoded['detail'] as String;
      }

      decoded.forEach((key, value) {
        if (key == 'detail') return;
        if (value is List) {
          final items = value.map((e) => e.toString()).toList();
          if (items.isNotEmpty) {
            fieldErrors[key] = items;
            primaryMessage ??= items.first;
          }
        } else if (value is String && value.isNotEmpty) {
          fieldErrors[key] = [value];
          primaryMessage ??= value;
        }
      });

      return (
        message: primaryMessage ?? 'unexpected_error',
        fieldErrors: fieldErrors,
      );
    }

    if (decoded is List && decoded.isNotEmpty) {
      return (message: decoded.first.toString(), fieldErrors: const {});
    }

    return (message: 'unexpected_error', fieldErrors: const {});
  }
}
