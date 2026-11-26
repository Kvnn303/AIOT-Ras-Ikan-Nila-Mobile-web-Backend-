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
  });
}
