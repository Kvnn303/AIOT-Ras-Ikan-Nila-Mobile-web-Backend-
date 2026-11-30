/// Ringkasan agregat admin dari endpoint `/admin/summary`.
class AdminSummary {
  const AdminSummary({
    required this.ponds,
    required this.devices,
    required this.alerts,
    required this.users,
    required this.generatedAt,
  });

  final AdminPondSummary ponds;
  final AdminDeviceSummary devices;
  final AdminAlertSummary alerts;
  final AdminUserSummary users;
  final DateTime? generatedAt;

  factory AdminSummary.fromJson(Map<String, dynamic> json) => AdminSummary(
    ponds: AdminPondSummary.fromJson(_map(json['ponds'])),
    devices: AdminDeviceSummary.fromJson(_map(json['devices'])),
    alerts: AdminAlertSummary.fromJson(_map(json['alerts'])),
    users: AdminUserSummary.fromJson(_map(json['users'])),
    generatedAt: _dateTime(json['generated_at']),
  );
}

class AdminPondSummary {
  const AdminPondSummary({
    required this.total,
    required this.active,
    required this.byStatus,
  });

  final int total;
  final int active;
  final Map<String, int> byStatus;

  factory AdminPondSummary.fromJson(Map<String, dynamic> json) {
    final rawStatus = _map(json['by_status']);
    return AdminPondSummary(
      total: _int(json['total']),
      active: _int(json['active']),
      byStatus: {
        for (final key in const [
          'normal',
          'warning',
          'danger',
          'offline',
          'no_data',
        ])
          key: _int(rawStatus[key]),
      },
    );
  }
}

class AdminDeviceSummary {
  const AdminDeviceSummary({
    required this.total,
    required this.active,
    required this.offline,
  });

  final int total;
  final int active;
  final int offline;

  factory AdminDeviceSummary.fromJson(Map<String, dynamic> json) =>
      AdminDeviceSummary(
        total: _int(json['total']),
        active: _int(json['active']),
        offline: _int(json['offline']),
      );
}

class AdminAlertSummary {
  const AdminAlertSummary({required this.active, required this.unread});

  final int active;
  final int unread;

  factory AdminAlertSummary.fromJson(Map<String, dynamic> json) =>
      AdminAlertSummary(
        active: _int(json['active']),
        unread: _int(json['unread']),
      );
}

class AdminUserSummary {
  const AdminUserSummary({
    required this.total,
    required this.active,
    required this.admin,
    required this.petugas,
    required this.googleLinked,
  });

  final int total;
  final int active;
  final int admin;
  final int petugas;
  final int googleLinked;

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) =>
      AdminUserSummary(
        total: _int(json['total']),
        active: _int(json['active']),
        admin: _int(json['admin']),
        petugas: _int(json['petugas']),
        googleLinked: _int(json['google_linked']),
      );
}

Map<String, dynamic> _map(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : const {};

int _int(Object? value) => value is num ? value.toInt() : 0;

DateTime? _dateTime(Object? value) => value is String
    ? DateTime.tryParse(value)?.toUtc()
    : null;
