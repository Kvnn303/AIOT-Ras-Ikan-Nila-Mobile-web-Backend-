// ── Gerbang notifikasi dalam aplikasi ─────────────────────────────────────────
library;

import 'data/alert_model.dart';

/// Menentukan peringatan mana yang benar-benar BARU sehingga spanduk tidak
/// tampil berulang untuk peringatan yang sama (DESIGN.md 6.9: satu peringatan
/// aktif = satu notifikasi).
///
/// Panggilan pertama hanya "memanaskan" daftar: saat aplikasi dibuka, semua
/// peringatan lama sudah diketahui dan tidak boleh membanjiri layar.
class AlertNotificationGate {
  final Set<int> _seen = <int>{};
  bool _primed = false;

  /// [activeAlerts] = peringatan aktif terbaru dari backend.
  /// Mengembalikan hanya peringatan yang belum pernah terlihat.
  List<AlertModel> evaluate(List<AlertModel> activeAlerts) {
    final fresh = activeAlerts
        .where((alert) => !_seen.contains(alert.id))
        .toList();
    _seen.addAll(activeAlerts.map((alert) => alert.id));

    if (!_primed) {
      _primed = true;
      return const [];
    }
    return fresh;
  }

  /// Lupakan riwayat (dipakai saat keluar/masuk akun lain di masa depan).
  void reset() {
    _seen.clear();
    _primed = false;
  }
}

/// Pilih peringatan paling parah: Bahaya menang atas Waspada.
AlertModel? mostSevere(List<AlertModel> alerts) {
  if (alerts.isEmpty) return null;
  for (final alert in alerts) {
    if (alert.level == 'danger') return alert;
  }
  return alerts.first;
}
