// ── Model: Threshold ─────────────────────────────────────────────────────────
library;

class ThresholdModel {
  const ThresholdModel({
    required this.id,
    required this.parameter,
    required this.label,
    required this.unit,
    this.decimals = 2,
    this.normalMin,
    this.normalMax,
    this.dangerMin,
    this.dangerMax,
  });

  final int id;
  final String parameter;
  final String label;
  final String unit;

  /// Jumlah desimal dari backend (`SensorParameter::decimals`). API lama
  /// tanpa kunci ini memakai 2, sama dengan aturan backend.
  final int decimals;
  final double? normalMin;
  final double? normalMax;
  final double? dangerMin;
  final double? dangerMax;

  factory ThresholdModel.fromJson(Map<String, dynamic> json) => ThresholdModel(
    id: (json['id'] as num).toInt(),
    parameter: json['parameter'] as String,
    label: json['label'] as String? ?? json['parameter'] as String,
    unit: json['unit'] as String? ?? '',
    decimals: (json['decimals'] as num?)?.toInt() ?? 2,
    normalMin: (json['normal_min'] as num?)?.toDouble(),
    normalMax: (json['normal_max'] as num?)?.toDouble(),
    dangerMin: (json['danger_min'] as num?)?.toDouble(),
    dangerMax: (json['danger_max'] as num?)?.toDouble(),
  );
}
