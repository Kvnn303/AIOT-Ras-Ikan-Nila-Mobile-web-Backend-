// ── Model: SensorReading ──────────────────────────────────────────────────────
library;

/// Satu baris dari GET /api/ponds/{id}/readings
class SensorReadingModel {
  const SensorReadingModel({
    required this.id,
    required this.pondId,
    this.deviceId,
    this.recordedAt,
    this.ph,
    this.temperature,
    this.ammonia,
    this.turbidity,
    this.waterLevel,
    this.dissolvedOxygen,
  });

  final int id;
  final int pondId;
  final int? deviceId;
  final String? recordedAt;
  final double? ph;
  final double? temperature;
  final double? ammonia;
  final double? turbidity;
  final double? waterLevel;
  final double? dissolvedOxygen;

  factory SensorReadingModel.fromJson(Map<String, dynamic> json) =>
      SensorReadingModel(
        id: (json['id'] as num).toInt(),
        pondId: (json['pond_id'] as num).toInt(),
        deviceId: (json['device_id'] as num?)?.toInt(),
        recordedAt: json['recorded_at'] as String?,
        ph: (json['ph'] as num?)?.toDouble(),
        temperature: (json['temperature'] as num?)?.toDouble(),
        ammonia: (json['ammonia'] as num?)?.toDouble(),
        turbidity: (json['turbidity'] as num?)?.toDouble(),
        waterLevel: (json['water_level'] as num?)?.toDouble(),
        dissolvedOxygen: (json['dissolved_oxygen'] as num?)?.toDouble(),
      );

  double? valueFor(String param) => switch (param) {
    'ph' => ph,
    'temperature' => temperature,
    'ammonia' => ammonia,
    'turbidity' => turbidity,
    'water_level' => waterLevel,
    'dissolved_oxygen' => dissolvedOxygen,
    _ => null,
  };
}

// ── Model: LatestReading (GET /api/ponds/{id}/readings/latest) ────────────────

class ParameterReading {
  const ParameterReading({
    required this.value,
    required this.label,
    required this.unit,
    required this.status,
    this.direction,
    this.message,
  });

  final double? value;
  final String label;
  final String unit;
  final String status; // normal | warning | danger
  final String? direction;
  final String? message;

  factory ParameterReading.fromJson(Map<String, dynamic> json) =>
      ParameterReading(
        value: (json['value'] as num?)?.toDouble(),
        label: json['label'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        status: json['status'] as String? ?? 'normal',
        direction: json['direction'] as String?,
        message: json['message'] as String?,
      );
}

class LatestReadingResponse {
  const LatestReadingResponse({
    required this.pondId,
    required this.pondName,
    this.readingId,
    this.recordedAt,
    required this.deviceOffline,
    required this.parameters,
  });

  final int pondId;
  final String pondName;
  final int? readingId;
  final String? recordedAt;
  final bool deviceOffline;
  final Map<String, ParameterReading> parameters;

  factory LatestReadingResponse.fromJson(Map<String, dynamic> json) {
    final rawParams = json['parameters'] as Map<String, dynamic>? ?? {};
    final params = rawParams.map(
      (k, v) =>
          MapEntry(k, ParameterReading.fromJson(v as Map<String, dynamic>)),
    );
    return LatestReadingResponse(
      pondId: (json['pond_id'] as num).toInt(),
      pondName: json['pond_name'] as String? ?? '',
      readingId: (json['reading_id'] as num?)?.toInt(),
      recordedAt: json['recorded_at'] as String?,
      deviceOffline: json['device_offline'] as bool? ?? false,
      parameters: params,
    );
  }
}

// ── Model: SeriesPoint (GET /api/ponds/{id}/readings/series) ──────────────────

class SeriesPoint {
  const SeriesPoint({
    required this.bucketStart,
    required this.avg,
    required this.min,
    required this.max,
    required this.count,
    this.status = 'normal',
  });

  final String bucketStart; // ISO 8601
  final double avg;
  final double min;
  final double max;
  final int count;

  /// Status titik dari ThresholdEvaluator (backend), bukan dihitung di klien.
  final String status;

  factory SeriesPoint.fromJson(Map<String, dynamic> json) => SeriesPoint(
    bucketStart: json['bucket_start'] as String? ?? '',
    avg: (json['avg'] as num?)?.toDouble() ?? 0,
    min: (json['min'] as num?)?.toDouble() ?? 0,
    max: (json['max'] as num?)?.toDouble() ?? 0,
    count: (json['count'] as num?)?.toInt() ?? 0,
    status: json['status'] as String? ?? 'normal',
  );
}

class SeriesResponse {
  const SeriesResponse({
    required this.pondId,
    required this.parameter,
    required this.bucket,
    required this.data,
  });

  final int pondId;
  final String parameter;
  final String bucket;
  final List<SeriesPoint> data;

  factory SeriesResponse.fromJson(Map<String, dynamic> json) => SeriesResponse(
    pondId: (json['pond_id'] as num).toInt(),
    parameter: json['parameter'] as String? ?? '',
    bucket: json['bucket'] as String? ?? 'hour',
    data: (json['data'] as List<dynamic>? ?? [])
        .map((e) => SeriesPoint.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
