import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/widgets/loading_button.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/core/constants/sensor_constants.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_threshold_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_threshold_repository.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_threshold_providers.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_menu_screen.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_thresholds_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

class _FakeAdminThresholdRepository implements AdminThresholdRepository {
  _FakeAdminThresholdRepository(this.thresholds);

  List<AdminThreshold> thresholds;
  Object? updateError;
  int listCalls = 0;
  int failListCalls = 0;
  int updateCalls = 0;
  int createCalls = 0;

  @override
  Future<List<AdminThreshold>> listThresholds() async {
    listCalls++;
    if (failListCalls > 0) {
      failListCalls--;
      throw const ServerException();
    }
    return thresholds;
  }

  @override
  Future<AdminThreshold> updateThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  }) async {
    updateCalls++;
    if (updateError case final error?) throw error;
    final existing = thresholds.singleWhere((item) => item.parameter == parameter);
    final updated = existing.copyWith(
      normalMin: normalMin,
      normalMax: normalMax,
      dangerMin: dangerMin,
      dangerMax: dangerMax,
    );
    thresholds = thresholds
        .map((item) => item.parameter == parameter ? updated : item)
        .toList();
    return updated;
  }

  @override
  Future<AdminThreshold> createThreshold({
    required String parameter,
    required double? normalMin,
    required double? normalMax,
    required double? dangerMin,
    required double? dangerMax,
  }) async {
    createCalls++;
    final created = AdminThreshold(
      id: thresholds.length + 1,
      parameter: parameter,
      label: SensorConstants.findByKey(parameter)!.label,
      unit: SensorConstants.findByKey(parameter)!.unit,
      decimals: SensorConstants.findByKey(parameter)!.decimalPlaces,
      normalMin: normalMin,
      normalMax: normalMax,
      dangerMin: dangerMin,
      dangerMax: dangerMax,
    );
    thresholds = [...thresholds, created];
    return created;
  }
}

// Angka ini hanya fixture test, bukan nilai awal aplikasi.
List<AdminThreshold> _thresholdFixtures() => [
  for (var index = 0; index < SensorConstants.parameters.length; index++)
    AdminThreshold(
      id: index + 1,
      parameter: SensorConstants.parameters[index].key,
      label: SensorConstants.parameters[index].label,
      unit: SensorConstants.parameters[index].unit,
      decimals: SensorConstants.parameters[index].decimalPlaces,
      normalMin: 6,
      normalMax: 8,
      dangerMin: 5,
      dangerMax: 9,
    ),
];

void main() {
  Future<ProviderContainer> pumpThresholds(
    WidgetTester tester,
    _FakeAdminThresholdRepository repository, {
    String role = 'admin',
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(() => _RoleAuthNotifier(role)),
        adminThresholdRepositoryProvider.overrideWithValue(repository),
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
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: const AdminThresholdsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('menampilkan enam parameter dan cakupan global', (tester) async {
    await pumpThresholds(tester, _FakeAdminThresholdRepository(_thresholdFixtures()));

    expect(find.text('Berlaku untuk semua kolam'), findsOneWidget);
    for (final parameter in SensorConstants.parameters) {
      final card = find.byKey(Key('admin-threshold-card-${parameter.key}'));
      await tester.scrollUntilVisible(
        card,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(card, findsOneWidget);
    }
    expect(find.byType(AdminThresholdsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pencarian ambang memakai debounce 300 ms', (tester) async {
    await pumpThresholds(tester, _FakeAdminThresholdRepository(_thresholdFixtures()));
    final search = find.byKey(const Key('admin-threshold-search'));
    await tester.enterText(search, 'amonia');
    await tester.pump();

    expect(find.byKey(const Key('admin-threshold-card-ph')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('admin-threshold-card-ammonia')), findsOneWidget);
    expect(find.byKey(const Key('admin-threshold-card-ph')), findsNothing);
  });

  testWidgets('galat memuat tampil dan tombol Coba lagi memuat ulang', (
    tester,
  ) async {
    final repository = _FakeAdminThresholdRepository(_thresholdFixtures())
      ..failListCalls = 1;
    await pumpThresholds(tester, repository);

    expect(find.byKey(const Key('admin-threshold-error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-threshold-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-threshold-card-ph')), findsOneWidget);
    expect(repository.listCalls, 2);
  });

  testWidgets('form memvalidasi urutan lokal dan galat 422 per field', (
    tester,
  ) async {
    final repository = _FakeAdminThresholdRepository(_thresholdFixtures())
      ..updateError = const ValidationException(
        'Nilai ambang tidak valid.',
        errors: {'normal_min': ['Batas normal bawah ditolak server.']},
      );
    await pumpThresholds(tester, repository);

    await tester.tap(find.byKey(const Key('admin-threshold-edit-ph')));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('threshold-save-ph'));
    expect(tester.widget<LoadingButton>(save).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('threshold-normal-min-ph')), '9,5');
    await tester.enterText(find.byKey(const Key('threshold-normal-max-ph')), '8,5');
    expect(tester.widget<LoadingButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('threshold-confirm-save')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Batas normal bawah harus kurang dari batas normal atas.'), findsOneWidget);
    expect(repository.updateCalls, 0);

    await tester.enterText(find.byKey(const Key('threshold-normal-min-ph')), '6,5');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('berlaku untuk semua kolam'), findsOneWidget);
    await tester.tap(find.byKey(const Key('threshold-confirm-save')));
    await tester.pumpAndSettle();

    expect(find.text('Batas normal bawah ditolak server.'), findsOneWidget);
    expect(repository.updateCalls, 1);
  });

  testWidgets('simpan perubahan meminta konfirmasi cakupan global', (
    tester,
  ) async {
    final repository = _FakeAdminThresholdRepository(_thresholdFixtures());
    await pumpThresholds(tester, repository);

    await tester.tap(find.byKey(const Key('admin-threshold-edit-ph')));
    await tester.pumpAndSettle();
    final normalMin = find.byKey(const Key('threshold-normal-min-ph'));
    final normalMax = find.byKey(const Key('threshold-normal-max-ph'));
    final save = find.byKey(const Key('threshold-save-ph'));
    await tester.ensureVisible(normalMin);
    await tester.enterText(normalMin, '6,5');
    await tester.pump();
    await tester.ensureVisible(normalMax);
    await tester.enterText(normalMax, '8,5');
    await tester.pump();
    await tester.ensureVisible(save);
    expect(tester.widget<LoadingButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.textContaining('harus'), findsNothing);
    final confirmButton = find.byKey(const Key('threshold-confirm-save'));
    expect(confirmButton, findsOneWidget);
    expect(tester.widget<FilledButton>(confirmButton).onPressed, isNotNull);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('berlaku untuk semua kolam'), findsOneWidget);
    expect(repository.updateCalls, 0);
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(repository.thresholds.first.normalMin, 6.5);
    expect(repository.thresholds.first.normalMax, 8.5);
    expect(confirmButton, findsNothing);
    expect(find.byKey(const Key('threshold-save-ph')), findsNothing);
    expect(find.text('Ambang batas berhasil diperbarui.'), findsOneWidget);
  });

  testWidgets('layar tidak overflow pada 360 px dan skala teks 1,3', (
    tester,
  ) async {
    await pumpThresholds(
      tester,
      _FakeAdminThresholdRepository(_thresholdFixtures()),
      textScale: 1.3,
    );
    await tester.ensureVisible(find.byKey(const Key('admin-threshold-edit-ph')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Petugas ditolak dari layar Ambang Batas', (tester) async {
    await pumpThresholds(
      tester,
      _FakeAdminThresholdRepository(_thresholdFixtures()),
      role: 'petugas',
    );

    expect(find.text('Anda tidak punya akses'), findsOneWidget);
    expect(find.byKey(const Key('admin-threshold-edit-ph')), findsNothing);
  });

  testWidgets('menu admin membuka Ambang Batas', (tester) async {
    final repository = _FakeAdminThresholdRepository(_thresholdFixtures());
    tester.view.physicalSize = const Size(360, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(() => _RoleAuthNotifier('admin')),
        adminThresholdRepositoryProvider.overrideWithValue(repository),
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
          home: const AdminMenuScreen(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('admin-menu-thresholds')));
    await tester.pumpAndSettle();

    expect(find.text('Berlaku untuk semua kolam'), findsOneWidget);
  });
}
