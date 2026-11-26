// ── Model: Alert ─────────────────────────────────────────────────────────────
library;

class AlertModel {
  const AlertModel({
    required this.id,
    required this.pondId,
    required this.parameter,
    required this.level,
    required this.direction,
    required this.value,
    required this.message,
    required this.triggeredAt,
    this.resolvedAt,
    this.readAt,
    required this.isActive,
  });

  final int id;
  final int pondId;
  final String parameter;
  final String level; // warning | danger
  final String direction; // low | high
  final double value;
  final String message;
  final String triggeredAt;
  final String? resolvedAt;
  final String? readAt;
  final bool isActive;

  bool get isUnread => readAt == null;

  factory AlertModel.fromJson(Map<String, dynamic> json) => AlertModel(
    id: (json['id'] as num).toInt(),
    pondId: (json['pond_id'] as num).toInt(),
    parameter: json['parameter'] as String? ?? '',
    level: json['level'] as String? ?? 'warning',
    direction: json['direction'] as String? ?? 'high',
    value: (json['value'] as num?)?.toDouble() ?? 0,
    message: json['message'] as String? ?? '',
    triggeredAt: json['triggered_at'] as String? ?? '',
    resolvedAt: json['resolved_at'] as String?,
    readAt: json['read_at'] as String?,
    isActive: json['is_active'] as bool? ?? true,
  );
}
