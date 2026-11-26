/// Aturan status bersama sesuai DESIGN.md 5.1/5.4.
library;

class StatusLevels {
  StatusLevels._();

  static const String normal = 'normal';
  static const String warning = 'warning';
  static const String danger = 'danger';
  static const String offline = 'offline';
  static const String noData = 'no_data';
}

/// Status akhir kolam — satu sumber untuk kartu kolam dan jalur ringkasan.
/// Prioritas: Belum ada data > Offline > Bahaya > Waspada > Normal.
String pondDisplayStatus({
  required bool hasReading,
  required bool deviceOffline,
  String? overallStatus,
}) {
  if (!hasReading) return StatusLevels.noData;
  if (deviceOffline) return StatusLevels.offline;
  if (overallStatus == StatusLevels.danger) return StatusLevels.danger;
  if (overallStatus == StatusLevels.warning) return StatusLevels.warning;
  return StatusLevels.normal;
}

/// Status terburuk dari sekumpulan status parameter (danger > warning > normal).
String? worstStatus(Iterable<String?> levels) {
  var worst = StatusLevels.normal;
  var seen = false;
  for (final level in levels) {
    if (level == null) continue;
    seen = true;
    if (level == StatusLevels.danger) return StatusLevels.danger;
    if (level == StatusLevels.warning) worst = StatusLevels.warning;
  }
  return seen ? worst : null;
}

/// Label kata status (DESIGN.md 5.4).
String statusLabel(String? level) => switch (level) {
  StatusLevels.normal => 'Normal',
  StatusLevels.warning => 'Waspada',
  StatusLevels.danger => 'Bahaya',
  StatusLevels.offline => 'Offline',
  StatusLevels.noData => 'Belum ada data',
  _ => 'Belum ada data',
};

class StatusSummary {
  int normal = 0;
  int warning = 0;
  int danger = 0;
  int offline = 0;
  int noData = 0;

  int get total => normal + warning + danger + offline + noData;

  void add(String? level) {
    switch (level) {
      case StatusLevels.normal:
        normal++;
      case StatusLevels.warning:
        warning++;
      case StatusLevels.danger:
        danger++;
      case StatusLevels.offline:
        offline++;
      default:
        noData++;
    }
  }

  static StatusSummary fromLevels(Iterable<String?> levels) {
    final summary = StatusSummary();
    for (final level in levels) {
      summary.add(level);
    }
    return summary;
  }
}

/// Klasifikasi satu titik data memakai ambang dari tabel `thresholds`
/// (bukan angka yang ditulis di klien). Mengikuti urutan backend:
/// di luar danger = bahaya, di luar normal = waspada, sisanya normal.
String classifyValue(
  double? value, {
  double? normalMin,
  double? normalMax,
  double? dangerMin,
  double? dangerMax,
}) {
  if (value == null) return StatusLevels.normal;
  if (dangerMin != null && value < dangerMin) return StatusLevels.danger;
  if (dangerMax != null && value > dangerMax) return StatusLevels.danger;
  if (normalMin != null && value < normalMin) return StatusLevels.warning;
  if (normalMax != null && value > normalMax) return StatusLevels.warning;
  return StatusLevels.normal;
}

/// Teks rentang normal dari ambang (DESIGN.md 5.2): "Normal 6,5 sampai 8,5",
/// "maks 8,5", atau "min 5,0". Kosong bila tidak ada batas.
String normalRangeLabel(
  String? normalMin,
  String? normalMax, {
  String unit = '',
}) {
  final suffix = unit.isEmpty || unit == 'pH' ? '' : ' $unit';
  if (normalMin != null && normalMax != null) {
    return 'Normal $normalMin sampai $normalMax$suffix';
  }
  if (normalMin != null) return 'min $normalMin$suffix';
  if (normalMax != null) return 'maks $normalMax$suffix';
  return '';
}
