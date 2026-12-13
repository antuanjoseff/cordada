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
    );
  }
}
