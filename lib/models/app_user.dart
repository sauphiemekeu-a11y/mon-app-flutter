/// Les 4 rôles disponibles dans l'application
enum UserRole { admin, employe, livreur, client }

extension UserRoleExtension on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Administrateur';
      case UserRole.employe:
        return 'Employé';
      case UserRole.livreur:
        return 'Livreur';
      case UserRole.client:
        return 'Client';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.client,
    );
  }
}

class AppUser {
  final String id; // = auth.users.id (uuid)
  final String email;
  final String fullName;
  final UserRole role;
  final String? phone;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'],
      email: map['email'] ?? '',
      fullName: map['full_name'] ?? '',
      role: UserRoleExtension.fromString(map['role'] ?? 'client'),
      phone: map['phone'],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'full_name': fullName,
      'role': role.name,
      'phone': phone,
    };
  }
}
