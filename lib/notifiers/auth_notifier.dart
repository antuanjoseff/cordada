import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cordada/models/auth_user.dart';
import 'package:cordada/models/location_privacy.dart';
import 'package:cordada/notifiers/locale_notifier.dart';
import 'package:cordada/services/api_client.dart';
import 'package:cordada/services/auth_service.dart';

enum AuthStatus { checking, unauthenticated, authenticated }

class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;
  final bool sessionExpired;

  const AuthState({
    this.status = AuthStatus.checking,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
    this.fieldErrors = const {},
    this.sessionExpired = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    Map<String, List<String>>? fieldErrors,
    bool? sessionExpired,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors: clearError ? const {} : (fieldErrors ?? this.fieldErrors),
      sessionExpired: sessionExpired ?? this.sessionExpired,
    );
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(apiClientProvider));
});

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final api = ref.watch(apiClientProvider);
    api.onSessionExpired = _handleSessionExpired;
    Future.microtask(restoreSession);
    return const AuthState(status: AuthStatus.checking);
  }

  void _handleSessionExpired() {
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      sessionExpired: true,
    );
  }

  void clearError() {
    if (state.errorMessage != null ||
        state.fieldErrors.isNotEmpty ||
        state.sessionExpired) {
      state = state.copyWith(clearError: true, sessionExpired: false);
    }
  }

  Future<void> restoreSession() async {
    final authService = ref.read(authServiceProvider);
    final hasTokens = await authService.hasStoredTokens();
    if (!hasTokens) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await authService.fetchMe();
      await ref.read(localeProvider.notifier).setLanguageCode(user.idioma);
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        state = const AuthState(
          status: AuthStatus.unauthenticated,
          sessionExpired: true,
        );
      } else {
        state = AuthState(
          status: AuthStatus.unauthenticated,
          errorMessage: e.message,
        );
      }
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      sessionExpired: false,
    );
    try {
      final user = await ref.read(authServiceProvider).login(
            usernameOrEmail: usernameOrEmail,
            password: password,
          );
      await ref.read(localeProvider.notifier).setLanguageCode(user.idioma);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: e.statusCode == 401 ? 'invalid_credentials' : e.message,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: 'unexpected_error',
      );
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String firstName = '',
    String lastName = '',
    String telefon = '',
    String contacteEmergencia = '',
    String idioma = 'ca',
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      sessionExpired: false,
    );
    try {
      final user = await ref.read(authServiceProvider).register(
            username: username,
            email: email,
            password: password,
            firstName: firstName,
            lastName: lastName,
            telefon: telefon,
            contacteEmergencia: contacteEmergencia,
            idioma: idioma,
          );
      await ref.read(localeProvider.notifier).setLanguageCode(user.idioma);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: e.message,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: 'unexpected_error',
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    required String email,
    required String firstName,
    required String lastName,
    required String telefon,
    required String contacteEmergencia,
    required String idioma,
    DefaultSharePrivacy? shareLocationPermission,
    List<int>? allowedLocationUserIds,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final updated = await ref.read(authServiceProvider).updateMe(
            email: email,
            firstName: firstName,
            lastName: lastName,
            telefon: telefon,
            contacteEmergencia: contacteEmergencia,
            idioma: idioma,
            shareLocationPermission: shareLocationPermission,
            allowedLocationUserIds: allowedLocationUserIds,
          );
      await ref.read(localeProvider.notifier).setLanguageCode(updated.idioma);
      state = state.copyWith(
        user: updated,
        isSubmitting: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        return false;
      }
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'unexpected_error',
      );
      return false;
    }
  }

  Future<bool> uploadAvatar(String filePath) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final updated = await ref.read(authServiceProvider).uploadAvatar(filePath);
      state = state.copyWith(
        user: updated,
        isSubmitting: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return false;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'unexpected_error',
      );
      return false;
    }
  }

  Future<bool> removeAvatar() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final updated = await ref.read(authServiceProvider).removeAvatar();
      state = state.copyWith(
        user: updated,
        isSubmitting: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return false;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
        fieldErrors: e.fieldErrors,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'unexpected_error',
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    await ref.read(authServiceProvider).logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
