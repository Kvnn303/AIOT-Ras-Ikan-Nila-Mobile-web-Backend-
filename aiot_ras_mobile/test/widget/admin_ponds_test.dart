import 'dart:async';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/core/screens/main_nav_screen.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_pond_repository.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_user_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_summary_repository.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_summary_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_user_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_pond_providers.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_menu_screen.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_ponds_screen.dart';
import 'package:aiot_ras_mobile/features/alerts/alert_providers.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_model.dart';
import 'package:aiot_ras_mobile/features/alerts/data/alert_repository.dart';
import 'package:aiot_ras_mobile/features/alerts/data/notification_settings_model.dart';
import 'package:aiot_ras_mobile/features/alerts/notification_settings_provider.dart';
import 'package:aiot_ras_mobile/features/alerts/services/notification_service.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_model.dart';
import 'package:aiot_ras_mobile/features/pond/pond_providers.dart';
import 'package:aiot_ras_mobile/features/readings/data/threshold_model.dart';
import 'package:aiot_ras_mobile/features/readings/reading_providers.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _RoleAuthNotifier extends AuthNotifier {
  _RoleAuthNotifier(this.role);

  final String role;

  @override
  AuthState build() => AuthState(
    user: UserModel(
      id: 1,
      name: 'Pengguna Uji',
      email: 'uji@ras.local',
      role: role,
      isActive: true,
    ),
  );
}

class _FakeAdminPondRepository implements AdminPondRepository {
  _FakeAdminPondRepository(this.ponds);

  List<PondModel> ponds;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  int listCalls = 0;
  Object? listError;
  Object? createError;
  Object? deleteError;
  Object? updateError;
  Completer<void>? updateGate;
  Completer<void>? createGate;

  @override
  Future<List<PondModel>> listPonds() async {
    listCalls++;
    if (listError case final error?) throw error;
    return ponds;
  }

  @override
  Future<PondModel> createPond({
    required String name,
    required String location,
    required bool isActive,
  }) async {
    createCalls++;
    await createGate?.future;
    if (createError case final error?) throw error;
    final pond = _pond(createCalls + 10, name, location, isActive);
    ponds = [...ponds, pond];
    return pond;
  }

  @override
  Future<void> deletePond(int id) async {
    deleteCalls++;
    if (deleteError case final error?) throw error;
    ponds = ponds.where((pond) => pond.id != id).toList();
  }

  @override
  Future<PondModel> updatePond({
    required int id,
    required String name,
    required String location,
    required bool isActive,
  }) async {
    updateCalls++;
    await updateGate?.future;
    if (updateError case final error?) throw error;
    final updated = _pond(id, name, location, isActive);
    ponds = ponds.map((pond) => pond.id == id ? updated : pond).toList();
    return updated;
  }
}

PondModel _pond(int id, String name, String location, bool active) => PondModel(
  id: id,
  name: name,
  location: location,
  isActive: active,
  activeAlertsCount: 0,
  deviceOffline: false,
);

class _NoOpNotificationService implements NotificationService {
  final _controller = StreamController<InAppNotificationEvent>.broadcast();

  @override
  Stream<InAppNotificationEvent> get notificationStream => _controller.stream;
  @override
  NotificationSettings get settings => const NotificationSettings();
  @override
  Future<void> initialize() async {}
  @override
  Future<void> updateSettings(NotificationSettings settings) async {}
  @override
  Future<void> muteForOneHour() async {}
  @override
  Future<void> unmute() async {}
  @override
  Future<void> processAlerts({
    required List<AlertModel> activeAlerts,
    List<AlertModel> resolvedAlerts = const [],
  }) async {}
  @override
  Future<void> showSystemNotification({
    required String title,
    required String body,
    required String level,
    int? pondId,
  }) async {}
  @override
  void dispose() => _controller.close();
}

class _EmptyAlertRepository implements AlertRepository {
  @override
  Future<({List<AlertModel> data, int lastPage, int currentPage, int total})>
  listAlerts({int? pondId, bool? activeOnly, int perPage = 15, int page = 1}) async => (
    data: <AlertModel>[],
    lastPage: 1,
    currentPage: 1,
    total: 0,
  );

  @override
  Future<AlertModel> markAsRead(int alertId) async => throw UnimplementedError();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Widget buildAdminScreen(
    _FakeAdminPondRepository repository, {
    String role = 'admin',
    double textScale = 1,
    ThemeMode themeMode = ThemeMode.light,
  }) =>
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _RoleAuthNotifier(role)),
          adminPondRepositoryProvider.overrideWithValue(repository),
          adminPondListProvider.overrideWith((ref) => repository.listPonds()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: const AdminPondsScreen(),
          ),
        ),
      );

  Future<void> pumpPonds(
    WidgetTester tester,
    _FakeAdminPondRepository repository, {
    String role = 'admin',
    double textScale = 1,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      buildAdminScreen(
        repository,
        role: role,
        textScale: textScale,
        themeMode: themeMode,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('petugas tidak mendapat tab Kelola di navigasi bawah', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _RoleAuthNotifier('petugas')),
          adminSummaryRepositoryProvider.overrideWithValue(
            MockAdminSummaryRepository(),
          ),
          pondRepositoryProvider.overrideWithValue(MockPondRepository()),
          readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
          alertRepositoryProvider.overrideWithValue(_EmptyAlertRepository()),
          pondListProvider.overrideWith((ref) => Future.value(<PondModel>[])),
          thresholdsProvider.overrideWith(
            (ref) => Future.value(<ThresholdModel>[]),
          ),
          unreadAlertCountProvider.overrideWith((ref) async => 0),
          notificationServiceProvider.overrideWithValue(_NoOpNotificationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MainNavScreen(animateLiveIndicators: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Kelola'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('admin mendapat tab Kelola di navigasi bawah', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _RoleAuthNotifier('admin')),
          adminSummaryRepositoryProvider.overrideWithValue(
            MockAdminSummaryRepository(),
          ),
          pondRepositoryProvider.overrideWithValue(MockPondRepository()),
          readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
          alertRepositoryProvider.overrideWithValue(_EmptyAlertRepository()),
          pondListProvider.overrideWith((ref) => Future.value(<PondModel>[])),
          thresholdsProvider.overrideWith(
            (ref) => Future.value(<ThresholdModel>[]),
          ),
          unreadAlertCountProvider.overrideWith((ref) async => 0),
          notificationServiceProvider.overrideWithValue(_NoOpNotificationService()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MainNavScreen(animateLiveIndicators: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Kelola'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('navigasi dan halaman utama responsif pada lebar 360–480 px', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final width in [360.0, 375.0, 390.0, 412.0, 480.0]) {
      for (final role in ['petugas', 'admin']) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        final notifications = _NoOpNotificationService();
        addTearDown(notifications.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _RoleAuthNotifier(role)),
              adminSummaryRepositoryProvider.overrideWithValue(
                MockAdminSummaryRepository(),
              ),
              pondRepositoryProvider.overrideWithValue(MockPondRepository()),
              readingRepositoryProvider.overrideWithValue(
                MockReadingRepository(),
              ),
              alertRepositoryProvider.overrideWithValue(
                _EmptyAlertRepository(),
              ),
              pondListProvider.overrideWith((ref) async => <PondModel>[]),
              thresholdsProvider.overrideWith((ref) async => <ThresholdModel>[]),
              unreadAlertCountProvider.overrideWith((ref) async => 0),
              notificationServiceProvider.overrideWithValue(notifications),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: width == 480 ? ThemeMode.dark : ThemeMode.light,
              home: const MainNavScreen(animateLiveIndicators: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final navigation = find.byKey(const Key('main-nav-bar'));
        expect(navigation, findsOneWidget);
        expect(tester.getSize(navigation).height, 64);

        final destinations = [
          ('home', 'Beranda'),
          ('history', 'Riwayat'),
          ('alerts', 'Peringatan'),
          ('account', 'Akun'),
          if (role == 'admin') ('manage', 'Kelola'),
        ];
        expect(destinations.length, role == 'admin' ? 5 : 4);
        for (final (id, label) in destinations) {
          final destinationLabel = find.descendant(
            of: find.byKey(Key('main-nav-$id')),
            matching: find.text(label),
          );
          expect(destinationLabel, findsOneWidget);
          await tester.tap(find.byKey(Key('main-nav-$id')));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$role, $width px, $label',
          );
        }

        await tester.pumpWidget(const SizedBox.shrink());
      }
    }
  });

  testWidgets('petugas yang membuka layar Kelola ditolak', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(() => _RoleAuthNotifier('petugas'))],
        child: MaterialApp(theme: AppTheme.light(), home: const AdminMenuScreen()),
      ),
    );

    expect(find.text('Anda tidak punya akses'), findsOneWidget);
  });

  testWidgets('menu admin mengaktifkan semua kategori Kelola', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _RoleAuthNotifier('admin')),
          adminUserListProvider.overrideWith((ref) async => <AdminUser>[]),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AdminMenuScreen()),
      ),
    );

    expect(find.text('Kolam'), findsOneWidget);
    expect(find.text('Perangkat'), findsOneWidget);
    expect(find.text('Ambang Batas'), findsOneWidget);
    expect(find.text('Pengguna'), findsOneWidget);
    final userMenu = find.byKey(const Key('admin-menu-users'));
    expect(userMenu, findsOneWidget);
    expect(
      find.descendant(of: userMenu, matching: find.byType(InkWell)),
      findsOneWidget,
    );
    expect(find.text('Segera'), findsNothing);
    await tester.tap(userMenu);
    await tester.pumpAndSettle();
    expect(find.text('Kelola Pengguna'), findsOneWidget);
  });

  testWidgets('daftar mendukung pencarian dan filter aktif/nonaktif', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(1, 'Kolam Utara', 'Utara', true),
      _pond(2, 'Kolam Selatan', 'Selatan', false),
    ]);
    await pumpPonds(tester, repository);

    expect(find.text('Kolam Utara'), findsOneWidget);
    expect(find.text('Kolam Selatan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pond-filter-active')));
    await tester.pumpAndSettle();
    expect(find.text('Kolam Utara'), findsOneWidget);
    expect(find.text('Kolam Selatan'), findsNothing);
    await tester.tap(find.byKey(const Key('pond-filter-inactive')));
    await tester.pumpAndSettle();
    expect(find.text('Kolam Selatan'), findsOneWidget);
    expect(find.text('Kolam Utara'), findsNothing);
    await tester.tap(find.byKey(const Key('pond-filter-all')));
    await tester.pumpAndSettle();
    expect(find.text('Kolam Utara'), findsOneWidget);
    expect(find.text('Kolam Selatan'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('admin-pond-search')), 'utara');
    await tester.pump();
    expect(find.text('Kolam Selatan'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Kolam Utara'), findsOneWidget);
    expect(find.text('Kolam Selatan'), findsNothing);
  });

  testWidgets('saklar kolam kembali bila server menolak', (tester) async {
    final repository = _FakeAdminPondRepository([_pond(1, 'Kolam Satu', 'Area A', true)])
      ..updateError = const ConflictException('Status kolam ditolak.')
      ..updateGate = Completer<void>();
    await pumpPonds(tester, repository);

    await tester.tap(find.byKey(const Key('pond-toggle-1')));
    await tester.pump();
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('pond-toggle-1'))).value,
      isFalse,
    );
    repository.updateGate!.complete();
    await tester.pumpAndSettle();

    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('pond-toggle-1'))).value,
      isTrue,
    );
    expect(find.text('Status kolam ditolak.'), findsOneWidget);
  });

  testWidgets('tarik untuk menyegarkan memuat ulang daftar kolam', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(1, 'Kolam Lama', 'Area utara', true),
    ]);
    await pumpPonds(tester, repository);
    expect(repository.listCalls, 1);

    repository.ponds = [_pond(2, 'Kolam Baru', 'Area selatan', true)];
    await tester.drag(find.byType(ListView).last, const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(repository.listCalls, 2);
    expect(find.text('Kolam Baru'), findsOneWidget);
    expect(find.text('Kolam Lama'), findsNothing);
  });

  testWidgets('daftar kosong memberi petunjuk tambah kolam', (tester) async {
    await pumpPonds(tester, _FakeAdminPondRepository([]));

    expect(find.text('Belum ada kolam.'), findsOneWidget);
    expect(find.byKey(const Key('admin-pond-add')), findsOneWidget);
  });

  testWidgets('galat memuat daftar menampilkan aksi coba lagi', (tester) async {
    final repository = _FakeAdminPondRepository([])
      ..listError = const NetworkException();
    await pumpPonds(tester, repository);

    expect(find.text('Tidak dapat terhubung ke server'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets('formulir memvalidasi nama dan lokasi per kolom', (tester) async {
    final repository = _FakeAdminPondRepository([]);
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('admin-pond-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pond-save')));
    await tester.pumpAndSettle();

    expect(find.text('Nama kolam wajib diisi.'), findsOneWidget);
    expect(find.text('Lokasi wajib diisi.'), findsOneWidget);
    expect(repository.createCalls, 0);
  });

  testWidgets('formulir menampilkan galat 422 per kolom dari server', (tester) async {
    final repository = _FakeAdminPondRepository([])
      ..createError = const ValidationException(
        'Data tidak valid.',
        errors: {
          'name': ['Nama kolam sudah digunakan.'],
          'location': ['Lokasi tidak valid.'],
        },
      );
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('admin-pond-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pond-name-field')), 'Kolam Baru');
    await tester.enterText(find.byKey(const Key('pond-location-field')), 'Area timur');
    await tester.tap(find.byKey(const Key('pond-save')));
    await tester.pumpAndSettle();

    expect(find.text('Nama kolam sudah digunakan.'), findsOneWidget);
    expect(find.text('Lokasi tidak valid.'), findsOneWidget);
  });

  testWidgets('formulir mengubah nama kolam yang dipilih', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(5, 'Nama Lama', 'Area lama', true),
    ]);
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('pond-edit-5')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pond-name-field')), 'Nama Baru');
    await tester.tap(find.byKey(const Key('pond-save')));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(repository.ponds.single.name, 'Nama Baru');
    expect(find.text('Kolam berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('ubah status aktif memakai pembaruan pond tanpa control mode', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(3, 'Kolam Aktif', 'Area utara', true),
    ]);
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('pond-toggle-3')));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(repository.ponds.single.isActive, isFalse);
  });

  testWidgets('tombol simpan mencegah pengiriman ganda', (tester) async {
    final repository = _FakeAdminPondRepository([])
      ..createGate = Completer<void>();
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('admin-pond-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pond-name-field')), 'Kolam Baru');
    await tester.enterText(find.byKey(const Key('pond-location-field')), 'Area timur');
    await tester.tap(find.byKey(const Key('pond-save')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pond-save')));
    await tester.pump();
    expect(repository.createCalls, 1);
    repository.createGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('hapus memakai dialog konfirmasi dan menampilkan galat ramah', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(4, 'Kolam Terkait', 'Area barat', true),
    ])..deleteError = const ValidationException(
        'Data yang dikirim tidak valid.',
        errors: {
          'pond': [
            'Kolam tidak dapat dihapus karena masih memiliki perangkat atau data pembacaan. Nonaktifkan kolam ini sebagai gantinya.',
          ],
        },
      );
    await pumpPonds(tester, repository);
    await tester.tap(find.byKey(const Key('pond-delete-4')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus kolam?'), findsOneWidget);
    expect(repository.deleteCalls, 0);
    await tester.tap(find.byKey(const Key('pond-delete-confirm')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(
      find.text(
        'Kolam tidak dapat dihapus karena masih memiliki perangkat atau data pembacaan. Nonaktifkan kolam ini sebagai gantinya.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('layar kolam tidak overflow pada 360 px dan skala teks 1,3', (tester) async {
    final repository = _FakeAdminPondRepository([
      _pond(1, 'Kolam dengan Nama Panjang untuk Uji Tata Letak', 'Lokasi sisi timur', true),
    ]);
    await pumpPonds(tester, repository, textScale: 1.3, themeMode: ThemeMode.dark);

    expect(find.textContaining('Kolam dengan Nama Panjang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
