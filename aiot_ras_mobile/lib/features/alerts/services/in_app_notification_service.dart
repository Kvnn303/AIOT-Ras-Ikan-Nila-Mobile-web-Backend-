import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/alert_model.dart';
import '../data/notification_settings_model.dart';
import '../notification_gate.dart';
import 'notification_service.dart';

/// Implementasi `NotificationService` dalam aplikasi (DESIGN.md 6.9 & 6.11).
class InAppNotificationService implements NotificationService {
  InAppNotificationService({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const String storageKey = 'aiot_notification_settings';

  final FlutterSecureStorage _storage;
  final StreamController<InAppNotificationEvent> _controller =
      StreamController<InAppNotificationEvent>.broadcast();

  final Set<int> _seenActive = <int>{};
  final Set<int> _seenResolved = <int>{};
  final Map<int, AlertModel> _knownAlerts = <int, AlertModel>{};
  bool _primed = false;

  NotificationSettings _settings = const NotificationSettings();

  @override
  NotificationSettings get settings => _settings;

  @override
  Stream<InAppNotificationEvent> get notificationStream => _controller.stream;

  @override
  Future<void> initialize() async {
    try {
      final jsonStr = await _storage.read(key: storageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> data =
            jsonDecode(jsonStr) as Map<String, dynamic>;
        _settings = NotificationSettings.fromJson(data);
      }
    } catch (_) {
      // Gunakan default bila gagal memuat
      _settings = const NotificationSettings();
    }
  }

  @override
  Future<void> updateSettings(NotificationSettings newSettings) async {
    _settings = newSettings;
    try {
      await _storage.write(
        key: storageKey,
        value: jsonEncode(newSettings.toJson()),
      );
    } catch (_) {}
  }

  @override
  Future<void> muteForOneHour() async {
    final nextMute = DateTime.now().add(const Duration(hours: 1));
    await updateSettings(_settings.copyWith(mutedUntil: nextMute));
  }

  @override
  Future<void> unmute() async {
    await updateSettings(_settings.copyWith(clearMute: true));
  }

  @override
  Future<void> processAlerts({
    required List<AlertModel> activeAlerts,
    List<AlertModel> resolvedAlerts = const [],
  }) async {
    // 1. Tangani siklus awal pemanasan (priming)
    if (!_primed) {
      _primed = true;
      for (final a in activeAlerts) {
        _seenActive.add(a.id);
        _knownAlerts[a.id] = a;
      }
      for (final r in resolvedAlerts) {
        _seenResolved.add(r.id);
      }
      return;
    }

    // 2. Evaluasi peringatan "Pulih"
    // Peringatan yang sebelumnya aktif lalu sekarang menjadi resolved
    final freshResolved = <AlertModel>[];
    for (final r in resolvedAlerts) {
      if (!_seenResolved.contains(r.id)) {
        _seenResolved.add(r.id);
        freshResolved.add(r);
      }
    }

    // Cek juga jika ada alert aktif sebelumnya yang hilang dari activeAlerts
    final currentActiveIds = activeAlerts.map((a) => a.id).toSet();
    for (final id in _seenActive) {
      if (!currentActiveIds.contains(id) && !_seenResolved.contains(id)) {
        _seenResolved.add(id);
        final oldAlert = _knownAlerts[id];
        if (oldAlert != null) {
          freshResolved.add(oldAlert);
        }
      }
    }

    // Pancarkan event Pulih jika pengaturan pengguna mencakupnya
    for (final resolvedAlert in freshResolved) {
      if (_settings.shouldShowForLevel(resolvedAlert.level, isResolved: true)) {
        _controller.add(
          InAppNotificationEvent(
            alert: resolvedAlert,
            isResolved: true,
          ),
        );
      }
    }

    // 3. Evaluasi peringatan aktif baru
    final freshActive = <AlertModel>[];
    for (final a in activeAlerts) {
      _knownAlerts[a.id] = a;
      if (!_seenActive.contains(a.id)) {
        _seenActive.add(a.id);
        freshActive.add(a);
      }
    }

    if (freshActive.isEmpty) return;

    // Filter peringatan baru berdasarkan levelFilter & senyap
    final matchingAlerts = freshActive
        .where((a) => _settings.shouldShowForLevel(a.level, isResolved: false))
        .toList();

    if (matchingAlerts.isEmpty) return;

    final top = mostSevere(matchingAlerts);
    if (top == null) return;

    // Haptik getar untuk Bahaya (DESIGN.md 6.9 & 6.11)
    if (top.level == 'danger' && _settings.vibrateDanger) {
      try {
        await HapticFeedback.vibrate();
      } catch (_) {}
    }

    // H-1: cegah pengiriman ke controller yang sudah ditutup
    if (_controller.isClosed) return;

    _controller.add(
      InAppNotificationEvent(
        alert: top,
        isResolved: false,
        extraCount: matchingAlerts.length - 1,
      ),
    );
  }

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
    required String level,
    int? pondId,
  }) async {
    // Titik penyambungan untuk implementasi sistem Android Channel & FCM push (Tahap 2C).
  }

  @override
  void dispose() {
    _controller.close();
  }
}
