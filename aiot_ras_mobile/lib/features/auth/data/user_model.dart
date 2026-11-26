// ── Model: User ──────────────────────────────────────────────────────────────
library;

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final bool isActive;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    email: json['email'] as String,
    role: json['role'] as String? ?? 'petugas',
    isActive: json['is_active'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'is_active': isActive,
  };

  String get roleLabel => switch (role) {
    'admin' => 'Admin',
    'petugas' => 'Petugas',
    _ => role,
  };
}
