import 'package:cordada/models/location_privacy.dart';

/// Model d'usuari autenticat retornat pel backend Django (`/api/auth/login/`, `/api/auth/me/`).
class AuthUser {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String telefon;
  final String contacteEmergencia;
  final String idioma;
  final String? avatarUrl;
  final DefaultSharePrivacy shareLocationPermission;
  final List<int> allowedLocationUserIds;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.telefon = '',
    this.contacteEmergencia = '',
    this.idioma = 'ca',
    this.avatarUrl,
    this.shareLocationPermission = DefaultSharePrivacy.club,
    this.allowedLocationUserIds = const [],
  });

  String get displayName {
    final full = '$firstName $lastName'.trim();
    return full.isNotEmpty ? full : username;
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      firstName: (json['first_name'] as String?) ?? '',
      lastName: (json['last_name'] as String?) ?? '',
      telefon: (json['telefon'] as String?) ?? '',
      contacteEmergencia: (json['contacte_emergencia'] as String?) ?? '',
      idioma: (json['idioma'] as String?) ?? 'ca',
      avatarUrl: json['avatar'] as String?,
      shareLocationPermission: DefaultSharePrivacy.fromApiValue(
        json['share_location_permission'] as String?,
      ),
      allowedLocationUserIds: (json['ubicacio_usuaris_permesos'] is List)
          ? (json['ubicacio_usuaris_permesos'] as List)
              .whereType<num>()
              .map((n) => n.toInt())
              .toList()
          : const [],
    );
  }

  Map<String, dynamic> toPatchJson() {
    return {
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'telefon': telefon,
      'contacte_emergencia': contacteEmergencia,
      'idioma': idioma,
      'share_location_permission': shareLocationPermission.apiValue,
      'ubicacio_usuaris_permesos': allowedLocationUserIds,
    };
  }

  AuthUser copyWith({
    int? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? telefon,
    String? contacteEmergencia,
    String? idioma,
    String? avatarUrl,
    bool clearAvatar = false,
    DefaultSharePrivacy? shareLocationPermission,
    List<int>? allowedLocationUserIds,
  }) {
    return AuthUser(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      telefon: telefon ?? this.telefon,
      contacteEmergencia: contacteEmergencia ?? this.contacteEmergencia,
      idioma: idioma ?? this.idioma,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      shareLocationPermission:
          shareLocationPermission ?? this.shareLocationPermission,
      allowedLocationUserIds:
          allowedLocationUserIds ?? this.allowedLocationUserIds,
    );
  }
}
