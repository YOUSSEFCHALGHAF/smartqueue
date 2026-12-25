class Alerte {
  final int id;
  final String titre;
  final String message;
  final bool lue;
  final DateTime date;

  const Alerte({
    required this.id,
    required this.titre,
    required this.message,
    required this.lue,
    required this.date,
  });

  factory Alerte.fromJson(Map<String, dynamic> json) => Alerte(
        id: json['id'] as int,
        titre: json['titre'] as String,
        message: json['message'] as String,
        lue: json['lue'] as bool? ?? false,
        date: DateTime.parse(json['date_envoi'] as String).toLocal(),
      );
}