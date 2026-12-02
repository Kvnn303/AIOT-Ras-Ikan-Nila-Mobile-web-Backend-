import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/readings/data/reading_model.dart';
import 'package:aiot_ras_mobile/features/readings/data/reading_repository.dart';
import 'package:aiot_ras_mobile/features/readings/data/threshold_model.dart';
import 'package:aiot_ras_mobile/features/readings/screens/history_screen.dart';
import 'package:aiot_ras_mobile/shared/widgets/series_marker.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Repositori baca dengan data seri yang dikendalikan test.
class _FakeReadingRepository implements ReadingRepository {
  _FakeReadingRepository(
    this.points, {
    this.readings = const [],
    this.readingsLastPage = 1,
    this.thresholds = const [
      ThresholdModel(
        id: 1,
        parameter: 'ph',
        label: 'pH',
        unit: 'pH',
        normalMin: 6.5,
        normalMax: 8.5,
        dangerMin: 6.0,
        dangerMax: 9.0,
      ),
    ],
  });

  final List<SeriesPoint> points;
  final List<SensorReadingModel> readings;
  final int readingsLastPage;
  final List<ThresholdModel> thresholds;
  int seriesCalls = 0;

  @override
  Future<SeriesResponse> getSeries(
    int pondId, {
    required String parameter,
    String? from,
    String? to,
    required String bucket,
  }) async {
    seriesCalls++;
    return SeriesResponse(
      pondId: pondId,
      parameter: parameter,
      bucket: bucket,
      data: points,
    );
  }

  @override
  Future<List<ThresholdModel>> getThresholds() async => thresholds;

  @override
  Future<({List<SensorReadingModel> data, int lastPage, int currentPage})>
  getReadings(
    int pondId, {
    String? from,
    String? to,
    String? parameter,
    int perPage = 15,
    int page = 1,
  }) async => (
    data: readings,
    lastPage: readingsLastPage,
    currentPage: page,
  );

  @override
  Future<LatestReadingResponse> getLatest(int pondId) async =>
      LatestReadingResponse(
        pondId: pondId,
        pondName: 'Kolam Uji',
        readingId: 1,
        recordedAt: '2026-11-25T10:00:00Z',
        deviceOffline: false,
        parameters: const {},
      );
}

SeriesPoint _point(int minutesAgo, double avg, String status) {
  final at = DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo));
  return _pointAt(at, 0, avg, status);
}

SeriesPoint _pointAt(DateTime now, int minutesAgo, double avg, String status) {
  final at = now.toUtc().subtract(Duration(minutes: minutesAgo));
  return SeriesPoint(
    bucketStart: at.toIso8601String(),
    avg: avg,
    min: avg - 0.1,
    max: avg + 0.1,
    count: 1,
    status: status,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<_FakeReadingRepository> pumpHistory(
    WidgetTester tester,
    List<SeriesPoint> points, {
    List<ThresholdModel>? thresholds,
    DateTime Function()? nowProvider,
    List<SensorReadingModel> readings = const [],
    int readingsLastPage = 1,
    double width = 360,
    double height = 2600,
    double? textScale,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    if (textScale != null) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    final repo = thresholds == null
        ? _FakeReadingRepository(
            points,
            readings: readings,
            readingsLastPage: readingsLastPage,
          )
        : _FakeReadingRepository(
            points,
            thresholds: thresholds,
            readings: readings,
            readingsLastPage: readingsLastPage,
          );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pondRepositoryProvider.overrideWithValue(MockPondRepository()),
          readingRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HistoryScreen(nowProvider: nowProvider),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    return repo;
  }

  group('Widget Tests: Grafik riwayat', () {
    testWidgets('nol titik menampilkan keadaan kosong, bukan grafik kosong', (
      tester,
    ) async {
      await pumpHistory(tester, const []);

      expect(find.byKey(const Key('chart-empty')), findsOneWidget);
      expect(find.byKey(const Key('chart-single-point')), findsNothing);
      expect(find.text('Belum ada data pada rentang ini'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('satu titik menampilkan kartu nilai, bukan garis', (
      tester,
    ) async {
      await pumpHistory(tester, [_point(60, 7.15, 'warning')]);

      expect(find.byKey(const Key('chart-single-point')), findsOneWidget);
      expect(find.byKey(const Key('chart-empty')), findsNothing);

      final value = tester.widget<Text>(
        find.byKey(const Key('chart-single-value')),
      );
      expect(value.data, '7,15 pH');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('banyak titik menampilkan grafik dan ringkasan rentang', (
      tester,
    ) async {
      await pumpHistory(tester, [
        _point(180, 7.0, 'normal'),
        _point(120, 7.4, 'normal'),
        _point(60, 8.0, 'warning'),
      ]);

      expect(find.byType(LineChart), findsOneWidget);
      expect(find.byKey(const Key('series-summary')), findsOneWidget);

      Text summary(String key) =>
          tester.widget<Text>(find.byKey(Key('summary-$key')));

      expect(summary('current').data, '8');
      expect(summary('Min').data, '7');
      expect(summary('Maks').data, '8');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('desimal nilai mengikuti aturan backend per parameter', (
      tester,
    ) async {
      await pumpHistory(
        tester,
        [_point(120, 0.021, 'normal'), _point(60, 0.0254, 'normal')],
        thresholds: const [
          ThresholdModel(
            id: 1,
            parameter: 'ph',
            label: 'pH',
            unit: 'pH',
            normalMin: 6.5,
            normalMax: 8.5,
            dangerMin: 6.0,
            dangerMax: 9.0,
          ),
          ThresholdModel(
            id: 3,
            parameter: 'ammonia',
            label: 'Amonia',
            unit: 'mg/L',
            decimals: 3,
            normalMax: 0.05,
            dangerMax: 0.20,
          ),
        ],
      );

      await tester.tap(find.text('Amonia'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      Text summary(String key) =>
          tester.widget<Text>(find.byKey(Key('summary-$key')));
      expect(summary('current').data, '0,025');
      expect(summary('Min').data, '0,021');
      expect(summary('Rata-rata').data, '0,023');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('bilah nilai menampilkan titik saat digeser (scrub)', (
      tester,
    ) async {
      await pumpHistory(tester, [
        _point(180, 7.0, 'normal'),
        _point(120, 7.4, 'normal'),
        _point(60, 8.0, 'warning'),
      ]);

      // Sebelum scrub: petunjuk, belum ada nilai.
      expect(find.byKey(const Key('chart-readout-value')), findsNothing);
      expect(
        find.text('Tahan dan geser untuk menelusuri nilai'),
        findsOneWidget,
      );

      final chart = find.byType(LineChart);
      final gesture = await tester.startGesture(tester.getCenter(chart));
      await tester.pump();
      await gesture.moveBy(const Offset(12, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('chart-readout-value')), findsOneWidget);
      // Titik tengah = 7,4 (dipilih berdasarkan jarak X, bukan warna).
      final readout = tester.widget<Text>(
        find.byKey(const Key('chart-readout-value')),
      );
      expect(readout.data, '7,4');

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('cubit memperbesar grafik dan Reset mengembalikan tampilan', (
      tester,
    ) async {
      await pumpHistory(tester, [
        _point(180, 7.0, 'normal'),
        _point(120, 7.4, 'normal'),
        _point(60, 8.0, 'warning'),
      ]);

      expect(find.byKey(const Key('chart-reset-zoom')), findsNothing);

      final center = tester.getCenter(find.byType(LineChart));
      final g1 = await tester.startGesture(
        center - const Offset(30, 0),
        pointer: 1,
      );
      final g2 = await tester.startGesture(
        center + const Offset(30, 0),
        pointer: 2,
      );
      await tester.pump();
      await g1.moveTo(center - const Offset(90, 0));
      await g2.moveTo(center + const Offset(90, 0));
      await tester.pump();
      await g1.up();
      await g2.up();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('chart-reset-zoom')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chart-reset-zoom')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chart-reset-zoom')), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('tombol Tabel menampilkan daftar titik yang sama', (
      tester,
    ) async {
      await pumpHistory(tester, [
        _point(120, 7.0, 'normal'),
        _point(60, 7.4, 'warning'),
      ]);

      await tester.tap(find.text('Tabel'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('series-table')), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('paginasi tabel tidak overflow pada layar sempit dan teks besar', (
      tester,
    ) async {
      await pumpHistory(
        tester,
        const [],
        width: 360,
        height: 900,
        textScale: 1.3,
        readingsLastPage: 2,
        readings: [
          SensorReadingModel(
            id: 1,
            pondId: 1,
            recordedAt: '2026-11-25T10:00:00Z',
            ph: 7.2,
          ),
        ],
        nowProvider: () => DateTime.utc(2026, 11, 25, 10),
      );

      final tableTab = find.text('Tabel');
      await tester.ensureVisible(tableTab);
      await tester.tap(tableTab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Sebelumnya'), findsOneWidget);
      expect(find.text('Halaman 1 / 2'), findsOneWidget);
      expect(find.text('Berikutnya'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('legenda memakai bentuk yang sama dengan penanda grafik', (
      tester,
    ) async {
      await pumpHistory(tester, [
        _point(180, 7.0, 'normal'),
        _point(120, 7.4, 'warning'),
        _point(60, 9.2, 'danger'),
      ]);

      final chart = tester.widget<LineChart>(find.byType(LineChart));
      final shapes = <SeriesMarkerShape>{};
      for (final bar in chart.data.lineBarsData) {
        for (var i = 0; i < bar.spots.length; i++) {
          final painter = bar.dotData.getDotPainter(bar.spots[i], 0, bar, i);
          if (painter is SeriesDotPainter) shapes.add(painter.shape);
        }
      }
      expect(shapes, contains(SeriesMarkerShape.diamond));
      expect(shapes, contains(SeriesMarkerShape.triangle));

      SeriesMarker legend(String key) =>
          tester.widget<SeriesMarker>(find.byKey(Key('legend-marker-$key')));

      expect(legend('normal').shape, SeriesMarkerShape.circle);
      expect(legend('warning').shape, SeriesMarkerShape.diamond);
      expect(legend('danger').shape, SeriesMarkerShape.triangle);
      expect(shapes, contains(legend('warning').shape));
      expect(shapes, contains(legend('danger').shape));

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('label sumbu X berjumlah 4–6 dan tidak bertumpuk', (
      tester,
    ) async {
      final times = [
        DateTime.utc(2026, 11, 25, 2, 7), // 09.07 WIB
        DateTime.utc(2026, 11, 25, 16, 59), // 23.59 WIB
      ];
      for (final now in times) {
        await pumpHistory(
          tester,
          [
            for (var i = 20; i >= 0; i--)
              _pointAt(now, i * 60, 7.0 + (i % 3) * 0.1, 'normal'),
          ],
          nowProvider: () => now,
        );

        final axisLabels = find.descendant(
          of: find.byType(LineChart),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Text &&
                RegExp(r'^\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
          ),
        );
        final labels = axisLabels.evaluate().toList();
        expect(labels.length, inInclusiveRange(4, 6));

        final rects = [
          for (final element in labels)
            tester.getRect(find.byWidget(element.widget)),
        ]..sort((a, b) => a.left.compareTo(b.left));
        for (var i = 1; i < rects.length; i++) {
          expect(
            rects[i].left,
            greaterThanOrEqualTo(rects[i - 1].right),
            reason: 'pada $now, label ${i - 1} dan $i bertumpuk',
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('jendela waktu tidak berubah saat widget dibangun ulang', (
      tester,
    ) async {
      final repo = await pumpHistory(tester, [
        _point(120, 7.0, 'normal'),
        _point(60, 7.4, 'normal'),
      ]);

      expect(repo.seriesCalls, 1);

      // Rebuild berulang tidak boleh memicu permintaan baru.
      for (var i = 0; i < 5; i++) {
        tester.element(find.byType(HistoryScreen)).markNeedsBuild();
        await tester.pump();
      }
      expect(repo.seriesCalls, 1);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
