class AppUser {
  final int id;
  final String email;
  final String nom;
  final String role;

  const AppUser({required this.id, required this.email, required this.nom, required this.role});

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as int,
        email: j['email'] as String,
        nom: j['nom'] as String,
        role: j['role'] as String,
      );

  bool get estClient => role == 'client';
  bool get estCommercant => role == 'commercant';
  bool get estAdmin => role == 'admin';
}