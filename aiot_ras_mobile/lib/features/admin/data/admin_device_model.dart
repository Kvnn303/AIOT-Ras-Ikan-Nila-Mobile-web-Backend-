/// Model perangkat sesuai skema `Device` pada OpenAPI.
class AdminDevice {
  const AdminDevice({
    required this.id,
    required this.pondId,
    required this.name,
    required this.isActive,
    required this.isOnline,
    this.lastSeenAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int pondId;
  final String name;
  final bool isActive;
  final bool isOnline;
  final String? lastSeenAt;
  final String? createdAt;
  final String? updatedAt;

  factory AdminDevice.fromJson(Map<String, dynamic> json) => AdminDevice(
    id: (json['id'] as num).toInt(),
    pondId: (json['pond_id'] as num).toInt(),
    name: json['name'] as String,
    isActive: json['is_active'] as bool? ?? false,
    isOnline: json['is_online'] as bool? ?? false,
    lastSeenAt: json['last_seen_at'] as String?,
    createdAt: json['created_at'] as String?,
    updatedAt: json['updated_at'] as String?,
  );
}

/// Kunci hanya dibawa sebagai hasil satu kali create, tidak menjadi field model.
class CreatedAdminDevice {
  const CreatedAdminDevice({required this.device, this.plainApiKey});

  final AdminDevice device;
  final String? plainApiKey;
}
