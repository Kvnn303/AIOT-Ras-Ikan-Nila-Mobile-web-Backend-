import 'package:aiot_ras_mobile/core/constants/sensor_constants.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_model.dart';
import 'package:aiot_ras_mobile/shared/widgets/parameter_tile.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ph = SensorConstants.findByKey('ph')!;

  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Center(child: SizedBox(width: 150, child: child)),
    ),
  );

  group('Widget Tests: Ubin parameter empat status', () {
    testWidgets('Normal menampilkan nilai koma dan titik status', (tester) async {
      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 7.15, unit: 'pH', status: 'normal'),
            offline: false,
          ),
        ),
      );

      expect(find.text('7,15'), findsOneWidget);
      expect(find.byKey(const Key('parameter-tile-dot-normal')), findsOneWidget);
      // "pH" tampil dua kali: label ubin dan satuan di samping nilai.
      expect(find.text('pH'), findsNWidgets(2));
    });

    testWidgets('Waspada memakai ikon peringatan dan label Waspada', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 6.2, unit: 'pH', status: 'warning'),
            offline: false,
          ),
        ),
      );

      expect(find.text('6,2'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      final semantics = tester.getSemantics(
        find.byKey(const Key('parameter-tile-ph')),
      );
      expect(semantics.label, contains('Waspada'));
      handle.dispose();
    });

    testWidgets('Bahaya memakai ikon bahaya dan label Bahaya', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 5.8, unit: 'pH', status: 'danger'),
            offline: false,
          ),
        ),
      );

      expect(find.byIcon(Icons.dangerous), findsOneWidget);
      final semantics = tester.getSemantics(
        find.byKey(const Key('parameter-tile-ph')),
      );
      expect(semantics.label, contains('Bahaya'));
      handle.dispose();
    });

    testWidgets('Offline meredupkan nilai dan menandai wifi dicoret', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 7.15, unit: 'pH', status: 'normal'),
            offline: true,
          ),
        ),
      );

      expect(find.text('7,15'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_outlined), findsOneWidget);
      final semantics = tester.getSemantics(
        find.byKey(const Key('parameter-tile-ph')),
      );
      expect(semantics.label, contains('Offline'));
      handle.dispose();
    });

    testWidgets('tanpa nilai menampilkan Belum ada data', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(ParameterTile(meta: ph, latest: null, offline: false)),
      );

      expect(
        find.byKey(const Key('parameter-tile-empty-ph')),
        findsOneWidget,
      );
      final semantics = tester.getSemantics(
        find.byKey(const Key('parameter-tile-ph')),
      );
      expect(semantics.label, contains('belum ada data'));
      handle.dispose();
    });

    testWidgets('perubahan nilai sensor menampilkan nilai lama/baru tanpa interpolasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 6.5, unit: 'pH', status: 'normal'),
            offline: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        wrap(
          ParameterTile(
            meta: ph,
            latest: PondParameterLatest(value: 8.0, unit: 'pH', status: 'normal'),
            offline: false,
          ),
        ),
      );
      await tester.pump();

      final renderedValues = tester
          .widgetList<Text>(find.byKey(const Key('parameter-tile-value-ph')))
          .map((text) => text.data)
          .toSet();
      expect(renderedValues, everyElement(anyOf('6,5', '8')));

      await tester.pumpAndSettle();
      expect(find.text('8'), findsOneWidget);
    });
  });
}
