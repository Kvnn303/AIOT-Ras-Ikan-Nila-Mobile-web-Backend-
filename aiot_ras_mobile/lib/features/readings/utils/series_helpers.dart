import 'dart:math' as math;

import '../data/reading_model.dart';

/// Fungsi murni untuk grafik pemantauan (DESIGN.md 6.7) agar dapat diuji
/// tanpa widget: posisi waktu, celah offline, dan ringkasan rentang tampil.

/// Posisi X sebuah titik = waktu pembacaan dalam milidetik UTC.
/// Memakai waktu asli (bukan indeks) agar lebar celah offline jujur.
double seriesX(SeriesPoint point) {
  try {
    return DateTime.parse(point.bucketStart)
        .toUtc()
        .millisecondsSinceEpoch
        .toDouble();
  } catch (_) {
    return 0;
  }
}

/// Jarak bucket tipikal (median selisih positif) dalam milidetik.
double typicalInterval(Iterable<SeriesPoint> points) {
  final xs = points.map(seriesX).toList()..sort();
  final diffs = <double>[];
  for (var i = 1; i < xs.length; i++) {
    final diff = xs[i] - xs[i - 1];
    if (diff > 0) diffs.add(diff);
  }
  if (diffs.isEmpty) return 0;
  diffs.sort();
  return diffs[diffs.length ~/ 2];
}

/// Celah data lebih dari 3 kali interval bucket (DESIGN.md 6.7 butir 2).
/// Mengembalikan pasangan x awal dan x akhir celah (tanpa titik data).
List<({double from, double to})> offlineGaps(List<SeriesPoint> points) {
  if (points.length < 2) return const [];
  final interval = typicalInterval(points);
  if (interval <= 0) return const [];
  final gaps = <({double from, double to})>[];
  for (var i = 1; i < points.length; i++) {
    final prev = seriesX(points[i - 1]);
    final next = seriesX(points[i]);
    if (next - prev > interval * 3) {
      gaps.add((from: prev, to: next));
    }
  }
  return gaps;
}

/// Potongan data yang berurutan (diputus pada setiap celah offline) agar
/// garis tidak menyambung lurus melewati periode tanpa data.
List<List<SeriesPoint>> seriesSegments(List<SeriesPoint> points) {
  if (points.isEmpty) return const [];
  final interval = typicalInterval(points);
  final segments = <List<SeriesPoint>>[
    [points.first],
  ];
  for (var i = 1; i < points.length; i++) {
    final gap =
        interval > 0 &&
        seriesX(points[i]) - seriesX(points[i - 1]) > interval * 3;
    if (gap) {
      segments.add([points[i]]);
    } else {
      segments.last.add(points[i]);
    }
  }
  return segments;
}

/// Ringkasan nilai untuk rentang yang sedang tampil (termasuk saat zoom).
class SeriesSummary {
  const SeriesSummary({
    this.current,
    this.min,
    this.average,
    this.max,
    this.currentStatus,
    this.currentTime,
    this.count = 0,
  });

  final double? current;
  final double? min;
  final double? average;
  final double? max;
  final String? currentStatus;
  final String? currentTime;
  final int count;

  bool get isEmpty => count == 0;
}

/// [points] harus sudah terurut naik berdasarkan waktu.
SeriesSummary summarizeSeries(List<SeriesPoint> points) {
  if (points.isEmpty) return const SeriesSummary();

  var min = points.first.avg;
  var max = points.first.avg;
  var total = 0.0;
  for (final point in points) {
    min = math.min(min, point.avg);
    max = math.max(max, point.avg);
    total += point.avg;
  }
  final last = points.last;

  return SeriesSummary(
    current: last.avg,
    min: min,
    average: total / points.length,
    max: max,
    currentStatus: last.status,
    currentTime: last.bucketStart,
    count: points.length,
  );
}

/// Titik yang berada di dalam jendela zoom [fromX, toX].
List<SeriesPoint> pointsInWindow(
  List<SeriesPoint> points,
  double? fromX,
  double? toX,
) {
  if (fromX == null || toX == null) return points;
  return points.where((p) => seriesX(p) >= fromX && seriesX(p) <= toX).toList();
}

/// Titik terdekat dari posisi X pada grafik (dipakai saat scrub).
SeriesPoint? nearestPoint(List<SeriesPoint> points, double x) {
  SeriesPoint? nearest;
  var best = double.infinity;
  for (final point in points) {
    final distance = (seriesX(point) - x).abs();
    if (distance < best) {
      best = distance;
      nearest = point;
    }
  }
  return nearest;
}

/// Interval sumbu Y yang "bulat bersih" (1, 2, 2.5, 5, 10 × 10^n).
double niceInterval(double rawInterval) {
  if (rawInterval <= 0) return 1;
  final exponent = (math.log(rawInterval) / math.ln10).floor();
  final magnitude = math.pow(10, exponent).toDouble();
  final normalized = rawInterval / magnitude;
  final double nice;
  if (normalized <= 1) {
    nice = 1;
  } else if (normalized <= 2) {
    nice = 2;
  } else if (normalized <= 2.5) {
    nice = 2.5;
  } else if (normalized <= 5) {
    nice = 5;
  } else {
    nice = 10;
  }
  return nice * magnitude;
}

/// Menyembunyikan label sumbu X yang terlalu dekat dengan tepi kiri/kanan.
///
/// `fl_chart` selalu menambahkan tick di `min`/`max` lalu menggeser label tepi
/// ke dalam area grafik. Tick interval berikutnya yang jatuh dekat tepi akan
/// bertumpuk dengan label batas (mis. `12:00` dan `13:00`). Label batas tetap
/// ditampilkan; tick lain dalam [edgeFraction] dari tepi disembunyikan.
///
/// [edgeFraction] 0,2 pada lebar plot 284 px (layar 360 px) menjaga jarak
/// antar label minimal ±57 px, sesuai DESIGN.md 6.7 (4–6 label, tidak
/// bertumpuk).
bool hideAxisLabel(
  double value,
  double min,
  double max, {
  double edgeFraction = 0.2,
}) {
  if (!value.isFinite || !min.isFinite || !max.isFinite) return true;
  final span = max - min;
  if (span <= 0) return value != min;
  // Label batas selalu tampil; yang disembunyikan hanya tick di dekatnya.
  if (value == min || value == max) return false;
  final distance = math.min((value - min).abs(), (max - value).abs());
  return distance < span * edgeFraction;
}

/// Memilih batas dan dua tick terdekat ke sepertiga rentang untuk sumbu X.
/// Tick berada pada kelipatan interval absolut seperti fl_chart; jarak pusat
/// label minimal seperempat rentang sehingga perubahan jam tidak menumpuk.
List<double> axisLabelTicks(double min, double max) {
  if (!min.isFinite || !max.isFinite || max <= min) return [min, max];

  final span = max - min;
  final interval = span / 6;
  double nearestTick(double fraction) =>
      ((min + span * fraction) / interval).round() * interval;

  return [min, nearestTick(1 / 3), nearestTick(2 / 3), max];
}
