import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_user_model.dart';
import 'package:aiot_ras_mobile/features/admin/data/admin_user_repository.dart';
import 'package:aiot_ras_mobile/features/admin/providers/admin_user_providers.dart';
import 'package:aiot_ras_mobile/features/admin/screens/admin_users_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/shared/widgets/role_chip.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _RoleAuthNotifier extends AuthNotifier {
  _RoleAuthNotifier(this.role, {this.userId = 1});

  final String role;
  final int userId;

  @override
  AuthState build() => AuthState(
    user: UserModel(
      id: userId,
      name: 'Admin Uji',
      email: 'admin@ras.local',
      role: role,
      isActive: true,
    ),
  );
}

class _FakeAdminUserRepository implements AdminUserRepository {
  _FakeAdminUserRepository(this.users);

  List<AdminUser> users;
  Object? createError;
  Object? updateError;
  Object? deleteError;
  int listCalls = 0;
  int failListCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  String? receivedPassword;

  @override
  Future<List<AdminUser>> listUsers() async {
    listCalls++;
    if (failListCalls > 0) {
      failListCalls--;
      throw const ServerException();
    }
    return List<AdminUser>.of(users);
  }

  @override
  Future<AdminUser> createUser({
    required String name,
    required String email,
    required String password,
    required String role,
    required bool isActive,
  }) async {
    createCalls++;
    receivedPassword = password;
    if (createError case final error?) throw error;
    final created = AdminUser(
      id: users.fold<int>(0, (maxId, user) => user.id > maxId ? user.id : maxId) + 1,
      name: name,
      email: email,
      role: role,
      isActive: isActive,
    );
    users = [...users, created];
    return created;
  }

  @override
  Future<AdminUser> updateUser({
    required int id,
    required String name,
    required String email,
    String? password,
    required String role,
    required bool isActive,
  }) async {
    updateCalls++;
    receivedPassword = password;
    if (updateError case final error?) throw error;
    final existing = users.singleWhere((user) => user.id == id);
    final updated = existing.copyWith(
      name: name,
      email: email,
      role: role,
      isActive: isActive,
    );
    users = users.map((user) => user.id == id ? updated : user).toList();
    return updated;
  }

  @override
  Future<AdminUser> setActive(AdminUser user, bool isActive) => updateUser(
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    isActive: isActive,
  );

  @override
  Future<void> deleteUser(int id) async {
    deleteCalls++;
    if (deleteError case final error?) throw error;
    users = users.where((user) => user.id != id).toList();
  }
}

AdminUser _user(
  int id, {
  String name = 'Pengguna Uji',
  String email = 'uji@ras.local',
  String role = 'petugas',
  bool active = true,
  bool googleLinked = false,
  DateTime? lastLoginAt,
  String? lastLoginMethod,
}) => AdminUser(
  id: id,
  name: name,
  email: email,
  role: role,
  isActive: active,
  googleLinked: googleLinked,
  lastLoginAt: lastLoginAt,
  lastLoginMethod: lastLoginMethod,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  Future<ProviderContainer> pumpUsers(
    WidgetTester tester,
    _FakeAdminUserRepository repository, {
    String role = 'admin',
    int currentUserId = 1,
    double textScale = 1,
    Size size = const Size(360, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(
          () => _RoleAuthNotifier(role, userId: currentUserId),
        ),
        adminUserRepositoryProvider.overrideWithValue(repository),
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
            child: const AdminUsersScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('daftar pengguna menampilkan peran dan status', (tester) async {
    await pumpUsers(
      tester,
      _FakeAdminUserRepository([
        _user(1, name: 'Admin Utama', role: 'admin'),
        _user(2, name: 'Petugas Utara', email: 'utara@ras.local'),
      ]),
    );

    expect(find.byKey(const Key('admin-user-1')), findsOneWidget);
    expect(find.text('Admin Utama'), findsOneWidget);
    expect(find.text('Petugas Utara'), findsOneWidget);
    expect(find.byType(RoleChip), findsNWidgets(2));
    for (final id in [1, 2]) {
      final statusBadge = find.byKey(Key('admin-user-status-$id'));
      expect(statusBadge, findsOneWidget);
      expect(
        find.descendant(of: statusBadge, matching: find.text('Aktif')),
        findsOneWidget,
      );
    }
  });

  testWidgets('lencana Google dan waktu login terakhir tampil dengan aman', (
    tester,
  ) async {
    await pumpUsers(
      tester,
      _FakeAdminUserRepository([
        _user(
          2,
          name: 'Petugas Google',
          googleLinked: true,
          lastLoginAt: DateTime.utc(2026, 11, 29, 11, 5),
          lastLoginMethod: 'google',
        ),
        _user(3, name: 'Pengguna Baru'),
      ]),
    );

    expect(find.byKey(const Key('admin-user-google-linked-2')), findsOneWidget);
    expect(find.text('Google terhubung'), findsOneWidget);
    expect(find.text('Login terakhir: 29 Nov 2026 18.05 WIB · Google'), findsOneWidget);
    expect(find.text('Belum pernah masuk'), findsOneWidget);
    expect(find.textContaining('google_id'), findsNothing);
  });

  testWidgets('form menjelaskan email yang dipakai untuk Google', (tester) async {
    await pumpUsers(tester, _FakeAdminUserRepository([]));

    await tester.tap(find.byKey(const Key('admin-user-add')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Email ini juga dipakai untuk masuk dengan Google. Pastikan sama dengan akun Gmail pengguna.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('pencarian dan filter peran/status menyaring daftar', (tester) async {
    await pumpUsers(
      tester,
      _FakeAdminUserRepository([
        _user(1, name: 'Admin Utara', role: 'admin'),
        _user(2, name: 'Petugas Utara', email: 'utara@ras.local'),
        _user(
          3,
          name: 'Petugas Selatan',
          email: 'selatan@ras.local',
          active: false,
        ),
      ]),
    );

    await tester.tap(find.byKey(const Key('admin-user-filter-role-admin')));
    await tester.pump();
    expect(find.byKey(const Key('admin-user-1')), findsOneWidget);
    expect(find.byKey(const Key('admin-user-2')), findsNothing);

    await tester.tap(find.byKey(const Key('admin-user-filter-role-all')));
    await tester.pump();
    final inactiveFilter = find.byKey(
      const Key('admin-user-filter-status-inactive'),
    );
    expect(tester.getRect(inactiveFilter).right, lessThanOrEqualTo(360));
    await tester.tap(inactiveFilter);
    await tester.pump();
    expect(find.byKey(const Key('admin-user-3')), findsOneWidget);
    expect(find.byKey(const Key('admin-user-1')), findsNothing);

    await tester.enterText(find.byKey(const Key('admin-user-search')), 'Utara');
    await tester.pump();
    expect(find.byKey(const Key('admin-user-3')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.byKey(const Key('admin-user-3')), findsNothing);
    expect(find.text('Tidak ada pengguna yang sesuai filter.'), findsOneWidget);
  });

  testWidgets('daftar kosong menampilkan arahan', (tester) async {
    await pumpUsers(tester, _FakeAdminUserRepository([]));

    expect(find.byKey(const Key('admin-user-empty')), findsOneWidget);
    expect(find.text('Belum ada pengguna.'), findsOneWidget);
  });

  testWidgets('galat daftar dapat dicoba lagi', (tester) async {
    final repository = _FakeAdminUserRepository([_user(1)])..failListCalls = 1;
    await pumpUsers(tester, repository);

    expect(find.byKey(const Key('admin-user-error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-user-1')), findsOneWidget);
    expect(repository.listCalls, 2);
  });

  testWidgets('form memvalidasi email, sandi wajib, galat 422, dan state aman', (
    tester,
  ) async {
    final repository = _FakeAdminUserRepository([])
      ..createError = const ValidationException(
        'Data pengguna tidak valid: Sandi-Uji-932.',
        errors: {'email': ['Email sudah digunakan.']},
      );
    final container = await pumpUsers(tester, repository);

    await tester.tap(find.byKey(const Key('admin-user-add')));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('admin-user-save'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('admin-user-name-field')), 'Pengguna Baru');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('admin-user-email-field')), 'email-salah');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('admin-user-password-field')), 'Sandi-Uji-932');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Masukkan email yang valid.'), findsOneWidget);
    expect(repository.createCalls, 0);

    await tester.enterText(
      find.byKey(const Key('admin-user-email-field')),
      'baru@ras.local',
    );
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Email sudah digunakan.'), findsOneWidget);
    expect(find.textContaining('Sandi-Uji-932'), findsNothing);
    expect(repository.createCalls, 1);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('admin-user-password-field')),
          )
          .controller!
          .text,
      isEmpty,
    );
    final users = await container.read(adminUserListProvider.future);
    expect(users, isEmpty);
    expect(users.every((user) => !user.toJson().containsKey('password')), isTrue);
    expect(repository.receivedPassword, 'Sandi-Uji-932');
  });

  testWidgets('sandi create hanya dikirim saat simpan dan tidak masuk state', (
    tester,
  ) async {
    final repository = _FakeAdminUserRepository([]);
    final container = await pumpUsers(tester, repository);

    await tester.tap(find.byKey(const Key('admin-user-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('admin-user-name-field')), 'Petugas Baru');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('admin-user-email-field')), 'baru@ras.local');
    await tester.pump();
    await tester.enterText(find.byKey(const Key('admin-user-password-field')), 'Sandi-Uji-932');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('admin-user-save')));
    await tester.tap(find.byKey(const Key('admin-user-save')));
    await tester.pumpAndSettle();

    expect(repository.createCalls, 1);
    expect(repository.receivedPassword, 'Sandi-Uji-932');
    final users = await container.read(adminUserListProvider.future);
    expect(users, hasLength(1));
    expect(users.single.toJson().containsKey('password'), isFalse);
    expect(users.single.toJson().toString(), isNot(contains('Sandi-Uji-932')));
    expect(find.text('Pengguna berhasil ditambahkan.'), findsOneWidget);
  });

  testWidgets('hapus meminta konfirmasi nama pengguna lalu memperbarui daftar', (
    tester,
  ) async {
    final repository = _FakeAdminUserRepository([
      _user(1, role: 'admin'),
      _user(2, name: 'Petugas Timur', email: 'timur@ras.local'),
    ]);
    await pumpUsers(tester, repository);

    await tester.tap(find.byKey(const Key('admin-user-delete-2')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus akun Petugas Timur?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-delete-confirm-2')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(find.byKey(const Key('admin-user-2')), findsNothing);
    expect(find.text('Petugas Timur'), findsNothing);
  });

  testWidgets('admin tidak dapat menghapus atau menonaktifkan akun sendiri', (
    tester,
  ) async {
    await pumpUsers(
      tester,
      _FakeAdminUserRepository([_user(1, role: 'admin')]),
    );

    expect(
      tester.widget<IconButton>(find.byKey(const Key('admin-user-delete-1'))).onPressed,
      isNull,
    );
    expect(
      tester.widget<Switch>(find.byKey(const Key('admin-user-toggle-1'))).onChanged,
      isNull,
    );
    expect(find.text('Akun Anda tidak dapat dihapus, dinonaktifkan, atau diturunkan perannya sendiri.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-user-edit-1')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButtonFormField<String>>(
            find.byKey(const Key('admin-user-role-field')),
          )
          .onChanged,
      isNull,
    );
    expect(find.text('Peran akun Anda tetap Admin.'), findsOneWidget);
  });

  testWidgets('menonaktifkan pengguna meminta konfirmasi dan menampilkan galat server', (
    tester,
  ) async {
    final repository = _FakeAdminUserRepository([
      _user(1, role: 'admin'),
      _user(2, name: 'Petugas Timur', email: 'timur@ras.local'),
    ])..updateError = const ConflictException('Admin terakhir harus tetap aktif.');
    await pumpUsers(tester, repository);

    final toggle = find.byKey(const Key('admin-user-toggle-2'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Nonaktifkan akun Petugas Timur?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-user-deactivate-confirm-2')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(find.text('Admin terakhir harus tetap aktif.'), findsOneWidget);
    expect(
      tester.widget<Switch>(find.byKey(const Key('admin-user-toggle-2'))).value,
      isTrue,
    );
  });

  testWidgets('Petugas ditolak dan layar adaptif pada teks 1,3', (tester) async {
    await pumpUsers(
      tester,
      _FakeAdminUserRepository([_user(1)]),
      role: 'petugas',
    );
    expect(find.text('Anda tidak punya akses'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final adminTesterRepository = _FakeAdminUserRepository([
      _user(1, role: 'admin'),
      _user(2, name: 'Petugas dengan Nama Panjang', email: 'panjang@ras.local'),
    ]);
    await pumpUsers(
      tester,
      adminTesterRepository,
      textScale: 1.3,
      size: const Size(360, 1100),
    );
    expect(tester.takeException(), isNull);
  });
}
