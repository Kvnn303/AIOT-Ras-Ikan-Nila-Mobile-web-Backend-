import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/pond/screens/home_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<void> pumpHome(WidgetTester tester, {double textScale = 1}) async {
    // Layar tinggi agar kedua kartu kolam ikut dibangun (bukan hanya yang
    // terlihat) sehingga dapat diperiksa tanpa menggulir.
    tester.view.physicalSize = const Size(360, 2600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pondRepositoryProvider.overrideWithValue(MockPondRepository()),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  group('Widget Tests: Beranda', () {
    testWidgets('menampilkan sapaan, tanggal WIB, dan enam nilai per kolam', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(find.byKey(const Key('home-greeting')), findsOneWidget);
      expect(find.text('Halo, Petugas'), findsOneWidget);
      expect(find.byKey(const Key('home-date-line')), findsOneWidget);

      // Enam ubin untuk masing-masing dari dua kolam.
      for (final key in [
        'ph',
        'temperature',
        'ammonia',
        'turbidity',
        'dissolved_oxygen',
        'water_level',
      ]) {
        expect(
          find.byKey(Key('parameter-tile-$key')),
          findsNWidgets(2),
          reason: 'ubin $key harus tampil di setiap kartu kolam',
        );
      }

      // Nilai memakai desimal koma.
      Text tileValue(int pondId, String key) => tester.widget<Text>(
        find.descendant(
          of: find.byKey(Key('pond-card-$pondId')),
          matching: find.byKey(Key('parameter-tile-value-$key')),
        ),
      );
      expect(tileValue(1, 'ph').data, '7,15');
      expect(tileValue(2, 'ph').data, '6,2');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('jalur ringkasan menjumlahkan semua kolam', (tester) async {
      await pumpHome(tester);

      Text countOf(String level) =>
          tester.widget<Text>(find.byKey(Key('summary-count-$level')));

      expect(countOf('normal').data, '1');
      expect(countOf('offline').data, '1');
      expect(countOf('warning').data, '0');
      expect(countOf('danger').data, '0');
      expect(countOf('no_data').data, '0');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('kolam offline berlabel Data terakhir dan chip Offline', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(find.textContaining('Data terakhir'), findsOneWidget);
      expect(find.byKey(const Key('status-chip-offline')), findsOneWidget);
      expect(find.text('1 peringatan aktif'), findsOneWidget);
      expect(find.text('0 peringatan'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('teks sistem 130% tidak memotong nilai parameter', (
      tester,
    ) async {
      await pumpHome(tester, textScale: 1.3);

      // Tanpa pengecualian overflow; nilai tetap utuh (bukan elipsis).
      Text tileValue(int pondId, String key) => tester.widget<Text>(
        find.descendant(
          of: find.byKey(Key('pond-card-$pondId')),
          matching: find.byKey(Key('parameter-tile-value-$key')),
        ),
      );
      expect(tileValue(1, 'ph').data, '7,15');
      expect(tileValue(1, 'ph').overflow, isNot(TextOverflow.ellipsis));

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
