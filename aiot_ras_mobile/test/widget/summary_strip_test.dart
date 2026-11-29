import 'package:aiot_ras_mobile/core/utils/status_utils.dart';
import 'package:aiot_ras_mobile/shared/widgets/summary_strip.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) =>
      MaterialApp(theme: AppTheme.light(), home: Scaffold(body: child));

  group('Widget Tests: Jalur ringkasan status', () {
    test('jumlah lima status sama dengan total kolam', () {
      final summary = StatusSummary.fromLevels([
        'normal',
        'normal',
        'warning',
        'danger',
        'offline',
        'no_data',
      ]);

      expect(summary.normal, 2);
      expect(summary.warning, 1);
      expect(summary.danger, 1);
      expect(summary.offline, 1);
      expect(summary.noData, 1);
      expect(
        summary.normal +
            summary.warning +
            summary.danger +
            summary.offline +
            summary.noData,
        summary.total,
      );
      expect(summary.total, 6);
    });

    test('kolam offline tidak dihitung normal', () {
      final summary = StatusSummary.fromLevels(['offline', 'no_data']);
      expect(summary.normal, 0);
      expect(summary.offline, 1);
      expect(summary.noData, 1);
      expect(summary.total, 2);
    });

    testWidgets('menampilkan lima ubin beserta angka', (tester) async {
      await tester.pumpWidget(
        wrap(
          SummaryStrip(
            summary: StatusSummary.fromLevels(['normal', 'warning', 'offline']),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final level in SummaryStrip.levels) {
        expect(find.byKey(Key('summary-tile-$level')), findsOneWidget);
      }
      expect(find.byKey(const Key('summary-count-normal')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('summary-count-normal'))).data,
        '1',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('summary-count-danger'))).data,
        '0',
      );
    });

    testWidgets('reduce motion menampilkan angka ringkasan tanpa animasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SummaryStrip(
                summary: StatusSummary.fromLevels(['normal', 'normal']),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.byKey(const Key('summary-count-normal'))).data,
        '2',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
