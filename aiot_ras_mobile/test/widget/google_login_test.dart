import 'dart:async';

import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/google_id_token_provider.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGoogleIdTokenProvider implements GoogleIdTokenProvider {
  _FakeGoogleIdTokenProvider({
    required this.isConfigured,
    this.signInResult = 'id-token-fixture',
  });

  @override
  final bool isConfigured;
  final String? signInResult;

  @override
  bool get requiresRenderedButton => false;

  @override
  Stream<String> get idTokenEvents => const Stream<String>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> signIn() async => signInResult;

  @override
  Future<void> signOut() async {}

  @override
  Widget buildPlatformButton() => const SizedBox.shrink();
}

class _GoogleAuthRepository implements AuthRepository {
  _GoogleAuthRepository({this.googleLogin});

  final Future<({String token, UserModel user})> Function(String idToken)?
      googleLogin;

  @override
  Future<({String token, UserModel user})> login(
    String email,
    String password,
  ) async =>
      (token: 'sanctum-test-token', user: _user);

  @override
  Future<({String token, UserModel user})> loginWithGoogle(
    String idToken,
  ) =>
      googleLogin?.call(idToken) ??
      Future.value((token: 'sanctum-test-token', user: _user));

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> me() async => null;
}

const _user = UserModel(
  id: 8,
  name: 'Pengguna Uji',
  email: 'user@example.test',
  role: 'petugas',
  isActive: true,
);

Widget _app({
  required bool googleConfigured,
  String? googleSignInResult = 'id-token-fixture',
  AuthRepository? authRepository,
}) =>
    ProviderScope(
      overrides: [
        googleIdTokenProviderProvider.overrideWithValue(
          _FakeGoogleIdTokenProvider(
            isConfigured: googleConfigured,
            signInResult: googleSignInResult,
          ),
        ),
        if (authRepository != null)
          authRepositoryProvider.overrideWithValue(authRepository),
        pondRepositoryProvider.overrideWithValue(MockPondRepository()),
        readingRepositoryProvider.overrideWithValue(MockReadingRepository()),
        alertRepositoryProvider.overrideWithValue(MockAlertRepository()),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: const LoginScreen()),
    );

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('tombol Google dan pemisah tampil bila client ID tersedia', (
    tester,
  ) async {
    await tester.pumpWidget(_app(googleConfigured: true));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('google_login_button')), findsOneWidget);
    expect(find.text('atau'), findsOneWidget);
  });

  testWidgets('tombol Google disembunyikan bila client ID kosong', (
    tester,
  ) async {
    await tester.pumpWidget(_app(googleConfigured: false));

    expect(find.byKey(const Key('google_login_button')), findsNothing);
    expect(find.text('atau'), findsNothing);
    expect(find.byKey(const Key('login_button')), findsOneWidget);
  });

  testWidgets('401 Google menampilkan pesan akun tidak diizinkan', (
    tester,
  ) async {
    final repository = _GoogleAuthRepository(
      googleLogin: (_) async => throw const UnauthorizedException(
        AppStrings.googleAccountNotAllowed,
      ),
    );
    await tester.pumpWidget(
      _app(googleConfigured: true, authRepository: repository),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.googleAccountNotAllowed), findsOneWidget);
  });

  testWidgets('pembatalan pemilihan akun tidak menampilkan galat', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(googleConfigured: true, googleSignInResult: null),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.googleLoginError), findsNothing);
    expect(find.text(AppStrings.googleAccountNotAllowed), findsNothing);
  });

  testWidgets('tombol Google nonaktif dan menampilkan loading saat API menunggu', (
    tester,
  ) async {
    final response = Completer<({String token, UserModel user})>();
    final repository = _GoogleAuthRepository(
      googleLogin: (_) => response.future,
    );
    await tester.pumpWidget(
      _app(googleConfigured: true, authRepository: repository),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('google_login_button')));
    await tester.pump();

    final googleButton = tester.widget<OutlinedButton>(
      find.descendant(
        of: find.byKey(const Key('google_login_button')),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(googleButton.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    response.completeError(
      const UnauthorizedException(AppStrings.googleAccountNotAllowed),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.googleAccountNotAllowed), findsOneWidget);
  });
}
