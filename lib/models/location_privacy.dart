/// Preferència per defecte de compartició d'ubicació al Perfil d'usuari.
enum DefaultSharePrivacy {
  none('ningu'),
  club('centre'),
  selectedMembers('seleccionats'),
  everyone('tots');

  final String apiValue;
  const DefaultSharePrivacy(this.apiValue);

  static DefaultSharePrivacy fromApiValue(String? raw) {
    switch (raw) {
      case 'ningu':
      case 'none':
        return DefaultSharePrivacy.none;
      case 'seleccionats':
      case 'selected':
        return DefaultSharePrivacy.selectedMembers;
      case 'tots':
      case 'everyone':
      case 'all':
        return DefaultSharePrivacy.everyone;
      case 'centre':
      case 'club':
      default:
        return DefaultSharePrivacy.club;
    }
  }

  SessionShareScope toSessionScope() {
    switch (this) {
      case DefaultSharePrivacy.none:
        return SessionShareScope.none;
      case DefaultSharePrivacy.club:
      case DefaultSharePrivacy.selectedMembers:
        return SessionShareScope.club;
      case DefaultSharePrivacy.everyone:
        return SessionShareScope.everyone;
    }
  }
}

/// Membre d'un centre excursionista compartit (`GET /api/grups/companys/`).
class ClubMember {
  final int id;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final List<String> clubs;

  const ClubMember({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.clubs = const [],
  });

  String get initials {
    final parts = displayName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return parts.isEmpty ? '?' : parts;
  }

  factory ClubMember.fromJson(Map<String, dynamic> json) {
    final username = (json['username'] as String?) ?? '';
    final full = (json['nom_complet'] as String?) ?? '';
    final rawClubs = json['grups'];
    return ClubMember(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: username,
      displayName: full.isNotEmpty ? full : username,
      avatarUrl: json['avatar'] as String?,
      clubs: rawClubs is List
          ? rawClubs.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Abast temporal de compartició per a la sessió de gravació actual.
enum SessionShareScope {
  none('ningu'),
  outingGroup('sortida'),
  club('centre'),
  everyone('tots');

  final String apiValue;
  const SessionShareScope(this.apiValue);

  bool get isSharing => this != SessionShareScope.none;
}

/// Posició compartida d'un altre usuari / company al mapa.
class PeerLocation {
  final int userId;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? clubName;
  final int? outingId;
  final double latitude;
  final double longitude;
  final double? elevation;
  final DateTime updatedAt;
  final String status;

  const PeerLocation({
    required this.userId,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.clubName,
    this.outingId,
    required this.latitude,
    required this.longitude,
    this.elevation,
    required this.updatedAt,
    this.status = 'en_curs',
  });

  /// Verd = actualitzat recentment (< 5 min), Taronja = retardat / sync offline.
  bool isRecent({DateTime? now}) {
    final ref = now ?? DateTime.now();
    return ref.difference(updatedAt).inMinutes < 5;
  }

  String get initials {
    final parts = displayName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return parts.isEmpty ? '?' : parts;
  }

  factory PeerLocation.fromApiJson(
    Map<String, dynamic> json, {
    int? outingId,
    String? clubName,
  }) {
    final rawTs = json['timestamp'] as String?;
    final parsedTs =
        rawTs != null ? DateTime.tryParse(rawTs)?.toLocal() : null;
    final username = (json['username'] as String?) ?? '';
    final fullName = (json['nom_complet'] as String?) ?? '';

    return PeerLocation(
      userId: (json['usuari_id'] as num?)?.toInt() ?? 0,
      username: username,
      displayName: fullName.isNotEmpty ? fullName : username,
      avatarUrl: json['avatar'] as String?,
      clubName: clubName ?? (json['grup'] as String?),
      outingId: outingId,
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lon'] as num).toDouble(),
      elevation: (json['ele'] as num?)?.toDouble(),
      updatedAt: parsedTs ?? DateTime.now(),
      status: (json['estat'] as String?) ?? 'en_curs',
    );
  }
}
