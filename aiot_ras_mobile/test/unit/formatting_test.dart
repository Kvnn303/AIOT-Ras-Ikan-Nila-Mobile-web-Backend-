import 'package:aiot_ras_mobile/core/utils/date_formatter.dart';
import 'package:aiot_ras_mobile/core/utils/number_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('DateFormatter: WIB dan waktu relatif', () {
    test('mengubah UTC 01:33 menjadi WIB 08:33', () {
      expect(DateFormatter.formatTime('2026-11-18T01:33:00Z'), '08:33');
    });

    test('tidak memakai zona waktu perangkat', () {
      // 18 Nov 2026 23:30 UTC = 19 Nov 2026 06:30 WIB.
      expect(DateFormatter.formatTime('2026-11-18T23:30:00Z'), '06:30');
      expect(DateFormatter.formatDate('2026-11-18T23:30:00Z'), '19 Nov 2026');
    });

    test('format tanggal panjang bahasa Indonesia', () {
      expect(
        DateFormatter.formatLongDate('2026-11-18T01:33:00Z'),
        'Rabu, 18 November 2026',
      );
    });

    test('waktu relatif memakai kata bahasa Indonesia', () {
      final now = DateTime.utc(2026, 11, 18, 9, 0);
      expect(
        DateFormatter.relative('2026-11-18T08:59:30Z', now: now),
        'baru saja',
      );
      expect(
        DateFormatter.relative('2026-11-18T08:49:00Z', now: now),
        '11 menit lalu',
      );
      expect(
        DateFormatter.relative('2026-11-18T06:00:00Z', now: now),
        '3 jam lalu',
      );
      expect(
        DateFormatter.relative('2026-11-17T08:00:00Z', now: now),
        'kemarin',
      );
      expect(
        DateFormatter.relative('2026-11-15T09:00:00Z', now: now),
        '3 hari lalu',
      );
    });

    test('baris pembaruan kartu mengikuti status perangkat', () {
      expect(
        DateFormatter.updateLine('2026-11-18T01:33:00Z', offline: false),
        startsWith('Diperbarui 08:33 · '),
      );
      expect(
        DateFormatter.updateLine('2026-11-18T01:33:00Z', offline: true),
        'Data terakhir 08:33',
      );
      expect(
        DateFormatter.updateLine(null, offline: true),
        'Belum ada data dari perangkat',
      );
    });
  });

  group('NumberFormatter: desimal koma', () {
    test('desimal memakai koma', () {
      expect(NumberFormatter.decimal(7.2, 2), '7,20');
      expect(NumberFormatter.decimal(0.025, 3), '0,025');
    });

    test('angka bulat tanpa desimal dan ribuan memakai titik', () {
      expect(NumberFormatter.trim(82.0), '82');
      expect(NumberFormatter.trim(7.25), '7,25');
      expect(NumberFormatter.trim(1234.5), '1.234,5');
    });

    test('jumlah desimal mengikuti parameter tanpa nol berlebih', () {
      // Parameter 2 desimal (pH, suhu, kekeruhan, DO, level air).
      expect(NumberFormatter.trim(7.231, maxDecimals: 2), '7,23');
      expect(NumberFormatter.trim(7.2, maxDecimals: 2), '7,2');
      expect(NumberFormatter.trim(8.0, maxDecimals: 2), '8');
      // Amonia 3 desimal.
      expect(NumberFormatter.trim(0.0254, maxDecimals: 3), '0,025');
      expect(NumberFormatter.trim(0.025, maxDecimals: 3), '0,025');
    });

    test('nilai kosong memakai tanda pisah', () {
      expect(NumberFormatter.trim(null), '—');
      expect(NumberFormatter.withUnit(null, 2, 'pH'), '—');
      expect(NumberFormatter.withUnit(7.2, 2, 'pH'), '7,20 pH');
    });
  });
}
