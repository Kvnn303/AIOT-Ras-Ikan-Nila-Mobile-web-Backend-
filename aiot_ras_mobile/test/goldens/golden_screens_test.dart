/// Golden tests: tampilan layar pada ukuran standar 360×800 px.
///
/// Generate ulang: flutter test --update-goldens test/goldens/
library;

import 'dart:async';

import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/notification_settings_model.dart';
import 'package:aiot_ras_mobile/features/alerts/notification_settings_provider.dart';
import 'package:aiot_ras_mobile/features/alerts/services/notification_service.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/account/screens/notification_settings_screen.dart';
import 'package:aiot_ras_mobile/features/alerts/alert_providers.dart';
import 'package:aiot_ras_mobile/features/alerts/screens/alerts_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/splash/screens/splash_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<({String token, UserModel user})> login(String email, String password) async {
    return (
      token: 'dummy',
      user: const UserModel(
        id: 1,
        name: 'Petugas',
        email: 'petugas@ras.local',
        role: 'petugas',
        isActive: true,
      ),
    );
  }

  @override
  Future<({String token, UserModel user})> loginWithGoogle(String idToken) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> me() async {
    return const UserModel(
      id: 1,
      name: 'Petugas',
      email: 'petugas@ras.local',
      role: 'petugas',
      isActive: true,
    );
  }
}

class _NoOpNotificationService implements NotificationService {
  final _controller = StreamController<InAppNotificationEvent>.broadcast();
  @override Stream<InAppNotificationEvent> get notificationStream => _controller.stream;
  @override NotificationSettings get settings => const NotificationSettings();
  @override Future<void> initialize() async {}
  @override Future<void> updateSettings(NotificationSettings s) async {}
  @override Future<void> muteForOneHour() async {}
  @override Future<void> unmute() async {}
  @override Future<void> processAlerts({
    required List<AlertModel> activeAlerts,
    List<AlertModel> resolvedAlerts = const [],
  }) async {}
  @override Future<void> showSystemNotification({
    required String title,
    required String body,
    required String level,
    int? pondId,
  }) async {}
  @override void dispose() { _controller.close(); }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  void setDevice(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  // ─── Splash Screen ──────────────────────────────────────────────────────────

  group('Golden: SplashScreen', () {
    Widget buildSplash({required Brightness brightness}) {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepo()),
        ],
        child: MaterialApp(
          theme: brightness == Brightness.light
              ? AppTheme.light()
              : AppTheme.dark(),
          themeMode: brightness == Brightness.light
              ? ThemeMode.light
              : ThemeMode.dark,
          home: const SplashScreen(),
        ),
      );
    }

    testWidgets('splash_light', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildSplash(brightness: Brightness.light));
      await tester.pump();
      // Entrance terakhir memakai jeda 80 ms dan durasi maksimum 400 ms.
      // Pump tetap di bawah durasi minimum splash agar halaman tidak bernavigasi.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(SplashScreen),
        matchesGoldenFile('splash_light.png'),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('splash_dark', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildSplash(brightness: Brightness.dark));
      await tester.pump();
      // Waktu dibekukan lewat durasi pump; screenshot mengambil keadaan akhir.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(SplashScreen),
        matchesGoldenFile('splash_dark.png'),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
    });
  });

  // ─── NotificationSettingsScreen ─────────────────────────────────────────────

  group('Golden: NotificationSettingsScreen', () {
    Widget buildSettings({required ThemeMode themeMode}) {
      final fakeService = _NoOpNotificationService();
      return ProviderScope(
        overrides: [
          notificationServiceProvider.overrideWithValue(fakeService),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: const NotificationSettingsScreen(),
        ),
      );
    }

    testWidgets('notification_settings_light', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildSettings(themeMode: ThemeMode.light));
      await tester.pump();
      await expectLater(
        find.byType(NotificationSettingsScreen),
        matchesGoldenFile('notification_settings_light.png'),
      );
    });

    testWidgets('notification_settings_dark', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildSettings(themeMode: ThemeMode.dark));
      await tester.pump();
      await expectLater(
        find.byType(NotificationSettingsScreen),
        matchesGoldenFile('notification_settings_dark.png'),
      );
    });
  });

  // ─── AlertsScreen (Pusat Notifikasi) ────────────────────────────────────────

  group('Golden: AlertsScreen', () {
    Widget buildAlerts({required ThemeMode themeMode}) {
      final frozenNow = DateTime(2026, 11, 25, 10);
      final frozenNowUtc = frozenNow.toUtc();
      final sampleAlerts = [
        AlertModel(
          id: 1,
          pondId: 1,
          parameter: 'ph',
          level: 'danger',
          direction: 'low',
          value: 5.8,
          message: 'pH terlalu rendah (5.80)',
          triggeredAt: frozenNowUtc
              .subtract(const Duration(hours: 20, minutes: 30))
              .toIso8601String(),
          isActive: true,
        ),
        AlertModel(
          id: 2,
          pondId: 1,
          parameter: 'do',
          level: 'warning',
          direction: 'low',
          value: 3.5,
          message: 'Oksigen terlarut mendekati ambang bawah (3.50 mg/L)',
          triggeredAt: frozenNowUtc
              .subtract(const Duration(hours: 21, minutes: 45))
              .toIso8601String(),
          isActive: true,
        ),
        AlertModel(
          id: 3,
          pondId: 1,
          parameter: 'temperature',
          level: 'warning',
          direction: 'high',
          value: 31.2,
          message: 'Suhu air tinggi (31.20 °C)',
          triggeredAt: frozenNowUtc
              .subtract(const Duration(hours: 37))
              .toIso8601String(),
          resolvedAt: frozenNowUtc
              .subtract(const Duration(hours: 36))
              .toIso8601String(),
          isActive: false,
        ),
      ];

      return ProviderScope(
        overrides: [
          alertsProvider(const AlertFilter()).overrideWith(
            (ref) => Future.value(
              (
                data: sampleAlerts,
                lastPage: 1,
                currentPage: 1,
                total: sampleAlerts.length,
              ),
            ),
          ),
          unreadAlertCountProvider.overrideWith((ref) => Future.value(2)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          // Sekarang dan timestamp uji dibekukan bersama agar label waktu
          // relatif deterministik saat golden dijalankan pada tanggal lain.
          home: AlertsScreen(nowProvider: () => frozenNow),
        ),
      );
    }

    testWidgets('alerts_center_light', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildAlerts(themeMode: ThemeMode.light));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(AlertsScreen),
        matchesGoldenFile('alerts_center_light.png'),
      );
    });

    testWidgets('alerts_center_dark', (tester) async {
      setDevice(tester);
      await tester.pumpWidget(buildAlerts(themeMode: ThemeMode.dark));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(AlertsScreen),
        matchesGoldenFile('alerts_center_dark.png'),
      );
    });
  });
}
