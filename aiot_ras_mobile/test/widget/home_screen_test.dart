import 'dart:async';

import 'package:aiot_ras_mobile/features/admin/data/admin_user_model.dart';
import 'package:aiot_ras_mobile/features/alerts/alert_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_device_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_pond_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_user_providers.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_devices_screen.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_ponds_screen.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_users_screen.dart';
import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_summary_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_summary_repository.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_summary_providers.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_model.dart';
import 'package:aiot_ras_mobile/features/pond/pond_providers.dart';
import 'package:aiot_ras_mobile/features/pond/screens/home_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:aiot_ras_mobile/shared/widgets/skeleton_box.dart';
import 'package:aiot_ras_mobile/shared/widgets/summary_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _HomeAuthNotifier extends AuthNotifier {
  _HomeAuthNotifier({required this.role, required this.name});

  final String role;
  final String name;

  @override
  AuthState build() => AuthState(
    user: UserModel(
      id: 1,
      name: name,
      email: 'demo@ras.local',
      role: role,
      isActive: true,
    ),
  );
}

class _FakeAdminSummaryRepository implements AdminSummaryRepository {
  _FakeAdminSummaryRepository(this.summary);

  final AdminSummary summary;
  int calls = 0;
  int failCalls = 0;
  Completer<AdminSummary>? pending;

  @override
  Future<AdminSummary> getSummary() async {
    calls++;
    if (failCalls > 0) {
      failCalls--;
      throw Exception('summary unavailable');
    }
    if (pending != null) return pending!.future;
    return summary;
  }
}

AdminSummary _adminSummary({bool zero = false}) => AdminSummary.fromJson({
  'ponds': {
    'total': zero ? 0 : 5,
    'active': zero ? 0 : 4,
    'by_status': {
      'normal': zero ? 0 : 1,
      'warning': zero ? 0 : 1,
      'danger': zero ? 0 : 1,
      'offline': zero ? 0 : 1,
      'no_data': zero ? 0 : 1,
    },
  },
  'devices': {'total': zero ? 0 : 4, 'active': zero ? 0 : 3, 'offline': zero ? 0 : 1},
  'alerts': {'active': zero ? 0 : 2, 'unread': zero ? 0 : 1},
  'users': {
    'total': zero ? 0 : 6,
    'active': zero ? 0 : 5,
    'admin': zero ? 0 : 2,
    'petugas': zero ? 0 : 4,
    'google_linked': zero ? 0 : 3,
  },
  'generated_at': '2026-11-29T11:05:00Z',
});

class _MotionPreferenceHarness extends StatefulWidget {
  const _MotionPreferenceHarness({
    super.key,
    required this.child,
    this.initialReduceMotion = false,
  });

  final Widget child;
  final bool initialReduceMotion;

  @override
  State<_MotionPreferenceHarness> createState() =>
      _MotionPreferenceHarnessState();
}

class _MotionPreferenceHarnessState extends State<_MotionPreferenceHarness> {
  late bool _reduceMotion = widget.initialReduceMotion;

  void enableReduceMotion() => setState(() => _reduceMotion = true);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: _reduceMotion),
    child: widget.child,
  );
}

const _basePonds = <PondModel>[
  PondModel(
    id: 1,
    name: 'Kolam Simulasi',
    location: 'Laboratorium IoT',
    isActive: true,
    overallStatus: 'normal',
    activeAlertsCount: 0,
    deviceOffline: false,
    lastReadingAt: '2026-11-15T14:22:40+00:00',
    latestReading: PondLatestReading(
      recordedAt: '2026-11-15T14:22:40+00:00',
      parameters: {
        'ph': PondParameterLatest(value: 7.15, unit: 'pH', status: 'normal'),
        'temperature': PondParameterLatest(
          value: 28.4,
          unit: '°C',
          status: 'normal',
        ),
        'ammonia': PondParameterLatest(
          value: 0.025,
          unit: 'mg/L',
          status: 'normal',
        ),
        'turbidity': PondParameterLatest(
          value: 22.5,
          unit: 'NTU',
          status: 'normal',
        ),
        'dissolved_oxygen': PondParameterLatest(
          value: 6.2,
          unit: 'mg/L',
          status: 'normal',
        ),
        'water_level': PondParameterLatest(
          value: 82.0,
          unit: '%',
          status: 'normal',
        ),
      },
    ),
  ),
  PondModel(
    id: 2,
    name: 'Kolam Demo RAS 1',
    location: 'Fasilitas Riset Akuakultur Blok A',
    isActive: true,
    overallStatus: 'warning',
    activeAlertsCount: 1,
    deviceOffline: true,
    lastReadingAt: '2026-11-15T10:05:00+00:00',
    latestReading: PondLatestReading(
      recordedAt: '2026-11-15T10:05:00+00:00',
      parameters: {
        'ph': PondParameterLatest(value: 6.2, unit: 'pH', status: 'warning'),
      },
    ),
  ),
];

PondModel _criticalPond(int id, String status) => PondModel(
  id: id,
  name: 'Kolam $status',
  location: 'Lokasi uji',
  isActive: true,
  overallStatus: status,
  activeAlertsCount: 2,
  deviceOffline: false,
  lastReadingAt: '2026-11-15T14:22:40+00:00',
  latestReading: const PondLatestReading(
    recordedAt: '2026-11-15T14:22:40+00:00',
    parameters: {
      'ph': PondParameterLatest(value: 5.8, unit: 'pH', status: 'danger'),
    },
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    double width = 360,
    double height = 2600,
    double textScale = 1,
    String role = 'petugas',
    String name = 'Petugas Kolam',
    List<PondModel> ponds = _basePonds,
    bool reduceMotion = false,
    ThemeMode themeMode = ThemeMode.light,
    DateTime? fixedNow,
    DateTime Function()? nowProvider,
    Future<List<PondModel>> Function()? loadPonds,
    bool settleEntrance = true,
    GlobalKey<_MotionPreferenceHarnessState>? motionPreferenceKey,
    _FakeAdminSummaryRepository? summaryRepository,
    bool overrideAdminListProviders = false,
    VoidCallback? onAdminAlertsTap,
    VoidCallback? onAlertsTap,
  }) async {
    // Layar tinggi agar kedua kartu kolam ikut dibangun (bukan hanya yang
    // terlihat) sehingga dapat diperiksa tanpa menggulir.
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final resolvedSummaryRepository = summaryRepository ??
        (role == 'admin'
            ? _FakeAdminSummaryRepository(_adminSummary())
            : null);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pondListProvider.overrideWith(
            (ref) => loadPonds?.call() ?? Future.value(ponds),
          ),
          unreadAlertCountProvider.overrideWith((ref) async => 2),
          authProvider.overrideWith(
            () => _HomeAuthNotifier(role: role, name: name),
          ),
          if (resolvedSummaryRepository != null)
            adminSummaryRepositoryProvider.overrideWithValue(
              resolvedSummaryRepository,
            ),
          if (overrideAdminListProviders)
            adminPondListProvider.overrideWith((ref) async => const <PondModel>[]),
          if (overrideAdminListProviders)
            adminDeviceListProvider.overrideWith((ref) async => const []),
          if (overrideAdminListProviders)
            adminUserListProvider.overrideWith((ref) async => const <AdminUser>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: _MotionPreferenceHarness(
            key: motionPreferenceKey,
            initialReduceMotion: reduceMotion,
            child: HomeScreen(
              nowUtc: fixedNow ?? (nowProvider == null
                  ? DateTime.utc(2026, 11, 25, 10)
                  : null),
              nowProvider: nowProvider,
              animateLiveIndicators: false,
              onAdminAlertsTap: onAdminAlertsTap,
              onAlertsTap: onAlertsTap,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    if (settleEntrance) await tester.pumpAndSettle();
  }

  group('Widget Tests: Beranda', () {
    testWidgets('filter status menampilkan hanya kolam yang sesuai', (
      tester,
    ) async {
      await pumpHome(
        tester,
        ponds: [
          _basePonds.first,
          _criticalPond(3, 'danger'),
          _criticalPond(4, 'normal'),
        ],
        reduceMotion: true,
      );

      expect(find.byKey(const Key('home-filter-all')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home-filter-danger')));
      await tester.pumpAndSettle();

      expect(find.text('Kolam danger'), findsOneWidget);
      expect(find.text('Kolam Simulasi'), findsNothing);
      expect(find.text('Kolam normal'), findsNothing);
      expect(find.byKey(const Key('home-filter-count')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('home-filter-count'))).data,
        '1 kolam',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('lonceng Beranda menunjukkan jumlah belum dibaca', (
      tester,
    ) async {
      await pumpHome(tester, reduceMotion: true);

      expect(find.byKey(const Key('home-alerts')), findsOneWidget);
      expect(find.byKey(const Key('home-alerts-badge')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('home-alerts-badge'))).data,
        '2',
      );
    });

    testWidgets('waktu relatif maju memakai jam yang dapat dibekukan', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 11, 15, 14, 23);
      await pumpHome(
        tester,
        fixedNow: null,
        nowProvider: () => now,
        reduceMotion: true,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('pond-update-1'))).data,
        contains('baru saja'),
      );

      now = now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('pond-update-1'))).data,
        contains('2 menit lalu'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('admin melihat ringkasan status dan total yang benar', (
      tester,
    ) async {
      final repository = _FakeAdminSummaryRepository(_adminSummary());
      await pumpHome(
        tester,
        role: 'admin',
        summaryRepository: repository,
        reduceMotion: true,
      );

      expect(find.byKey(const Key('admin-summary-panel')), findsOneWidget);
      expect(find.text('Ringkasan Admin'), findsOneWidget);
      expect(find.byKey(const Key('admin-summary-card-ponds')), findsOneWidget);
      expect(find.byKey(const Key('admin-summary-card-devices')), findsOneWidget);
      expect(find.byKey(const Key('admin-summary-card-alerts')), findsOneWidget);
      expect(find.byKey(const Key('admin-summary-card-users')), findsOneWidget);
      expect(find.byKey(const Key('admin-summary-status-offline')), findsOneWidget);
      void expectCount(String key, String value) {
        final valueFinder = find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(Text),
        );
        expect(
          tester.widget<Text>(valueFinder.first).data,
          value,
          reason: key,
        );
      }

      expectCount('admin-summary-ponds-total', '5');
      expectCount('admin-summary-ponds-active', '4');
      expectCount('admin-summary-status-normal', '1');
      expectCount('admin-summary-status-warning', '1');
      expectCount('admin-summary-status-danger', '1');
      expectCount('admin-summary-status-offline', '1');
      expectCount('admin-summary-status-no-data', '1');
      expectCount('admin-summary-devices-total', '4');
      expectCount('admin-summary-devices-active', '3');
      expectCount('admin-summary-devices-offline', '1');
      expectCount('admin-summary-alerts-active', '2');
      expectCount('admin-summary-alerts-unread', '1');
      expectCount('admin-summary-users-total', '6');
      expectCount('admin-summary-users-active', '5');
      expectCount('admin-summary-users-admin', '2');
      expectCount('admin-summary-users-petugas', '4');
      expectCount('admin-summary-users-google', '3');
      expect(
        find.descendant(
          of: find.byKey(const Key('admin-summary-card-devices')),
          matching: find.byIcon(Icons.wifi_off_outlined),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('petugas tidak melihat ringkasan admin', (tester) async {
      final repository = _FakeAdminSummaryRepository(_adminSummary());
      await pumpHome(tester, summaryRepository: repository, reduceMotion: true);

      expect(find.byKey(const Key('admin-summary-panel')), findsNothing);
      expect(repository.calls, 0);
    });

    testWidgets('ringkasan menampilkan galat dan dapat dicoba lagi', (
      tester,
    ) async {
      final repository = _FakeAdminSummaryRepository(_adminSummary())
        ..failCalls = 1;
      await pumpHome(
        tester,
        role: 'admin',
        summaryRepository: repository,
        reduceMotion: true,
      );

      expect(find.byKey(const Key('admin-summary-error')), findsOneWidget);
      await tester.tap(find.byKey(const Key('admin-summary-retry')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('admin-summary-card-ponds')), findsOneWidget);
      expect(repository.calls, 2);
    });

    testWidgets('ringkasan nol tetap aman dan menampilkan nilai nol', (
      tester,
    ) async {
      await pumpHome(
        tester,
        role: 'admin',
        summaryRepository: _FakeAdminSummaryRepository(_adminSummary(zero: true)),
        reduceMotion: true,
      );

      expect(find.byKey(const Key('admin-summary-card-users')), findsOneWidget);
      for (final key in [
        'admin-summary-ponds-total',
        'admin-summary-ponds-active',
        'admin-summary-status-normal',
        'admin-summary-status-warning',
        'admin-summary-status-danger',
        'admin-summary-status-offline',
        'admin-summary-status-no-data',
        'admin-summary-devices-total',
        'admin-summary-devices-active',
        'admin-summary-devices-offline',
        'admin-summary-alerts-active',
        'admin-summary-alerts-unread',
        'admin-summary-users-total',
        'admin-summary-users-active',
        'admin-summary-users-admin',
        'admin-summary-users-petugas',
        'admin-summary-users-google',
      ]) {
        expect(
          tester.widget<Text>(
            find.descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(Text),
            ).first,
          ).data,
          '0',
          reason: key,
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('ringkasan memuat placeholder sebelum data tiba', (tester) async {
      final repository = _FakeAdminSummaryRepository(_adminSummary())
        ..pending = Completer<AdminSummary>();
      await pumpHome(
        tester,
        role: 'admin',
        summaryRepository: repository,
        reduceMotion: true,
      );

      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('admin-summary-card-ponds')), findsNothing);
      repository.pending!.complete(_adminSummary());
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('admin-summary-card-ponds')), findsOneWidget);
    });

    testWidgets('kartu ringkasan menavigasi ke tujuan admin yang sesuai', (
      tester,
    ) async {
      var alertsTapped = false;
      await pumpHome(
        tester,
        role: 'admin',
        summaryRepository: _FakeAdminSummaryRepository(_adminSummary()),
        reduceMotion: true,
        overrideAdminListProviders: true,
        onAdminAlertsTap: () => alertsTapped = true,
      );

      Future<void> openCard(String key, String destination) async {
        final card = find.byKey(Key(key));
        await tester.ensureVisible(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(find.text(destination), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }

      await openCard('admin-summary-card-ponds', 'Kelola Kolam');
      await openCard('admin-summary-card-devices', 'Kelola Perangkat');
      await openCard('admin-summary-card-users', 'Kelola Pengguna');
      await tester.ensureVisible(find.byKey(const Key('admin-summary-card-alerts')));
      await tester.tap(find.byKey(const Key('admin-summary-card-alerts')));
      expect(alertsTapped, isTrue);
      expect(find.byType(AdminPondsScreen), findsNothing);
      expect(find.byType(AdminDevicesScreen), findsNothing);
      expect(find.byType(AdminUsersScreen), findsNothing);
    });

    testWidgets('ringkasan tidak overflow pada lebar 360 dan skala 1,3', (
      tester,
    ) async {
      await pumpHome(
        tester,
        width: 360,
        textScale: 1.3,
        role: 'admin',
        summaryRepository: _FakeAdminSummaryRepository(_adminSummary()),
        reduceMotion: true,
      );

      expect(find.byKey(const Key('admin-summary-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kartu kesehatan menimpa hero dan konten tetap di bawahnya', (
      tester,
    ) async {
      await pumpHome(tester, height: 1200, reduceMotion: true);

      final hero = tester.getRect(find.byKey(const Key('home-hero')));
      final healthCard = tester.getRect(
        find.byKey(const Key('pond-health-summary')),
      );
      final summary = tester.getRect(
        find.byKey(const Key('summary-strip')),
      );

      expect(hero.bottom - healthCard.top, inInclusiveRange(24.0, 32.0));
      expect(summary.top, greaterThanOrEqualTo(healthCard.bottom));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('menampilkan sapaan, tanggal WIB, dan enam nilai per kolam', (
      tester,
    ) async {
      await pumpHome(tester, fixedNow: DateTime.utc(2026, 11, 15, 14, 23));

      expect(find.byKey(const Key('home-greeting')), findsOneWidget);
      expect(find.text('Halo, Petugas'), findsOneWidget);
      expect(find.byKey(const Key('role-chip')), findsOneWidget);
      expect(find.text('Petugas'), findsOneWidget);
      expect(find.byKey(const Key('home-date-line')), findsOneWidget);
      final updatedLine = tester.widget<Text>(
        find.byKey(const Key('home-updated-line')),
      );
      expect(updatedLine.data, contains('Diperbarui'));
      expect(updatedLine.data, contains('baru saja'));
      expect(updatedLine.data, contains('WIB'));
      expect(
        tester.widget<Text>(find.byKey(const Key('home-date-line'))).data,
        contains('WIB'),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('pond-update-1'))).data,
        contains('WIB'),
      );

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

    testWidgets('Admin melihat sapaan dan chip dengan label peran yang ada', (
      tester,
    ) async {
      await pumpHome(
        tester,
        role: 'admin',
        name: 'Admin Sistem',
        textScale: 1.3,
      );

      expect(find.text('Halo, Admin'), findsOneWidget);
      expect(find.byKey(const Key('role-chip')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('role-chip')),
          matching: find.text('Admin'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pond-card-1')), findsOneWidget);
      expect(tester.takeException(), isNull);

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

    testWidgets('kartu kesehatan menampilkan 3 dari 4 tanpa menghitung offline', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpHome(
          tester,
          height: 1200,
          reduceMotion: true,
          ponds: [
            _basePonds.first,
            _criticalPond(3, 'normal'),
            _criticalPond(4, 'normal'),
            _basePonds[1],
          ],
        );

        expect(find.byKey(const Key('pond-health-summary')), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('pond-health-normal-count'))).data,
          '3/4',
        );
        expect(find.bySemanticsLabel('3 dari 4 kolam Normal'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          semantics.dispose();
        }
      }
    });

    testWidgets('ketuk ubin ringkasan memilih filter status yang sesuai', (
      tester,
    ) async {
      await pumpHome(
        tester,
        height: 1200,
        reduceMotion: true,
        ponds: [..._basePonds, _criticalPond(4, 'warning')],
      );

      await tester.tap(find.byKey(const Key('summary-tile-warning')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<ChoiceChip>(find.byKey(const Key('home-filter-warning')))
            .selected,
        isTrue,
      );
      expect(find.byKey(const Key('pond-card-4')), findsOneWidget);
      expect(find.byKey(const Key('home-filter-count')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('hero menyusut saat digulir dan kontrol tetap dapat diketuk', (
      tester,
    ) async {
      var alertsTapped = false;
      await pumpHome(
        tester,
        height: 800,
        reduceMotion: true,
        onAlertsTap: () => alertsTapped = true,
      );

      final hero = find.byKey(const Key('home-hero'));
      final firstSummaryTile = find.byKey(const Key('summary-tile-normal'));
      expect(
        tester.getTopLeft(firstSummaryTile).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(hero).dy),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(tester.getSize(hero).height, lessThanOrEqualTo(kToolbarHeight));
      final alertsButton = find.byKey(const Key('home-alerts'));
      expect(tester.getRect(alertsButton).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(alertsButton).right, lessThanOrEqualTo(360));
      expect(find.byKey(const Key('pond-card-1')), findsOneWidget);
      await tester.tap(alertsButton);
      expect(alertsTapped, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('jalur ringkasan responsif dan menampilkan ikon, kata, angka', (
      tester,
    ) async {
      for (final width in [360.0, 507.0, 768.0]) {
        await pumpHome(
          tester,
          width: width,
          height: 1200,
          textScale: 1.3,
          reduceMotion: true,
        );

        final strip = find.byKey(const Key('summary-strip-scroll'));
        if (width < 480) {
          expect(strip, findsOneWidget);
          final stripRect = tester.getRect(strip);
          final fifth = tester.getRect(
            find.byKey(const Key('summary-tile-no_data')),
          );
          expect(fifth.left, lessThan(stripRect.right));
          expect(fifth.right, greaterThan(stripRect.right));
        } else {
          expect(strip, findsNothing);
          final rects = SummaryStrip.levels
              .map((level) =>
                  tester.getRect(find.byKey(Key('summary-tile-$level'))))
              .toList();
          expect(rects.map((rect) => rect.top).toSet(), hasLength(1));
          expect(rects.last.right, lessThanOrEqualTo(width));
        }
        for (final level in SummaryStrip.levels) {
          final tileFinder = find.byKey(Key('summary-tile-$level'));
          expect(
            find.descendant(of: tileFinder, matching: find.byType(Icon)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: tileFinder, matching: find.byType(Text)),
            findsNWidgets(2),
          );
        }
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('hero skala teks 1,3 tetap aman di posisi awal dan menyusut', (
      tester,
    ) async {
      await pumpHome(
        tester,
        height: 900,
        textScale: 1.3,
        reduceMotion: true,
      );
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byKey(const Key('home-hero'))).height,
          lessThanOrEqualTo(kToolbarHeight * 1.3));
      expect(tester.getRect(find.byKey(const Key('home-alerts'))).height,
          greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });

    testWidgets('hero dan kartu sehat aman pada tiga lebar dan dua skala teks', (
      tester,
    ) async {
      for (final width in [360.0, 507.0, 768.0]) {
        for (final scale in [1.0, 1.3]) {
          await pumpHome(
            tester,
            width: width,
            height: 1100,
            textScale: scale,
            reduceMotion: true,
          );

          final heroFinder = find.byKey(const Key('home-hero'));
          final healthFinder = find.byKey(const Key('pond-health-summary'));
          final hero = tester.getRect(heroFinder);
          final health = tester.getRect(healthFinder);
          expect(hero.bottom - health.top, inInclusiveRange(24.0, 32.0));
          expect(tester.takeException(), isNull, reason: '$width px, skala $scale');

          await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
          await tester.pumpAndSettle();

          expect(
            tester.getSize(heroFinder).height,
            lessThanOrEqualTo(kToolbarHeight * scale),
            reason: '$width px, skala $scale setelah gulir',
          );
          for (final key in ['home-alerts', 'home-refresh']) {
            final rect = tester.getRect(find.byKey(Key(key)));
            expect(rect.height, greaterThanOrEqualTo(44));
            expect(rect.right, lessThanOrEqualTo(width));
          }
          expect(find.byKey(const Key('pond-card-1')), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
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

    testWidgets('stagger selesai dan status kolam tetap mengikuti data', (
      tester,
    ) async {
      await pumpHome(
        tester,
        ponds: [
          ..._basePonds,
          _criticalPond(3, 'danger'),
          _criticalPond(4, 'warning'),
        ],
      );

      expect(find.byKey(const Key('pond-card-2')), findsOneWidget);
      expect(find.byKey(const Key('status-chip-offline')), findsOneWidget);
      expect(find.byKey(const Key('status-chip-danger')), findsOneWidget);
      expect(find.byKey(const Key('status-chip-warning')), findsOneWidget);
      expect(find.byKey(const Key('pond-attention-3')), findsOneWidget);
      expect(find.byKey(const Key('pond-device-3')), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Reduce Motion menampilkan Beranda tanpa animasi masuk', (
      tester,
    ) async {
      await pumpHome(tester, reduceMotion: true, textScale: 1.3);

      expect(find.byKey(const Key('home-hero')), findsOneWidget);
      expect(find.byKey(const Key('pond-card-1')), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('menutup layar saat entrance berjalan membersihkan ticker', (
      tester,
    ) async {
      await pumpHome(tester, settleEntrance: false);
      expect(tester.binding.hasScheduledFrame, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Reduce Motion menghentikan entrance yang sedang berjalan', (
      tester,
    ) async {
      final motionKey = GlobalKey<_MotionPreferenceHarnessState>();
      await pumpHome(
        tester,
        settleEntrance: false,
        motionPreferenceKey: motionKey,
      );
      expect(tester.binding.hasScheduledFrame, isTrue);

      motionKey.currentState!.enableReduceMotion();
      await tester.pump();
      // Consume a frame already queued by the entrance ticker before checking
      // that Reduce Motion has stopped scheduling further frames.
      await tester.pump();

      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('kartu Bahaya dan Waspada muat pada skala teks 130%', (
      tester,
    ) async {
      await pumpHome(
        tester,
        textScale: 1.3,
        ponds: [_criticalPond(3, 'danger'), _criticalPond(4, 'warning')],
      );

      expect(find.byKey(const Key('status-chip-danger')), findsOneWidget);
      expect(find.byKey(const Key('status-chip-warning')), findsOneWidget);
      expect(find.byKey(const Key('pond-attention-3')), findsOneWidget);
      expect(find.byKey(const Key('pond-attention-4')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('skeleton shimmer selesai dan berhenti', (tester) async {
      final pending = Completer<List<PondModel>>();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [pondListProvider.overrideWith((ref) => pending.future)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const HomeScreen(animateLiveIndicators: false),
          ),
        ),
      );

      expect(find.byKey(const Key('home-skeleton')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('tombol refresh memuat daftar lagi', (tester) async {
      var calls = 0;
      await pumpHome(
        tester,
        loadPonds: () async {
          calls++;
          return _basePonds;
        },
      );

      expect(calls, 1);
      await tester.tap(find.byKey(const Key('home-refresh')));
      await tester.pumpAndSettle();
      expect(calls, 2);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'refresh saat stagger berjalan aman saat jumlah kolam bertambah',
      (tester) async {
        var calls = 0;
        await pumpHome(
          tester,
          settleEntrance: false,
          loadPonds: () async {
            calls++;
            return calls == 1
                ? _basePonds
                : [
                    ..._basePonds,
                    _criticalPond(3, 'danger'),
                    _criticalPond(4, 'warning'),
                  ];
          },
        );
        await tester.tap(find.byKey(const Key('home-refresh')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('pond-card-3')), findsOneWidget);
        expect(find.byKey(const Key('pond-card-4')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('keadaan kosong memberi arahan yang jelas', (tester) async {
      await pumpHome(tester, ponds: const []);

      expect(find.text('Tidak ada kolam yang terdaftar.'), findsOneWidget);
      expect(
        find.textContaining('Belum ada kolam untuk ditampilkan'),
        findsOneWidget,
      );
      expect(find.text(AppStrings.retry), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('galat memuat tidak disamarkan sebagai data normal', (
      tester,
    ) async {
      await pumpHome(
        tester,
        loadPonds: () async => throw StateError('detail internal uji'),
      );

      expect(find.text('Gagal memuat data'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.textContaining('detail internal uji'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
