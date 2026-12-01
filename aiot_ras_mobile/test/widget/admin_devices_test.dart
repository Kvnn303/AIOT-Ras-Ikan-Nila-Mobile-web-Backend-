import 'dart:async';

import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_device_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_device_repository.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_device_providers.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_pond_providers.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_devices_screen.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_menu_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/pond/data/pond_model.dart';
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

class _FakeAdminDeviceRepository implements AdminDeviceRepository {
  _FakeAdminDeviceRepository(this.devices);

  List<AdminDevice> devices;
  Object? createError;
  Object? deleteError;
  Object? updateError;
  Completer<void>? updateGate;
  int listCalls = 0;
  int failListCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  int rotateCalls = 0;
  String? createKey = 'fixture-create-key';
  String rotateKeyValue = 'fixture-rotated-key';

  @override
  Future<List<AdminDevice>> listDevices() async {
    listCalls++;
    if (failListCalls > 0) {
      failListCalls--;
      throw const ServerException();
    }
    return devices;
  }

  @override
  Future<CreatedAdminDevice> createDevice({
    required int pondId,
    required String name,
    required bool isActive,
  }) async {
    createCalls++;
    if (createError case final error?) throw error;
    final device = _device(
      createCalls + 1,
      pondId: pondId,
      name: name,
      active: isActive,
    );
    devices = [...devices, device];
    return CreatedAdminDevice(device: device, plainApiKey: createKey);
  }

  @override
  Future<AdminDevice> updateDevice({
    required int id,
    required int pondId,
    required String name,
    required bool isActive,
  }) async {
    updateCalls++;
    await updateGate?.future;
    if (updateError case final error?) throw error;
    final updated = _device(id, pondId: pondId, name: name, active: isActive);
    devices = devices.map((item) => item.id == id ? updated : item).toList();
    return updated;
  }

  @override
  Future<AdminDevice> setActive(AdminDevice device, bool isActive) =>
      updateDevice(
        id: device.id,
        pondId: device.pondId,
        name: device.name,
        isActive: isActive,
      );

  @override
  Future<void> deleteDevice(int id) async {
    deleteCalls++;
    if (deleteError case final error?) throw error;
    devices = devices.where((item) => item.id != id).toList();
  }

  @override
  Future<String> rotateKey(int id) async {
    rotateCalls++;
    return rotateKeyValue;
  }
}

AdminDevice _device(
  int id, {
  int pondId = 4,
  String name = 'Sensor A',
  bool active = true,
  bool online = true,
}) => AdminDevice(
  id: id,
  pondId: pondId,
  name: name,
  isActive: active,
  isOnline: online,
  lastSeenAt: '2026-11-28T00:00:00Z',
);

const _ponds = <PondModel>[
  PondModel(
    id: 4,
    name: 'Kolam Utara',
    location: 'Utara',
    isActive: true,
    activeAlertsCount: 0,
    deviceOffline: false,
  ),
  PondModel(
    id: 5,
    name: 'Kolam Selatan',
    location: 'Selatan',
    isActive: true,
    activeAlertsCount: 0,
    deviceOffline: false,
  ),
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<ProviderContainer> pumpDevices(
    WidgetTester tester,
    _FakeAdminDeviceRepository repository, {
    String role = 'admin',
  }) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(() => _RoleAuthNotifier(role)),
        adminDeviceRepositoryProvider.overrideWithValue(repository),
        adminPondListProvider.overrideWith((ref) async => _ponds),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const AdminDevicesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('daftar menampilkan perangkat, kolam, status, dan waktu WIB', (
    tester,
  ) async {
    await pumpDevices(tester, _FakeAdminDeviceRepository([_device(1)]));

    expect(find.text('Sensor A'), findsOneWidget);
    expect(find.text('Kolam Utara'), findsOneWidget);
    expect(find.byKey(const Key('device-status-1')), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.textContaining('07:00 WIB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pencarian perangkat menerapkan debounce 300 ms', (tester) async {
    await pumpDevices(
      tester,
      _FakeAdminDeviceRepository([
        _device(1, name: 'Sensor Utara'),
        _device(2, pondId: 5, name: 'Sensor Selatan'),
      ]),
    );
    await tester.enterText(find.byKey(const Key('admin-device-search')), 'Utara');
    await tester.pump();

    expect(find.text('Sensor Selatan'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Sensor Utara'), findsOneWidget);
    expect(find.text('Sensor Selatan'), findsNothing);
  });

  testWidgets('daftar kosong menampilkan arahan yang jelas', (tester) async {
    await pumpDevices(tester, _FakeAdminDeviceRepository([]));

    expect(find.byKey(const Key('admin-device-empty')), findsOneWidget);
    expect(find.text('Belum ada perangkat.'), findsOneWidget);
  });

  testWidgets('galat memuat dapat dicoba lagi', (tester) async {
    final repository = _FakeAdminDeviceRepository([_device(1)])
      ..failListCalls = 1;
    await pumpDevices(tester, repository);

    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('admin-device-error')), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-device-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Sensor A'), findsOneWidget);
    expect(repository.listCalls, 2);
  });

  testWidgets('form memvalidasi kolom dan menampilkan galat 422 per kolom', (
    tester,
  ) async {
    final repository = _FakeAdminDeviceRepository([])
      ..createError = const ValidationException(
        'Data yang dikirim tidak valid.',
        errors: {'name': ['Nama perangkat sudah digunakan.']},
      );
    await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('admin-device-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    expect(find.text('Nama perangkat wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih kolam.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('device-name-field')), 'Sensor Baru');
    await tester.tap(find.byKey(const Key('device-pond-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kolam Utara').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();

    expect(find.text('Nama perangkat sudah digunakan.'), findsOneWidget);
    expect(repository.createCalls, 1);
  });

  testWidgets('hapus perlu konfirmasi dan menampilkan pesan 409 dari server', (
    tester,
  ) async {
    final repository = _FakeAdminDeviceRepository([_device(1)])
      ..deleteError = const ConflictException('Perangkat masih digunakan.');
    await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('device-delete-1')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus perangkat "Sensor A"?'), findsOneWidget);
    expect(repository.deleteCalls, 0);
    await tester.tap(find.byKey(const Key('device-delete-confirm')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Perangkat masih digunakan.'), findsOneWidget);
    expect(repository.deleteCalls, 1);
  });

  testWidgets('penolakan hapus 422 menampilkan pesan server', (tester) async {
    final repository = _FakeAdminDeviceRepository([_device(1)])
      ..deleteError = const ValidationException(
        'Perangkat masih memiliki data terkait.',
        errors: {'device': ['Tidak dapat dihapus.']},
        serverMessage: 'Perangkat masih memiliki data terkait.',
      );
    await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('device-delete-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-delete-confirm')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Perangkat masih memiliki data terkait.'), findsOneWidget);
  });

  testWidgets('saklar memperbarui status perangkat', (tester) async {
    final repository = _FakeAdminDeviceRepository([_device(1)]);
    await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('device-toggle-1')));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(repository.devices.single.isActive, isFalse);
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('device-toggle-1'))).value,
      isFalse,
    );
  });

  testWidgets('saklar perangkat kembali bila server menolak', (tester) async {
    final repository = _FakeAdminDeviceRepository([_device(1)])
      ..updateError = const ConflictException('Status perangkat ditolak.')
      ..updateGate = Completer<void>();
    await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('device-toggle-1')));
    await tester.pump();
    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('device-toggle-1'))).value,
      isFalse,
    );
    repository.updateGate!.complete();
    await tester.pumpAndSettle();

    expect(
      tester.widget<SwitchListTile>(find.byKey(const Key('device-toggle-1'))).value,
      isTrue,
    );
    expect(find.text('Status perangkat ditolak.'), findsOneWidget);
  });

  testWidgets('kunci create dan rotasi tampil sekali lalu hilang dari UI dan state', (
    tester,
  ) async {
    final repository = _FakeAdminDeviceRepository([]);
    final container = await pumpDevices(tester, repository);

    await tester.tap(find.byKey(const Key('admin-device-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('device-name-field')), 'Sensor Baru');
    await tester.pump();
    await tester.tap(find.byKey(const Key('device-pond-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kolam Utara').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();

    expect(find.text('fixture-create-key'), findsOneWidget);
    await tester.tap(find.byKey(const Key('device-key-close')));
    await tester.pumpAndSettle();
    expect(find.text('fixture-create-key'), findsNothing);
    expect(
      container.read(adminDeviceListProvider).value!.map((device) => device.name),
      isNot(contains('fixture-create-key')),
    );

    final createdDeviceId = repository.devices.single.id;
    final rotateButton = find.byKey(Key('device-rotate-$createdDeviceId'));
    expect(rotateButton, findsOneWidget);
    await tester.ensureVisible(rotateButton);
    await tester.tap(rotateButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-rotate-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('fixture-rotated-key'), findsOneWidget);
    await tester.tap(find.byKey(const Key('device-key-close')));
    await tester.pumpAndSettle();
    expect(find.text('fixture-rotated-key'), findsNothing);
    expect(repository.rotateCalls, 1);
    expect(
      container.read(adminDeviceListProvider).value!.map((device) => device.name),
      isNot(contains('fixture-rotated-key')),
    );
  });

  testWidgets('Petugas ditolak dari layar Kelola Perangkat', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(() => _RoleAuthNotifier('petugas'))],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AdminDevicesScreen(),
        ),
      ),
    );

    expect(find.text('Anda tidak punya akses'), findsOneWidget);
    expect(find.byKey(const Key('admin-device-add')), findsNothing);
  });

  testWidgets('menu admin membuka layar Perangkat', (tester) async {
    final repository = _FakeAdminDeviceRepository([]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _RoleAuthNotifier('admin')),
          adminDeviceRepositoryProvider.overrideWithValue(repository),
          adminPondListProvider.overrideWith((ref) async => _ponds),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AdminMenuScreen(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('admin-menu-devices')));
    await tester.pumpAndSettle();

    expect(find.text('Kelola Perangkat'), findsOneWidget);
    expect(find.text('Belum ada perangkat.'), findsOneWidget);
  });
}
