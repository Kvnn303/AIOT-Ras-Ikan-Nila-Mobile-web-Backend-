import 'dart:async';

import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/notification_settings_model.dart';
import 'package:aiot_ras_mobile/features/alerts/notification_settings_provider.dart';
import 'package:aiot_ras_mobile/features/alerts/services/notification_service.dart';
import 'package:aiot_ras_mobile/features/account/screens/notification_settings_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake NotificationService terkontrol untuk widget test
class _FakeNotificationService implements NotificationService {
  final _controller =
      StreamController<InAppNotificationEvent>.broadcast();

  NotificationSettings _settings;

  _FakeNotificationService({
    this._settings = const NotificationSettings(),
  });

  @override
  Stream<InAppNotificationEvent> get notificationStream => _controller.stream;

  @override
  NotificationSettings get settings => _settings;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> updateSettings(NotificationSettings s) async {
    _settings = s;
  }

  @override
  Future<void> muteForOneHour() async {
    _settings =
        _settings.copyWith(mutedUntil: DateTime.now().add(const Duration(hours: 1)));
  }

  @override
  Future<void> unmute() async {
    _settings = _settings.copyWith(clearMute: true);
  }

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

  @override
  void dispose() {
    _controller.close();
  }
}

Widget _buildScreen({
  NotificationSettings initial = const NotificationSettings(),
}) {
  final fakeService = _FakeNotificationService(settings: initial);
  return ProviderScope(
    overrides: [
      notificationServiceProvider.overrideWithValue(fakeService),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const NotificationSettingsScreen(),
    ),
  );
}

void main() {
  group('NotificationSettingsScreen', () {
    testWidgets('menampilkan sakelar dan tombol default', (tester) async {
      await tester.pumpWidget(_buildScreen());
      await tester.pump();

      expect(find.byKey(const Key('notif-banner-switch')), findsOneWidget);
      expect(find.byKey(const Key('notif-vibrate-switch')), findsOneWidget);
      expect(find.byKey(const Key('notif-sound-switch')), findsOneWidget);
      expect(find.byKey(const Key('notif-level-segment')), findsOneWidget);
      expect(find.byKey(const Key('notif-mute-button')), findsOneWidget);
    });

    testWidgets('sakelar bunyi selalu disabled', (tester) async {
      await tester.pumpWidget(_buildScreen());
      await tester.pump();

      final soundSwitch = tester.widget<SwitchListTile>(
        find.byKey(const Key('notif-sound-switch')),
      );
      // onChanged null = disabled
      expect(soundSwitch.onChanged, isNull);
      expect(find.text(AppStrings.soundNotificationDesc), findsOneWidget);
    });

    testWidgets('matikan spanduk menyembunyikan sakelar getar', (tester) async {
      await tester.pumpWidget(_buildScreen());
      await tester.pump();

      // Awalnya getar muncul
      expect(find.byKey(const Key('notif-vibrate-switch')), findsOneWidget);

      // Matikan spanduk
      await tester.tap(find.byKey(const Key('notif-banner-switch')));
      await tester.pump();
      await tester.pump();

      // Getar harus tersembunyi
      expect(find.byKey(const Key('notif-vibrate-switch')), findsNothing);
    });

    testWidgets('tombol senyapkan 1 jam menampilkan status muted', (
      tester,
    ) async {
      await tester.pumpWidget(_buildScreen());
      await tester.pump();

      expect(find.byKey(const Key('notif-mute-button')), findsOneWidget);
      expect(find.byKey(const Key('notif-cancel-mute')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('notif-mute-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notif-mute-button')));
      await tester.pump();
      await tester.pump();

      // Setelah menyenapkan, tampil tombol batalkan senyap
      expect(find.byKey(const Key('notif-cancel-mute')), findsOneWidget);
      expect(find.byKey(const Key('notif-mute-button')), findsNothing);
      expect(find.textContaining(AppStrings.muteOneHourActive), findsOneWidget);
    });

    testWidgets('batalkan senyap mengembalikan tombol senyapkan', (
      tester,
    ) async {
      // Mulai dengan keadaan muted
      final mutedUntil = DateTime.now().add(const Duration(minutes: 30));
      await tester.pumpWidget(
        _buildScreen(
          initial: NotificationSettings(mutedUntil: mutedUntil),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('notif-cancel-mute')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('notif-cancel-mute')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('notif-cancel-mute')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('notif-mute-button')), findsOneWidget);
      expect(find.byKey(const Key('notif-cancel-mute')), findsNothing);
    });

    testWidgets('lebar 360px tidak memotong teks (textScale 1.3)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: _buildScreen(),
        ),
      );
      await tester.pump();

      // Pastikan tidak ada overflow error
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('notif-banner-switch')), findsOneWidget);
    });
  });
}
