/// Model ambang batas sesuai skema `Threshold` pada OpenAPI.
class AdminThreshold {
  const AdminThreshold({
    required this.id,
    required this.parameter,
    required this.label,
    required this.unit,
    required this.decimals,
    this.normalMin,
    this.normalMax,
    this.dangerMin,
    this.dangerMax,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String parameter;
  final String label;
  final String unit;
  final int decimals;
  final double? normalMin;
  final double? normalMax;
  final double? dangerMin;
  final double? dangerMax;
  final String? createdAt;
  final String? updatedAt;

  AdminThreshold copyWith({
    int? id,
    String? parameter,
    String? label,
    String? unit,
    int? decimals,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
    String? createdAt,
    String? updatedAt,
  }) =>
      AdminThreshold(
        id: id ?? this.id,
        parameter: parameter ?? this.parameter,
        label: label ?? this.label,
        unit: unit ?? this.unit,
        decimals: decimals ?? this.decimals,
        normalMin: normalMin,
        normalMax: normalMax,
        dangerMin: dangerMin,
        dangerMax: dangerMax,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory AdminThreshold.fromJson(Map<String, dynamic> json) =>
      AdminThreshold(
        id: (json['id'] as num?)?.toInt(),
        parameter: json['parameter'] as String,
        label: json['label'] as String? ?? json['parameter'] as String,
        unit: json['unit'] as String? ?? '',
        decimals: (json['decimals'] as num?)?.toInt() ?? 2,
        normalMin: (json['normal_min'] as num?)?.toDouble(),
        normalMax: (json['normal_max'] as num?)?.toDouble(),
        dangerMin: (json['danger_min'] as num?)?.toDouble(),
        dangerMax: (json['danger_max'] as num?)?.toDouble(),
        createdAt: json['created_at'] as String?,
        updatedAt: json['updated_at'] as String?,
      );
}
