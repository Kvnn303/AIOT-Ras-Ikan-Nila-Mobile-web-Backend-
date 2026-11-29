import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_model.dart';
import 'package:aiot_ras_mobile/features/pond/pond_providers.dart';
import 'package:aiot_ras_mobile/features/pond/screens/home_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _GoldenAuthNotifier extends AuthNotifier {
  _GoldenAuthNotifier(this.role);

  final String role;

  @override
  AuthState build() => AuthState(
    user: UserModel(
      id: role == 'admin' ? 1 : 2,
      name: role == 'admin' ? 'Admin Sistem' : 'Petugas Kolam',
      email: role == 'admin' ? 'admin@ras.local' : 'petugas@ras.local',
      role: role,
      isActive: true,
    ),
  );
}

const _goldenPonds = <PondModel>[
  PondModel(
    id: 1,
    name: 'Kolam Simulasi',
    location: 'Laboratorium IoT',
    isActive: true,
    overallStatus: 'normal',
    activeAlertsCount: 0,
    deviceOffline: false,
    lastReadingAt: '2026-11-15T14:22:40+00:00',
  ),
  PondModel(
    id: 2,
    name: 'Kolam Demo',
    location: 'Fasilitas Riset',
    isActive: true,
    overallStatus: 'warning',
    activeAlertsCount: 1,
    deviceOffline: false,
    lastReadingAt: '2026-11-15T14:22:40+00:00',
  ),
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  for (final role in ['petugas', 'admin']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final modeName = mode == ThemeMode.light ? 'terang' : 'gelap';
      final roleName = role == 'admin' ? 'admin' : 'petugas';

      testWidgets('Beranda $roleName $modeName', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _GoldenAuthNotifier(role)),
              pondListProvider.overrideWith(
                (ref) => Future.value(_goldenPonds),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: mode,
              home: HomeScreen(nowUtc: DateTime.utc(2026, 11, 25, 10)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(HomeScreen),
          matchesGoldenFile('home_${roleName}_$modeName.png'),
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: true);
    }
  }
}
