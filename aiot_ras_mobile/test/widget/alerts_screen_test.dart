import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_repository.dart';
import 'package:aiot_ras_mobile/features/alerts/screens/alerts_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeAlertRepository implements AlertRepository {
  _FakeAlertRepository(this.alerts);

  final List<AlertModel> alerts;
  int listCalls = 0;

  @override
  Future<({List<AlertModel> data, int lastPage, int currentPage, int total})>
  listAlerts({
    int? pondId,
    bool? activeOnly,
    int perPage = 15,
    int page = 1,
  }) async {
    listCalls++;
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
  Future<AlertModel> markAsRead(int alertId) async {
    final index = alerts.indexWhere((a) => a.id == alertId);
    final old = alerts[index];
    final updated = AlertModel(
      id: old.id,
      pondId: old.pondId,
      parameter: old.parameter,
      level: old.level,
      direction: old.direction,
      value: old.value,
      message: old.message,
      triggeredAt: old.triggeredAt,
      resolvedAt: old.resolvedAt,
      readAt: DateTime.utc(2026, 11, 19, 8, 1).toIso8601String(),
      isActive: old.isActive,
    );
    alerts[index] = updated;
    return updated;
  }
}

AlertModel _alert(
  int id, {
  required String level,
  required bool active,
  DateTime? readAt,
  DateTime? resolvedAt,
}) => AlertModel(
  id: id,
  pondId: 1,
  parameter: id == 1 ? 'ph' : 'temperature',
  level: level,
  direction: 'low',
  value: 6.2,
  message: 'Peringatan $id',
  triggeredAt: DateTime.utc(2026, 11, 19, 8).toIso8601String(),
  resolvedAt: resolvedAt?.toUtc().toIso8601String(),
  readAt: readAt?.toUtc().toIso8601String(),
  isActive: active,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<_FakeAlertRepository> pumpAlerts(
    WidgetTester tester,
    List<AlertModel> alerts,
  ) async {
    tester.view.physicalSize = const Size(360, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeAlertRepository(alerts);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [alertRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: AlertsScreen(nowProvider: () => DateTime(2026, 11, 25, 10)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  group('Widget Tests: Peringatan', () {
    testWidgets('dikelompokkan Bahaya, Waspada, lalu Selesai', (tester) async {
      await pumpAlerts(tester, [
        _alert(1, level: 'warning', active: true),
        _alert(2, level: 'danger', active: true),
        _alert(
          3,
          level: 'warning',
          active: false,
          resolvedAt: DateTime.utc(2026, 11, 19, 9),
        ),
      ]);

      expect(find.text('Bahaya · 1'), findsOneWidget);
      expect(find.text('Waspada · 1'), findsOneWidget);
      expect(find.text('Selesai · 1'), findsOneWidget);

      final dangerY = tester
          .getTopLeft(find.byKey(const Key('alert-group-danger')))
          .dy;
      final warningY = tester
          .getTopLeft(find.byKey(const Key('alert-group-warning')))
          .dy;
      final resolvedY = tester
          .getTopLeft(find.byKey(const Key('alert-group-resolved')))
          .dy;

      expect(dangerY < warningY, isTrue);
      expect(warningY < resolvedY, isTrue);

      // Peringatan selesai berada di grup Selesai, bukan Waspada.
      expect(
        find.descendant(
          of: find.byKey(const Key('alert-group-resolved')),
          matching: find.byKey(const Key('alert-card-3')),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'penanda belum dibaca hanya untuk peringatan yang belum dibaca',
      (tester) async {
        await pumpAlerts(tester, [
          _alert(1, level: 'warning', active: true),
          _alert(
            2,
            level: 'warning',
            active: true,
            readAt: DateTime.utc(2026, 11, 19, 8, 30),
          ),
        ]);

        expect(find.byKey(const Key('alert-unread-1')), findsOneWidget);
        expect(find.byKey(const Key('alert-unread-2')), findsNothing);
        expect(find.text('Belum dibaca'), findsOneWidget);
      },
    );

    testWidgets('tandai dibaca menghapus penanda tanpa memuat ulang ganda', (
      tester,
    ) async {
      final repo = await pumpAlerts(tester, [
        _alert(1, level: 'warning', active: true),
      ]);
      final callsBefore = repo.listCalls;

      await tester.tap(find.byKey(const Key('alert-mark-read-1')));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(repo.alerts.first.readAt, isNotNull);
      expect(find.byKey(const Key('alert-unread-1')), findsNothing);
      // Satu kali muat ulang setelah aksi, bukan berulang.
      expect(repo.listCalls, callsBefore + 1);
    });

    testWidgets('tanpa peringatan menampilkan keadaan kosong', (tester) async {
      await pumpAlerts(tester, const []);

      expect(find.text('Tidak ada peringatan.'), findsOneWidget);
      expect(find.byKey(const Key('alert-group-danger')), findsNothing);
    });
  });
}
