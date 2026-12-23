class FileAttente {
  final int id;
  final String nom;
  final int tempsMoyen;
  final int enAttente;
  final int attenteEstimee;
  final bool priseDistanceActive;

  const FileAttente({
    required this.id,
    required this.nom,
    required this.tempsMoyen,
    required this.enAttente,
    required this.attenteEstimee,
    required this.priseDistanceActive,
  });

  factory FileAttente.fromJson(Map<String, dynamic> j) => FileAttente(
        id: j['id'] as int,
        nom: j['nom'] as String,
        tempsMoyen: j['temps_moyen'] as int,
        enAttente: j['en_attente'] as int,
        attenteEstimee: j['attente_estimee'] as int,
        priseDistanceActive: j['prise_distance_active'] as bool,
      );
}

class Commerce {
  final int id;
  final String nom;
  final String categorie;
  final String adresse;
  final String description;
  final List<FileAttente> files;

  const Commerce({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.adresse,
    required this.description,
    required this.files,
  });

  factory Commerce.fromJson(Map<String, dynamic> j) => Commerce(
        id: j['id'] as int,
        nom: j['nom'] as String,
        categorie: j['categorie'] as String,
        adresse: j['adresse'] as String,
        description: (j['description'] as String?) ?? '',
        files: (j['files'] as List)
            .map((e) => FileAttente.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  int get totalEnAttente => files.fold(0, (somme, f) => somme + f.enAttente);

  /// Attente la plus courte parmi les files du commerce (null s'il n'y en a aucune).
  int? get attenteMin => files.isEmpty
      ? null
      : files.map((f) => f.attenteEstimee).reduce((a, b) => a < b ? a : b);
}