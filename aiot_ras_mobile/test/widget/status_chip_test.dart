import 'package:aiot_ras_mobile/core/widgets/status_chip.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildWrapper(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('Widget Tests: StatusChip', () {
    testWidgets('menampilkan status Normal dengan benar', (tester) async {
      await tester.pumpWidget(_buildWrapper(const StatusChip(level: 'normal')));

      expect(find.text('Normal'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('menampilkan status Waspada dengan benar', (tester) async {
      await tester.pumpWidget(_buildWrapper(const StatusChip(level: 'warning')));

      expect(find.text('Waspada'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
    });

    testWidgets('menampilkan status Bahaya dengan benar', (tester) async {
      await tester.pumpWidget(_buildWrapper(const StatusChip(level: 'danger')));

      expect(find.text('Bahaya'), findsOneWidget);
      expect(find.byIcon(Icons.dangerous_outlined), findsOneWidget);
    });

    testWidgets('menampilkan status Offline dengan benar', (tester) async {
      await tester.pumpWidget(_buildWrapper(const StatusChip(level: 'offline')));

      expect(find.text('Offline'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_outlined), findsOneWidget);
    });

    testWidgets('menampilkan Belum ada data ketika level bernilai null', (tester) async {
      await tester.pumpWidget(_buildWrapper(const StatusChip(level: null)));

      expect(find.text('Belum ada data'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
    });

    testWidgets('tidak overflow pada lebar 68 px dengan skala teks 1,3', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _buildWrapper(
          const SizedBox(
            width: 68,
            child: StatusChip(level: 'normal'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('status-chip-normal')), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      final label = tester.widget<Text>(find.text('Normal'));
      expect(label.maxLines, 1);
      expect(label.overflow, TextOverflow.ellipsis);
      expect(
        tester.getSize(find.byKey(const Key('status-chip-normal'))).width,
        lessThanOrEqualTo(68),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
