/// Model pengguna sesuai skema `User` pada OpenAPI.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    this.emailVerifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final String? emailVerifiedAt;
  final String? createdAt;
  final String? updatedAt;

  String get roleLabel => switch (role) {
    'admin' => 'Admin',
    'petugas' => 'Petugas',
    _ => role,
  };

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    email: json['email'] as String,
    role: json['role'] as String,
    isActive: json['is_active'] as bool,
    emailVerifiedAt: json['email_verified_at'] as String?,
    createdAt: json['created_at'] as String?,
    updatedAt: json['updated_at'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'is_active': isActive,
    'email_verified_at': emailVerifiedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  AdminUser copyWith({
    String? name,
    String? email,
    String? role,
    bool? isActive,
    String? emailVerifiedAt,
    String? createdAt,
    String? updatedAt,
  }) =>
      AdminUser(
        id: id,
        name: name ?? this.name,
        email: email ?? this.email,
        role: role ?? this.role,
        isActive: isActive ?? this.isActive,
        emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
