import 'dart:async';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/core/screens/main_nav_screen.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_repository.dart';
import 'package:aiot_ras_mobile/features/alerts/data/notification_settings_model.dart';
import 'package:aiot_ras_mobile/features/alerts/notification_settings_provider.dart';
import 'package:aiot_ras_mobile/features/alerts/services/notification_service.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Fake NotificationService yang bisa di-trigger manual dari test.
class _FakeNotificationService implements NotificationService {
  final _controller =
      StreamController<InAppNotificationEvent>.broadcast();

  @override
  Stream<InAppNotificationEvent> get notificationStream => _controller.stream;

  @override
  NotificationSettings get settings => const NotificationSettings();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> updateSettings(NotificationSettings s) async {}

  @override
  Future<void> muteForOneHour() async {}

  @override
  Future<void> unmute() async {}

  @override
  Future<void> processAlerts({
    required List<AlertModel> activeAlerts,
    List<AlertModel> resolvedAlerts = const [],
  }) async {}

  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
    required String level,
    int? pondId,
  }) async {}

  void emitAlert(InAppNotificationEvent event) => _controller.add(event);

  @override
  void dispose() {
    _controller.close();
  }
}

class _FakeAlertRepository implements AlertRepository {
  _FakeAlertRepository(this.alerts);

  final List<AlertModel> alerts;

  /// Hanya menghitung polling spanduk (perPage 60), bukan badge (perPage 100).
  int pollCount = 0;
  Object? Function(int attempt)? errorOnPoll;

  @override
  Future<({List<AlertModel> data, int lastPage, int currentPage, int total})>
  listAlerts({
    int? pondId,
    bool? activeOnly,
    int perPage = 15,
    int page = 1,
  }) async {
    if (perPage == 60) {
      pollCount++;
      final err = errorOnPoll?.call(pollCount);
      if (err != null) throw err;
    }
    final filtered = activeOnly == true
        ? alerts.where((a) => a.isActive).toList()
        : alerts;
    return (
      data: filtered,
      lastPage: 1,
      currentPage: 1,
      total: filtered.length,
    );
  }

  @override
  Future<AlertModel> markAsRead(int alertId) async => alerts.first;
}

class _SessionFakeAuthRepo implements AuthRepository {
  @override
  Future<({String token, UserModel user})> login(
    String email,
    String password,
  ) async => throw UnimplementedError();

  @override
  Future<({String token, UserModel user})> loginWithGoogle(String idToken) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> me() async => null;
}

AlertModel _alert(int id, String level) => AlertModel(
  id: id,
  pondId: 1,
  parameter: 'ph',
  level: level,
  direction: 'low',
  value: 6.2,
  message: 'Peringatan $id',
  triggeredAt: DateTime.utc(2026, 11, 19, 8).toIso8601String(),
  isActive: true,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  /// Pompa MainNavScreen dengan fake repo DAN fake notification service.
  /// Mengembalikan (repo, fakeNotifService) agar test bisa trigger event manual.
  Future<(_FakeAlertRepository, _FakeNotificationService)> pumpMain(
    WidgetTester tester,
    List<AlertModel> alerts,
  ) async {
    tester.view.physicalSize = const Size(360, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeAlertRepository(alerts);
    final fakeNotif = _FakeNotificationService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pondRepositoryProvider.overrideWithValue(MockPondRepository()),
          readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
          alertRepositoryProvider.overrideWithValue(repo),
          notificationServiceProvider.overrideWithValue(fakeNotif),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MainNavScreen(animateLiveIndicators: false),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return (repo, fakeNotif);
  }

  Future<void> disposeMain(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  group('Widget Tests: Spanduk peringatan', () {
    testWidgets('tidak menampilkan spanduk untuk peringatan lama saat dibuka', (
      tester,
    ) async {
      await pumpMain(tester, [_alert(1, 'danger')]);

      expect(find.byKey(const Key('alert-banner')), findsNothing);
      await disposeMain(tester);
    });

    testWidgets('Bahaya baru tampil dan bertahan sampai ditutup', (
      tester,
    ) async {
      final (_, fakeNotif) = await pumpMain(tester, [_alert(1, 'warning')]);

      // Trigger event langsung melalui FakeNotificationService
      fakeNotif.emitAlert(
        InAppNotificationEvent(alert: _alert(2, 'danger')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('alert-banner')), findsOneWidget);
      expect(find.text('Peringatan 2'), findsOneWidget);

      // Tidak hilang sendiri setelah 9 detik (Bahaya persisten).
      await tester.pump(const Duration(seconds: 9));
      expect(find.byKey(const Key('alert-banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('alert-banner-dismiss')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('alert-banner')), findsNothing);

      await disposeMain(tester);
    });

    testWidgets('peringatan yang sama tidak memicu spanduk ganda', (
      tester,
    ) async {
      final (_, fakeNotif) = await pumpMain(tester, [_alert(1, 'warning')]);

      // Emit event pertama
      fakeNotif.emitAlert(
        InAppNotificationEvent(alert: _alert(2, 'danger')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('alert-banner')), findsOneWidget);

      // Emit event kedua: peringatan sama, hanya menimpa banner yang sudah ada
      fakeNotif.emitAlert(
        InAppNotificationEvent(alert: _alert(2, 'danger')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('alert-banner')), findsOneWidget);
      expect(find.byKey(const Key('alert-banner-extra')), findsNothing);

      await disposeMain(tester);
    });

    testWidgets('Waspada hilang sendiri setelah 8 detik', (tester) async {
      final (_, fakeNotif) = await pumpMain(tester, [_alert(1, 'danger')]);

      fakeNotif.emitAlert(
        InAppNotificationEvent(alert: _alert(2, 'warning')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('alert-banner')), findsOneWidget);

      await tester.pump(const Duration(seconds: 8));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('alert-banner')), findsNothing);

      await disposeMain(tester);
    });

    testWidgets('polling berhenti saat aplikasi di latar belakang', (
      tester,
    ) async {
      final (repo, _) = await pumpMain(tester, [_alert(1, 'warning')]);
      expect(repo.pollCount, 1);

      await tester.pump(const Duration(seconds: 30));
      expect(repo.pollCount, 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 35));
      expect(repo.pollCount, 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(repo.pollCount, 3);

      await disposeMain(tester);
    });

    testWidgets('polling 429 mundur (Retry-After & batas atas 240 dtk) lalu reset ke 30 dtk saat sukses', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAlertRepository([_alert(1, 'warning')]);
      // Poll #1: 429 tanpa Retry-After (backoff 60 dtk)
      // Poll #2: 429 tanpa Retry-After (backoff 120 dtk)
      // Poll #3: 429 dengan Retry-After 500 dtk (dibatasi maks 240 dtk)
      // Poll #4: sukses -> reset kembali ke 30 dtk
      repo.errorOnPoll = (attempt) {
        if (attempt == 1 || attempt == 2) {
          return const TooManyRequestsException();
        }
        if (attempt == 3) {
          return const TooManyRequestsException(
            retryAfter: Duration(seconds: 500),
          );
        }
        return null;
      };

      final fakeNotif = _FakeNotificationService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pondRepositoryProvider.overrideWithValue(MockPondRepository()),
            readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
            alertRepositoryProvider.overrideWithValue(repo),
            notificationServiceProvider.overrideWithValue(fakeNotif),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const MainNavScreen(animateLiveIndicators: false),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(repo.pollCount, 1);

      // Belum polling di detik ke-30; poll #2 terjadi di detik ke-60
      await tester.pump(const Duration(seconds: 59));
      expect(repo.pollCount, 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.pollCount, 2);

      // Poll #3 terjadi di detik ke-120
      await tester.pump(const Duration(seconds: 119));
      expect(repo.pollCount, 2);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.pollCount, 3);

      // Poll #4 dibatasi maks 240 dtk (meski Retry-After: 500)
      await tester.pump(const Duration(seconds: 239));
      expect(repo.pollCount, 3);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.pollCount, 4);

      // Setelah sukses, reset kembali ke 30 dtk
      await tester.pump(const Duration(seconds: 30));
      expect(repo.pollCount, 5);

      await disposeMain(tester);
    });

    testWidgets('polling 401 menghentikan timer dan keluar ke LoginScreen satu kali', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _FakeAlertRepository([_alert(1, 'warning')]);
      repo.errorOnPoll = (_) => const UnauthorizedException();

      final fakeNotif = _FakeNotificationService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_SessionFakeAuthRepo()),
            pondRepositoryProvider.overrideWithValue(MockPondRepository()),
            readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
            alertRepositoryProvider.overrideWithValue(repo),
            notificationServiceProvider.overrideWithValue(fakeNotif),
          ],
          child: Consumer(
            builder: (context, ref, _) => MaterialApp(
              navigatorKey: ref.watch(rootNavigatorKeyProvider),
              theme: AppTheme.light(),
              home: const MainNavScreen(animateLiveIndicators: false),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(repo.pollCount, 1);
      expect(find.byType(LoginScreen), findsOneWidget);

      // Timer tidak boleh jalan lagi setelah 401
      await tester.pump(const Duration(seconds: 60));
      expect(repo.pollCount, 1);

      await disposeMain(tester);
    });
  });
}
