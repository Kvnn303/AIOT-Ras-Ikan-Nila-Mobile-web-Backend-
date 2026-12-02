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

    testWidgets('lebar sempit memberi petunjuk ubin kelima tanpa memotongnya', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrap(
          SummaryStrip(
            summary: StatusSummary.fromLevels(['normal', 'warning']),
          ),
        ),
      );

      final viewport = find.byKey(const Key('summary-strip-scroll'));
      expect(viewport, findsOneWidget);
      expect(
        tester.state<ScrollableState>(find.descendant(
          of: viewport,
          matching: find.byType(Scrollable),
        )).position.maxScrollExtent,
        greaterThan(0),
      );
      final lastTile = tester.getRect(
        find.byKey(const Key('summary-tile-no_data')),
      );
      final viewportRect = tester.getRect(viewport);
      expect(lastTile.left, lessThan(viewportRect.right));
      expect(lastTile.right, greaterThan(viewportRect.right));
    });

    testWidgets('lebar 480 ke atas menata lima ubin satu baris', (tester) async {
      tester.view.physicalSize = const Size(507, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrap(
          SummaryStrip(
            summary: StatusSummary.fromLevels(['normal', 'warning']),
          ),
        ),
      );

      expect(find.byKey(const Key('summary-strip-scroll')), findsNothing);
      final rects = SummaryStrip.levels
          .map((level) => tester.getRect(find.byKey(Key('summary-tile-$level'))))
          .toList();
      expect(rects.map((rect) => rect.top).toSet(), hasLength(1));
      expect(rects.last.right, lessThanOrEqualTo(507));
    });

    testWidgets('tinggi ubin menyesuaikan isi pada lebar dan skala teks', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final width in [360.0, 480.0, 507.0, 768.0]) {
        for (final scale in [1.0, 1.3]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 800),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: SummaryStrip(
                    summary: StatusSummary.fromLevels(const []),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final rects = SummaryStrip.levels
              .map(
                (level) => tester.getRect(
                  find.byKey(Key('summary-tile-$level')),
                ),
              )
              .toList();
          expect(
            rects.map((rect) => rect.height).toSet(),
            hasLength(1),
            reason: '$width px, skala $scale: semua ubin harus sama tinggi',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '$width px, skala $scale: tidak boleh overflow',
          );

          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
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
