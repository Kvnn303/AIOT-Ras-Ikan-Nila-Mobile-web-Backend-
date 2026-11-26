import '../data/alert_model.dart';
import '../data/notification_settings_model.dart';

/// Event notifikasi yang dipancarkan ke antarmuka aplikasi.
class InAppNotificationEvent {
  const InAppNotificationEvent({
    required this.alert,
    this.isResolved = false,
    this.extraCount = 0,
  });

  /// Data peringatan utama
  final AlertModel alert;

  /// True jika event ini adalah status peringatan "Pulih"
  final bool isResolved;

  /// Jumlah peringatan tambahan yang digabung ("+N peringatan baru")
  final int extraCount;
}

/// Antarmuka layanan notifikasi (DESIGN.md 6.9 & 6.11).
///
/// Layar aplikasi hanya bergantung pada kontrak ini. Siap untuk titik penyambungan
/// implementasi sistem (Android channel, FCM push tahap 2C) tanpa mengubah UI.
abstract class NotificationService {
  /// Pengaturan notifikasi saat ini
  NotificationSettings get settings;

  /// Aliran event notifikasi untuk spanduk dalam aplikasi
  Stream<InAppNotificationEvent> get notificationStream;

  /// Inisialisasi awal (memuat preferensi dari penyimpanan lokal)
  Future<void> initialize();

  /// Memperbarui pengaturan notifikasi dan menyimpannya secara persisten
  Future<void> updateSettings(NotificationSettings newSettings);

  /// Menyenapkan notifikasi spanduk selama 1 jam
  Future<void> muteForOneHour();

  /// Membatalkan senyap
  Future<void> unmute();

  /// Mengevaluasi peringatan hasil polling berkala
  Future<void> processAlerts({
    required List<AlertModel> activeAlerts,
    List<AlertModel> resolvedAlerts = const [],
  });

  /// Titik penyambungan untuk notifikasi sistem (tahap 2C)
  Future<void> showSystemNotification({
    required String title,
    required String body,
    required String level,
    int? pondId,
  });

  /// Bersihkan listener dan timer
  void dispose();
}
