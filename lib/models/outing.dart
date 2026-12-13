/// Resum d'un Grup Excursionista retornat per l'API.
class HikingGroupSummary {
  final int id;
  final String nom;
  final String slug;

  const HikingGroupSummary({
    required this.id,
    required this.nom,
    required this.slug,
  });

  factory HikingGroupSummary.fromJson(Map<String, dynamic> json) {
    return HikingGroupSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nom: (json['nom'] as String?) ?? '',
      slug: (json['slug'] as String?) ?? '',
    );
  }
}

/// Resum d'una Ruta GPX associada a una Sortida.
class RouteSummary {
  final int id;
  final String nom;
  final String descripcio;
  final String dificultat;
  final int? distanciaM;
  final int? desnivellPositiuM;
  final int? desnivellNegatiuM;
  final bool teGpx;
  final bool teTracat;

  const RouteSummary({
    required this.id,
    required this.nom,
    this.descripcio = '',
    this.dificultat = 'moderada',
    this.distanciaM,
    this.desnivellPositiuM,
    this.desnivellNegatiuM,
    this.teGpx = false,
    this.teTracat = false,
  });

  factory RouteSummary.fromJson(Map<String, dynamic> json) {
    return RouteSummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nom: (json['nom'] as String?) ?? '',
      descripcio: (json['descripcio'] as String?) ?? '',
      dificultat: (json['dificultat'] as String?) ?? 'moderada',
      distanciaM: (json['distancia_m'] as num?)?.toInt(),
      desnivellPositiuM: (json['desnivell_positiu_m'] as num?)?.toInt(),
      desnivellNegatiuM: (json['desnivell_negatiu_m'] as num?)?.toInt(),
      teGpx: (json['te_gpx'] as bool?) ?? false,
      teTracat: (json['te_tracat'] as bool?) ?? false,
    );
  }
}

/// Sortida programada per un Grup Excursionista (`/api/sortides/`).
class Outing {
  final int id;
  final String titol;
  final String titolEfectiu;
  final String descripcio;
  final String dataSortida;
  final String? horaInici;
  final String estat;
  final HikingGroupSummary grup;
  final RouteSummary ruta;
  final List<List<double>> tracatCoordenades;

  const Outing({
    required this.id,
    required this.titol,
    required this.titolEfectiu,
    this.descripcio = '',
    required this.dataSortida,
    this.horaInici,
    required this.estat,
    required this.grup,
    required this.ruta,
    this.tracatCoordenades = const [],
  });

  factory Outing.fromJson(Map<String, dynamic> json) {
    final rawCoords = json['tracat_coordenades'];
    final coords = <List<double>>[];
    if (rawCoords is List) {
      for (final item in rawCoords) {
        if (item is List && item.length >= 2) {
          coords.add([
            (item[0] as num).toDouble(),
            (item[1] as num).toDouble(),
            item.length > 2 ? (item[2] as num).toDouble() : 0.0,
          ]);
        }
      }
    }

    final ruta = RouteSummary.fromJson(
      (json['ruta'] as Map<String, dynamic>?) ?? const {},
    );
    final titol = (json['titol'] as String?) ?? '';

    return Outing(
      id: (json['id'] as num?)?.toInt() ?? 0,
      titol: titol,
      titolEfectiu:
          (json['titol_efectiu'] as String?) ?? (titol.isNotEmpty ? titol : ruta.nom),
      descripcio: (json['descripcio'] as String?) ?? '',
      dataSortida: (json['data_sortida'] as String?) ?? '',
      horaInici: json['hora_inici'] as String?,
      estat: (json['estat'] as String?) ?? 'planificada',
      grup: HikingGroupSummary.fromJson(
        (json['grup'] as Map<String, dynamic>?) ?? const {},
      ),
      ruta: ruta,
      tracatCoordenades: coords,
    );
  }
}
