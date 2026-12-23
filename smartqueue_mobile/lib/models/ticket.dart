class Ticket {
  final int id;
  final String code;
  final int fileId;
  final String fileNom;
  final String commerceNom;
  final String statut;
  final int? personnesDevant;
  final int attenteEstimee;
  final DateTime dateCreation;

  const Ticket({
    required this.id,
    required this.code,
    required this.fileId,
    required this.fileNom,
    required this.commerceNom,
    required this.statut,
    required this.personnesDevant,
    required this.attenteEstimee,
    required this.dateCreation,
  });

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j['id'] as int,
        code: j['code'] as String,
        fileId: j['file'] as int,
        fileNom: j['file_nom'] as String,
        commerceNom: j['commerce_nom'] as String,
        statut: j['statut'] as String,
        personnesDevant: j['personnes_devant'] as int?,
        attenteEstimee: j['attente_estimee'] as int,
        dateCreation: DateTime.parse(j['date_creation'] as String).toLocal(),
      );

  bool get actif => statut == 'en_attente' || statut == 'en_cours';
  bool get enCours => statut == 'en_cours';
}

/// État général d'une file, reçu par WebSocket (aucune donnée personnelle).
class FileEtat {
  final int fileId;
  final String nom;
  final int enAttente;
  final String? enCours;
  final int attenteEstimee;
  final bool priseDistanceActive;

  const FileEtat({
    required this.fileId,
    required this.nom,
    required this.enAttente,
    required this.enCours,
    required this.attenteEstimee,
    required this.priseDistanceActive,
  });

  factory FileEtat.fromJson(Map<String, dynamic> j) => FileEtat(
        fileId: j['file_id'] as int,
        nom: j['nom'] as String,
        enAttente: j['en_attente'] as int,
        enCours: j['en_cours'] as String?,
        attenteEstimee: j['attente_estimee'] as int,
        priseDistanceActive: j['prise_distance_active'] as bool,
      );
}