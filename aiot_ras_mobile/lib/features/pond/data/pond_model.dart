// ── Model: Pond ───────────────────────────────────────────────────────────────
library;

import '../../../core/utils/status_utils.dart';

/// Nilai terbaru satu parameter dari `latest_reading` pada GET /api/ponds.
class PondParameterLatest {
  const PondParameterLatest({
    required this.value,
    required this.unit,
    required this.status,
  });

  final double? value;
  final String unit;

  /// normal | warning | danger, null bila parameter belum punya nilai.
  final String? status;

  factory PondParameterLatest.fromJson(Map<String, dynamic> json) =>
      PondParameterLatest(
        value: (json['value'] as num?)?.toDouble(),
        unit: json['unit'] as String? ?? '',
        status: json['status'] as String?,
      );
}

class PondLatestReading {
  const PondLatestReading({this.recordedAt, required this.parameters});

  /// ISO 8601 (UTC)
  final String? recordedAt;
  final Map<String, PondParameterLatest> parameters;

  factory PondLatestReading.fromJson(Map<String, dynamic> json) {
    final raw = json['parameters'] as Map<String, dynamic>? ?? {};
    return PondLatestReading(
      recordedAt: json['recorded_at'] as String?,
      parameters: raw.map(
        (key, value) => MapEntry(
          key,
          PondParameterLatest.fromJson(value as Map<String, dynamic>),
        ),
      ),
    );
  }
}

class PondModel {
  const PondModel({
    required this.id,
    required this.name,
    required this.location,
    required this.isActive,
    this.overallStatus,
    required this.activeAlertsCount,
    required this.deviceOffline,
    this.lastReadingAt,
    this.latestReading,
  });

  final int id;
  final String name;
  final String location;
  final bool isActive;

  /// null = belum ada data, 'normal' | 'warning' | 'danger'
  final String? overallStatus;
  final int activeAlertsCount;
  final bool deviceOffline;

  /// ISO 8601 string atau null
  final String? lastReadingAt;

  /// Ringkasan enam parameter dari GET /api/ponds (bila tersedia).
  final PondLatestReading? latestReading;

  bool get hasReading => latestReading != null || lastReadingAt != null;

  /// Status akhir kolam (DESIGN.md 5.1).
  String get displayStatus => pondDisplayStatus(
    hasReading: hasReading,
    deviceOffline: deviceOffline,
    overallStatus: overallStatus,
  );

  PondParameterLatest? parameter(String key) => latestReading?.parameters[key];

  factory PondModel.fromJson(Map<String, dynamic> json) => PondModel(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    location: json['location'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? true,
    overallStatus: json['overall_status'] as String?,
    activeAlertsCount: (json['active_alerts_count'] as num?)?.toInt() ?? 0,
    deviceOffline: json['device_offline'] as bool? ?? false,
    lastReadingAt: json['last_reading_at'] as String?,
    latestReading: json['latest_reading'] is Map<String, dynamic>
        ? PondLatestReading.fromJson(
            json['latest_reading'] as Map<String, dynamic>,
          )
        : null,
  );
}
