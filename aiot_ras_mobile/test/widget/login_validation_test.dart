import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/core/screens/main_nav_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _LoginFakeAuthRepo implements AuthRepository {
  _LoginFakeAuthRepo({this.errorToThrow});

  final Object? errorToThrow;

  @override
  Future<({String token, UserModel user})> login(
    String email,
    String password,
  ) async {
    if (errorToThrow != null) throw errorToThrow!;
    return (
      token: 'valid-token',
      user: const UserModel(
        id: 2,
        name: 'Petugas RAS',
        email: 'petugas@ras.local',
        role: 'petugas',
        isActive: true,
      ),
    );
  }

  @override
  Future<({String token, UserModel user})> loginWithGoogle(String idToken) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> me() async => null;
}

Widget _buildWrapper({AuthRepository? authRepo}) {
  return ProviderScope(
    overrides: [
      if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
      pondRepositoryProvider.overrideWithValue(MockPondRepository()),
      readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
      alertRepositoryProvider.overrideWithValue(MockAlertRepository()),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
    home: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: const LoginScreen(),
    ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Widget Tests: Validasi Form Login', () {
    testWidgets('menampilkan galat saat email dan password dikosongkan', (tester) async {
      await tester.pumpWidget(_buildWrapper());

      // Kosongkan field default
      final emailField = find.byKey(const Key('email_field'));
      final passwordField = find.byKey(const Key('password_field'));
      final loginButton = find.byKey(const Key('login_button'));

      await tester.enterText(emailField, '');
      await tester.enterText(passwordField, '');
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.emailRequired), findsOneWidget);
      expect(find.text(AppStrings.passwordRequired), findsOneWidget);
    });

    testWidgets('menampilkan galat format email tidak valid', (tester) async {
      await tester.pumpWidget(_buildWrapper());

      final emailField = find.byKey(const Key('email_field'));
      final passwordField = find.byKey(const Key('password_field'));
      final loginButton = find.byKey(const Key('login_button'));

      await tester.enterText(emailField, 'email-salah-format');
      await tester.enterText(passwordField, 'password123');
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.emailInvalid), findsOneWidget);
      expect(find.text(AppStrings.passwordRequired), findsNothing);
    });

    testWidgets('menampilkan galat kata sandi kurang dari 6 karakter', (tester) async {
      await tester.pumpWidget(_buildWrapper());

      final emailField = find.byKey(const Key('email_field'));
      final passwordField = find.byKey(const Key('password_field'));
      final loginButton = find.byKey(const Key('login_button'));

      await tester.enterText(emailField, 'petugas@ras.local');
      await tester.enterText(passwordField, '12345');
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.passwordMinLength), findsOneWidget);
    });

    testWidgets('validasi email baru muncul setelah kolom disentuh', (tester) async {
      await tester.pumpWidget(_buildWrapper());

      expect(find.text(AppStrings.emailRequired), findsNothing);
      final emailField = find.byKey(const Key('email_field'));
      await tester.tap(emailField);
      await tester.enterText(emailField, 'alamat-salah');
      await tester.tap(find.byKey(const Key('password_field')));
      await tester.pump();

      expect(find.text(AppStrings.emailInvalid), findsOneWidget);
      expect(find.byKey(const Key('email-error-icon')), findsOneWidget);
    });

    testWidgets('login gagal 422 menampilkan errors per kolom', (tester) async {
      final repo = _LoginFakeAuthRepo(
        errorToThrow: const ValidationException(
          'Data yang dikirim tidak valid.',
          errors: {
            'email': ['Email tidak ditemukan pada sistem.'],
            'password': ['Kata sandi tidak sesuai ketentuan.'],
          },
        ),
      );
      await tester.pumpWidget(_buildWrapper(authRepo: repo));

      await tester.tap(find.byKey(const Key('login_button')));
      await tester.pumpAndSettle();

      expect(find.text('Email tidak ditemukan pada sistem.'), findsOneWidget);
      expect(find.text('Kata sandi tidak sesuai ketentuan.'), findsOneWidget);
    });

    testWidgets('login gagal 401 menampilkan pesan ramah "Email atau kata sandi salah."', (tester) async {
      final repo = _LoginFakeAuthRepo(
        errorToThrow: const UnauthorizedException('Email atau kata sandi salah.'),
      );
      await tester.pumpWidget(_buildWrapper(authRepo: repo));

      await tester.tap(find.byKey(const Key('login_button')));
      await tester.pumpAndSettle();

      expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    });

    testWidgets('login sukses mengarahkan ke MainNavScreen', (tester) async {
      final repo = _LoginFakeAuthRepo();
      await tester.pumpWidget(_buildWrapper(authRepo: repo));

      await tester.tap(find.byKey(const Key('login_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MainNavScreen), findsOneWidget);
      expect(find.byType(FadeTransition), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}
