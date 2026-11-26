import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/notification_settings_model.dart';
import 'package:aiot_ras_mobile/features/alerts/services/in_app_notification_service.dart';
import 'package:aiot_ras_mobile/features/alerts/services/notification_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

AlertModel _makeAlert({
  required int id,
  required String level,
  bool isActive = true,
  String? resolvedAt,
}) {
  return AlertModel(
    id: id,
    pondId: 1,
    parameter: 'ph',
    level: level,
    direction: 'high',
    value: 9.5,
    message: 'Kolam 1: pH terlalu tinggi (9,5)',
    triggeredAt: '2026-11-24T08:00:00Z',
    resolvedAt: resolvedAt,
    isActive: isActive,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Unit Tests: NotificationSettings & InAppNotificationService', () {
    test('NotificationSettings default values dan JSON serialization', () {
      const defaultSettings = NotificationSettings();
      expect(defaultSettings.bannerEnabled, isTrue);
      expect(defaultSettings.vibrateDanger, isTrue);
      expect(defaultSettings.soundEnabled, isFalse);
      expect(defaultSettings.levelFilter, NotificationLevelFilter.warningAndDanger);
      expect(defaultSettings.isMuted, isFalse);

      final json = defaultSettings.toJson();
      final fromJson = NotificationSettings.fromJson(json);
      expect(fromJson.bannerEnabled, isTrue);
      expect(fromJson.vibrateDanger, isTrue);
      expect(fromJson.soundEnabled, isFalse);
      expect(fromJson.levelFilter, NotificationLevelFilter.warningAndDanger);
    });

    test('Filter tingkat: dangerOnly hanya meloloskan danger', () {
      const settings = NotificationSettings(
        levelFilter: NotificationLevelFilter.dangerOnly,
      );
      expect(settings.shouldShowForLevel('danger'), isTrue);
      expect(settings.shouldShowForLevel('warning'), isFalse);
      expect(settings.shouldShowForLevel('danger', isResolved: true), isFalse);
    });

    test('Filter tingkat: warningAndDanger meloloskan danger & warning, tanpa pulih', () {
      const settings = NotificationSettings(
        levelFilter: NotificationLevelFilter.warningAndDanger,
      );
      expect(settings.shouldShowForLevel('danger'), isTrue);
      expect(settings.shouldShowForLevel('warning'), isTrue);
      expect(settings.shouldShowForLevel('warning', isResolved: true), isFalse);
    });

    test('Filter tingkat: allWithResolved meloloskan danger, warning, dan pulih', () {
      const settings = NotificationSettings(
        levelFilter: NotificationLevelFilter.allWithResolved,
      );
      expect(settings.shouldShowForLevel('danger'), isTrue);
      expect(settings.shouldShowForLevel('warning'), isTrue);
      expect(settings.shouldShowForLevel('normal', isResolved: true), isTrue);
    });

    test('Senyapkan 1 jam mematikan spanduk sementara', () {
      final mutedSettings = NotificationSettings(
        mutedUntil: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(mutedSettings.isMuted, isTrue);
      expect(mutedSettings.shouldShowForLevel('danger'), isFalse);
      expect(mutedSettings.shouldShowForLevel('warning'), isFalse);

      final expiredMuteSettings = NotificationSettings(
        mutedUntil: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(expiredMuteSettings.isMuted, isFalse);
      expect(expiredMuteSettings.shouldShowForLevel('danger'), isTrue);
    });

    test('InAppNotificationService mengumumkan alert baru dan Pulih tepat satu kali', () async {
      const storage = FlutterSecureStorage();
      final service = InAppNotificationService(storage: storage);
      await service.initialize();

      final events = <InAppNotificationEvent>[];
      final sub = service.notificationStream.listen(events.add);

      // Set tingkat ke allWithResolved agar Pulih ikut lolos
      await service.updateSettings(
        const NotificationSettings(levelFilter: NotificationLevelFilter.allWithResolved),
      );

      final alert1 = _makeAlert(id: 1, level: 'danger');
      final alert2 = _makeAlert(id: 2, level: 'warning');

      // Polling siklus 1: memanaskan daftar (tidak memicu spanduk)
      await service.processAlerts(activeAlerts: [alert1]);
      expect(events, isEmpty);

      // Polling siklus 2: alert2 masuk (baru) -> harus memicu spanduk alert2
      await service.processAlerts(activeAlerts: [alert1, alert2]);
      expect(events.length, 1);
      expect(events.first.alert.id, 2);
      expect(events.first.isResolved, isFalse);

      // Polling siklus 3: alert2 tidak berubah, tidak ada notifikasi ganda
      await service.processAlerts(activeAlerts: [alert1, alert2]);
      expect(events.length, 1); // Tetap 1

      // Polling siklus 4: alert1 pulih (hilang dari activeAlerts)
      final resolvedAlert1 = _makeAlert(id: 1, level: 'danger', isActive: false, resolvedAt: '2026-11-24T08:30:00Z');
      await service.processAlerts(
        activeAlerts: [alert2],
        resolvedAlerts: [resolvedAlert1],
      );

      // Harus memicu notifikasi Pulih untuk alert1
      expect(events.length, 2);
      expect(events.last.alert.id, 1);
      expect(events.last.isResolved, isTrue);

      // Polling siklus 5: alert1 sudah diumumkan pulih, tidak boleh diulang
      await service.processAlerts(
        activeAlerts: [alert2],
        resolvedAlerts: [resolvedAlert1],
      );
      expect(events.length, 2); // Tetap 2

      await sub.cancel();
      service.dispose();
    });
  });
}
