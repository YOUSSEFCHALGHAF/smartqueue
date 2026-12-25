/// Le commerce du commerçant connecté (GET /commercant/commerce/).
class MonCommerce {
  final int id;
  final String nom;
  final String categorie;
  final String adresse;
  final String statut; // en_attente | valide | suspendu

  const MonCommerce({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.adresse,
    required this.statut,
  });

  factory MonCommerce.fromJson(Map<String, dynamic> j) => MonCommerce(
        id: j['id'] as int,
        nom: j['nom'] as String,
        categorie: j['categorie'] as String,
        adresse: j['adresse'] as String,
        statut: j['statut'] as String,
      );

  bool get valide => statut == 'valide';
}

/// Une file telle que la configure le commerçant.
class FileConfig {
  final int id;
  final String nom;
  final int tempsMoyen;
  final int capaciteMax;
  final int rayonMetres;
  final bool priseDistanceActive;
  final bool active;
  final int enAttente;
  final int attenteEstimee;

  const FileConfig({
    required this.id,
    required this.nom,
    required this.tempsMoyen,
    required this.capaciteMax,
    required this.rayonMetres,
    required this.priseDistanceActive,
    required this.active,
    required this.enAttente,
    required this.attenteEstimee,
  });

  factory FileConfig.fromJson(Map<String, dynamic> j) => FileConfig(
        id: j['id'] as int,
        nom: j['nom'] as String,
        tempsMoyen: j['temps_moyen'] as int,
        capaciteMax: j['capacite_max'] as int,
        rayonMetres: j['rayon_metres'] as int,
        priseDistanceActive: j['prise_distance_active'] as bool,
        active: j['active'] as bool,
        enAttente: j['en_attente'] as int,
        attenteEstimee: j['attente_estimee'] as int,
      );
}

/// Un ticket vu par le commerçant (avec le nom du client).
class TicketGestion {
  final int id;
  final String code;
  final String clientNom;
  final String statut;
  final DateTime dateCreation;

  const TicketGestion({
    required this.id,
    required this.code,
    required this.clientNom,
    required this.statut,
    required this.dateCreation,
  });

  factory TicketGestion.fromJson(Map<String, dynamic> j) => TicketGestion(
        id: j['id'] as int,
        code: j['code'] as String,
        clientNom: j['client_nom'] as String,
        statut: j['statut'] as String,
        dateCreation: DateTime.parse(j['date_creation'] as String).toLocal(),
      );

  bool get enCours => statut == 'en_cours';
}

class UtilisateurAdmin {
  final int id;
  final String email;
  final String nom;
  final String role;
  final bool actif;

  const UtilisateurAdmin({
    required this.id,
    required this.email,
    required this.nom,
    required this.role,
    required this.actif,
  });

  factory UtilisateurAdmin.fromJson(Map<String, dynamic> j) => UtilisateurAdmin(
        id: j['id'] as int,
        email: j['email'] as String,
        nom: j['nom'] as String,
        role: j['role'] as String,
        actif: j['is_active'] as bool,
      );
}

class CommerceAdmin {
  final int id;
  final String nom;
  final String categorie;
  final String adresse;
  final String siret;
  final String statut;
  final String proprietaireEmail;

  const CommerceAdmin({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.adresse,
    required this.siret,
    required this.statut,
    required this.proprietaireEmail,
  });

  factory CommerceAdmin.fromJson(Map<String, dynamic> j) => CommerceAdmin(
        id: j['id'] as int,
        nom: j['nom'] as String,
        categorie: j['categorie'] as String,
        adresse: j['adresse'] as String,
        siret: j['siret'] as String,
        statut: j['statut'] as String,
        proprietaireEmail: j['proprietaire_email'] as String,
      );
}

class StatsAdmin {
  final int commercesActifs;
  final int commercesAValider;
  final int clients;
  final int ticketsAujourdhui;
  final int ticketsTraites;
  final double attenteMoyenneMin;
  final List<({String jour, int total})> ticketsParJour;

  const StatsAdmin({
    required this.commercesActifs,
    required this.commercesAValider,
    required this.clients,
    required this.ticketsAujourdhui,
    required this.ticketsTraites,
    required this.attenteMoyenneMin,
    required this.ticketsParJour,
  });

  factory StatsAdmin.fromJson(Map<String, dynamic> j) => StatsAdmin(
        commercesActifs: j['commerces_actifs'] as int,
        commercesAValider: j['commerces_a_valider'] as int,
        clients: j['clients'] as int,
        ticketsAujourdhui: j['tickets_aujourdhui'] as int,
        ticketsTraites: j['tickets_traites'] as int,
        attenteMoyenneMin: (j['attente_moyenne_min'] as num).toDouble(),
        ticketsParJour: [
          for (final e in j['tickets_par_jour'] as List)
            (jour: e['jour'] as String, total: e['total'] as int),
        ],
      );
}