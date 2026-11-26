import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import 'data/notification_settings_model.dart';
import 'services/in_app_notification_service.dart';
import 'services/notification_service.dart';

/// Provider utama layanan notifikasi.
/// initialize() dipanggil via microtask agar tidak fire-and-forget di atas
/// provider yang belum selesai dibuat; setelah selesai, notificationSettingsProvider
/// di-invalidate sehingga UI otomatis membaca nilai yang baru dimuat dari storage.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final service = InAppNotificationService(storage: storage);
  Future.microtask(() async {
    await service.initialize();
    // Invalidasi notifier agar rebuild dengan pengaturan tersimpan dari storage.
    ref.invalidate(notificationSettingsProvider);
  });
  ref.onDispose(service.dispose);
  return service;
});

/// Notifier state pengaturan notifikasi agar UI otomatis merespons perubahan
class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() {
    final service = ref.watch(notificationServiceProvider);
    return service.settings;
  }

  Future<void> updateSettings(NotificationSettings newSettings) async {
    final service = ref.read(notificationServiceProvider);
    await service.updateSettings(newSettings);
    state = newSettings;
  }

  Future<void> muteForOneHour() async {
    final service = ref.read(notificationServiceProvider);
    await service.muteForOneHour();
    state = service.settings;
  }

  Future<void> unmute() async {
    final service = ref.read(notificationServiceProvider);
    await service.unmute();
    state = service.settings;
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
  NotificationSettingsNotifier.new,
);
