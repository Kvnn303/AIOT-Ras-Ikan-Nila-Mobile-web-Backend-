/// Model pengguna sesuai skema `User` pada OpenAPI.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    this.googleLinked = false,
    this.lastLoginAt,
    this.lastLoginMethod,
    this.emailVerifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final bool googleLinked;
  final DateTime? lastLoginAt;
  final String? lastLoginMethod;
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
    googleLinked: json['google_linked'] is bool
        ? json['google_linked'] as bool
        : false,
    lastLoginAt: json['last_login_at'] is String
        ? DateTime.tryParse(json['last_login_at'] as String)?.toUtc()
        : null,
    lastLoginMethod: switch (json['last_login_method']) {
      'password' => 'password',
      'google' => 'google',
      _ => null,
    },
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
    'google_linked': googleLinked,
    'last_login_at': lastLoginAt?.toUtc().toIso8601String(),
    'last_login_method': lastLoginMethod,
    'email_verified_at': emailVerifiedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  AdminUser copyWith({
    String? name,
    String? email,
    String? role,
    bool? isActive,
    bool? googleLinked,
    DateTime? lastLoginAt,
    String? lastLoginMethod,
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
        googleLinked: googleLinked ?? this.googleLinked,
        lastLoginAt: lastLoginAt ?? this.lastLoginAt,
        lastLoginMethod: lastLoginMethod ?? this.lastLoginMethod,
        emailVerifiedAt: emailVerifiedAt ?? this.emailVerifiedAt,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
