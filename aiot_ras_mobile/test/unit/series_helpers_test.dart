import 'package:aiot_ras_mobile/features/readings/data/reading_model.dart';
import 'package:aiot_ras_mobile/features/readings/utils/series_helpers.dart';
import 'package:flutter_test/flutter_test.dart';

SeriesPoint point(DateTime at, double avg, {String status = 'normal'}) =>
    SeriesPoint(
      bucketStart: at.toUtc().toIso8601String(),
      avg: avg,
      min: avg - 0.1,
      max: avg + 0.1,
      count: 1,
      status: status,
    );

void main() {
  final base = DateTime.utc(2026, 11, 19, 8);

  group('Grafik: jumlah titik', () {
    test('nol titik: ringkasan kosong dan tanpa celah', () {
      final summary = summarizeSeries(const []);

      expect(summary.isEmpty, isTrue);
      expect(summary.current, isNull);
      expect(summary.min, isNull);
      expect(summary.average, isNull);
      expect(summary.max, isNull);
      expect(offlineGaps(const []), isEmpty);
      expect(seriesSegments(const []), isEmpty);
    });

    test('satu titik: ringkasan berisi nilai itu dan tanpa celah', () {
      final points = [point(base, 7.15, status: 'warning')];
      final summary = summarizeSeries(points);

      expect(summary.count, 1);
      expect(summary.current, 7.15);
      expect(summary.min, 7.15);
      expect(summary.average, 7.15);
      expect(summary.max, 7.15);
      expect(summary.currentStatus, 'warning');
      expect(offlineGaps(points), isEmpty);
      expect(seriesSegments(points).length, 1);
    });

    test('banyak titik: ringkasan Min/Rata-rata/Maks benar', () {
      final points = [
        point(base, 7.0),
        point(base.add(const Duration(hours: 1)), 7.4),
        point(base.add(const Duration(hours: 2)), 8.0, status: 'danger'),
      ];
      final summary = summarizeSeries(points);

      expect(summary.count, 3);
      expect(summary.current, 8.0);
      expect(summary.currentStatus, 'danger');
      expect(summary.min, 7.0);
      expect(summary.max, 8.0);
      expect(summary.average, closeTo(7.4667, 0.0001));
    });
  });

  group('Grafik: celah offline', () {
    test('celah > 3x interval bucket memutus garis dan menjadi pita', () {
      final points = [
        point(base, 7.0),
        point(base.add(const Duration(hours: 1)), 7.1),
        point(base.add(const Duration(hours: 2)), 7.2),
        // Data hilang 6 jam.
        point(base.add(const Duration(hours: 8)), 7.3),
        point(base.add(const Duration(hours: 9)), 7.4),
      ];

      final gaps = offlineGaps(points);
      expect(gaps.length, 1);
      expect(
        gaps.first.from,
        base.add(const Duration(hours: 2)).millisecondsSinceEpoch.toDouble(),
      );
      expect(
        gaps.first.to,
        base.add(const Duration(hours: 8)).millisecondsSinceEpoch.toDouble(),
      );

      final segments = seriesSegments(points);
      expect(segments.length, 2);
      expect(segments.first.length, 3);
      expect(segments.last.length, 2);
    });

    test('selisih merata tidak dianggap celah', () {
      final points = [
        for (var i = 0; i < 6; i++)
          point(base.add(Duration(hours: i)), 7.0 + i * 0.05),
      ];

      expect(offlineGaps(points), isEmpty);
      expect(seriesSegments(points).length, 1);
    });
  });

  group('Grafik: zoom dan scrub', () {
    final points = [
      point(base, 7.0),
      point(base.add(const Duration(hours: 1)), 7.2),
      point(base.add(const Duration(hours: 2)), 7.4),
      point(base.add(const Duration(hours: 3)), 7.6),
    ];

    test('jendela zoom hanya memuat titik di dalamnya', () {
      final from = base
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch
          .toDouble();
      final to = base
          .add(const Duration(hours: 2))
          .millisecondsSinceEpoch
          .toDouble();

      final inside = pointsInWindow(points, from, to);
      expect(inside.length, 2);
      expect(inside.first.avg, 7.2);
      expect(inside.last.avg, 7.4);
    });

    test('tanpa zoom semua titik tampil', () {
      expect(pointsInWindow(points, null, null).length, points.length);
    });

    test('scrub memilih titik terdekat dari posisi jari', () {
      final nearSecond = base
          .add(const Duration(hours: 1, minutes: 20))
          .millisecondsSinceEpoch
          .toDouble();
      expect(nearestPoint(points, nearSecond)?.avg, 7.2);

      final nearLast = base
          .add(const Duration(hours: 2, minutes: 50))
          .millisecondsSinceEpoch
          .toDouble();
      expect(nearestPoint(points, nearLast)?.avg, 7.6);
    });

    test('interval sumbu Y membulat bersih', () {
      expect(niceInterval(0.4), 0.5);
      expect(niceInterval(1), 1);
      expect(niceInterval(2.2), 2.5);
      expect(niceInterval(0), 1);
    });
  });

  group('Grafik: label sumbu X', () {
    const plotWidth = 284.0;

    /// Tick yang dihasilkan fl_chart: batas min/max + kelipatan interval
    /// absolut (epoch), sama seperti `AxisChartHelper.iterateThroughAxis`.
    List<double> axisTicks(double min, double max, double interval) {
      final ticks = <double>[min];
      var index = (min / interval).ceil();
      var value = index * interval;
      if (value == min) index++;
      while (value < max) {
        ticks.add(value);
        index++;
        value = index * interval;
      }
      ticks.add(max);
      return ticks;
    }

    void expectReadable(double spanMillis, DateTime from, String label) {
      final min = from.millisecondsSinceEpoch.toDouble();
      final max = min + spanMillis;
      final availableTicks = axisTicks(min, max, spanMillis / 6);
      final visible = axisLabelTicks(min, max);

      expect(
        visible.length,
        inInclusiveRange(4, 6),
        reason: '$label harus menampilkan 4–6 label waktu',
      );
      expect(visible.first, min, reason: 'label batas awal tetap tampil');
      expect(visible.last, max, reason: 'label batas akhir tetap tampil');
      expect(
        visible.every(availableTicks.contains),
        isTrue,
        reason: '$label: label terpilih harus berada pada tick fl_chart',
      );

      final positions = [
        for (final value in visible) (value - min) / spanMillis * plotWidth,
      ];
      for (var i = 1; i < positions.length; i++) {
        expect(
          positions[i] - positions[i - 1],
          greaterThanOrEqualTo(70),
          reason: '$label: jarak label ${i - 1}→$i terlalu dekat',
        );
      }
    }

    test('24 jam: label tidak bertumpuk di tepi dan berjarak cukup', () {
      expectReadable(
        const Duration(hours: 24).inMilliseconds.toDouble(),
        DateTime.utc(2026, 11, 21, 5, 30),
        '24 jam',
      );
    });

    test('posisi tick stabil pada jam yang labelnya berbeda lebar', () {
      for (final from in [
        DateTime.utc(2026, 11, 25, 2, 7),
        DateTime.utc(2026, 11, 25, 16, 59),
      ]) {
        expectReadable(
          const Duration(hours: 20).inMilliseconds.toDouble(),
          from,
          from.toIso8601String(),
        );
      }
    });

    test('7 hari: label tidak bertumpuk di tepi dan berjarak cukup', () {
      expectReadable(
        const Duration(days: 7).inMilliseconds.toDouble(),
        DateTime.utc(2026, 11, 14, 5, 30),
        '7 hari',
      );
    });

    test('30 hari: label tidak bertumpuk di tepi dan berjarak cukup', () {
      expectReadable(
        const Duration(days: 30).inMilliseconds.toDouble(),
        DateTime.utc(2026, 10, 22, 5, 30),
        '30 hari',
      );
    });

    test('satu titik: hanya batas yang tampil, tidak ada tick ganda', () {
      final at = base.millisecondsSinceEpoch.toDouble();

      expect(hideAxisLabel(at, at, at), isFalse);
      expect(hideAxisLabel(at + 1, at, at), isTrue);
    });

    test('tick dekat tepi disembunyikan, tick tengah tetap tampil', () {
      const min = 0.0;
      const max = 100.0;

      expect(hideAxisLabel(13, min, max), isTrue);
      expect(hideAxisLabel(25, min, max), isFalse);
      expect(hideAxisLabel(50, min, max), isFalse);
      expect(hideAxisLabel(87, min, max), isTrue);
      expect(hideAxisLabel(100, min, max), isFalse);
    });
  });

  group('Status titik dari backend', () {
    test('fromJson membaca status per titik', () {
      final parsed = SeriesPoint.fromJson({
        'bucket_start': '2026-11-19T08:00:00+00:00',
        'avg': 6.2,
        'min': 6.1,
        'max': 6.3,
        'count': 1,
        'status': 'warning',
      });

      expect(parsed.status, 'warning');
    });

    test('status default normal bila kunci tidak ada', () {
      final parsed = SeriesPoint.fromJson({
        'bucket_start': '2026-11-19T08:00:00+00:00',
        'avg': 7.0,
      });

      expect(parsed.status, 'normal');
    });
  });
}
