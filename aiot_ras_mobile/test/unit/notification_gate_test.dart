import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/notification_gate.dart';
import 'package:flutter_test/flutter_test.dart';

AlertModel alert(int id, {String level = 'warning'}) => AlertModel(
  id: id,
  pondId: 1,
  parameter: 'ph',
  level: level,
  direction: 'low',
  value: 6.2,
  message: 'pH terlalu rendah (6,20)',
  triggeredAt: DateTime.utc(2026, 11, 19, 8).toIso8601String(),
  isActive: true,
);

void main() {
  group('Gerbang notifikasi', () {
    test('panggilan pertama hanya memanaskan daftar (tanpa spanduk)', () {
      final gate = AlertNotificationGate();

      expect(gate.evaluate([alert(1)]), isEmpty);
    });

    test('peringatan yang sama tidak memicu notifikasi ganda', () {
      final gate = AlertNotificationGate();
      gate.evaluate([alert(1)]);

      expect(gate.evaluate([alert(1)]), isEmpty);
      expect(gate.evaluate([alert(1)]), isEmpty);
    });

    test('peringatan baru muncul tepat sekali', () {
      final gate = AlertNotificationGate();
      gate.evaluate([alert(1)]);

      final fresh = gate.evaluate([alert(1), alert(2)]);
      expect(fresh.map((a) => a.id), [2]);

      expect(gate.evaluate([alert(1), alert(2)]), isEmpty);
    });

    test(
      'peringatan selesai lalu aktif kembali dengan id sama tidak diulang',
      () {
        final gate = AlertNotificationGate();
        gate.evaluate([alert(1)]);

        // Hilang dari daftar aktif (pulih).
        expect(gate.evaluate(const []), isEmpty);
        // Id yang sama muncul lagi: masih dianggap sudah diketahui.
        expect(gate.evaluate([alert(1)]), isEmpty);
      },
    );

    test('peringatan paling parah dipilih lebih dulu', () {
      final severe = mostSevere([alert(1), alert(2, level: 'danger')]);

      expect(severe?.id, 2);
      expect(mostSevere(const []), isNull);
    });

    test('reset membuat peringatan lama boleh dinotifikasi lagi', () {
      final gate = AlertNotificationGate();
      gate.evaluate([alert(1)]);
      gate.reset();

      gate.evaluate([alert(1)]); // memanaskan ulang
      expect(gate.evaluate([alert(1)]), isEmpty);
    });
  });
}
