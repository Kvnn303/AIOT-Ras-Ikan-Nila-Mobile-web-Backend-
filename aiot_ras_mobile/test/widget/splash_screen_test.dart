import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/core/errors/app_exception.dart';
import 'package:aiot_ras_mobile/core/mock/mock_repositories.dart';
import 'package:aiot_ras_mobile/core/network/api_client.dart';
import 'package:aiot_ras_mobile/core/providers/app_providers.dart';
import 'package:aiot_ras_mobile/core/screens/main_nav_screen.dart';
import 'package:aiot_ras_mobile/features/auth/data/auth_repository.dart';
import 'package:aiot_ras_mobile/features/auth/data/user_model.dart';
import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/features/splash/screens/splash_screen.dart';
import 'package:aiot_ras_mobile/shared/widgets/app_logo.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo({this.user, this.shouldThrow401 = false, this.shouldThrowNetwork = false});
  final UserModel? user;
  final bool shouldThrow401;
  final bool shouldThrowNetwork;

  @override
  Future<({String token, UserModel user})> login(String email, String password) async {
    return (token: 'token', user: user ?? const UserModel(id: 1, name: 'Petugas', email: 'p@ras.local', role: 'petugas', isActive: true));
  }

  @override
  Future<({String token, UserModel user})> loginWithGoogle(String idToken) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> me() async {
    if (shouldThrow401) {
      throw const UnauthorizedException();
    }
    if (shouldThrowNetwork) {
      throw const NetworkException();
    }
    return user;
  }
}

Widget _buildSplashApp({
  required AuthRepository authRepo,
  String? initialToken,
  ThemeMode themeMode = ThemeMode.light,
  bool disableAnimations = false,
  Duration minimumDisplayDuration = const Duration(seconds: 1),
  Duration animationDuration = const Duration(milliseconds: 400),
  Duration transitionDuration = const Duration(milliseconds: 200),
}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      alertRepositoryProvider.overrideWithValue(MockAlertRepository()),
      pondRepositoryProvider.overrideWithValue(MockPondRepository()),
      apiClientProvider.overrideWith((ref) => _FakeApiClient(token: initialToken)),
    ],
    child: Consumer(
      builder: (context, ref, _) {
        return MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: SplashScreen(
              minimumDisplayDuration: minimumDisplayDuration,
              animationDuration: animationDuration,
              transitionDuration: transitionDuration,
            ),
          ),
        );
      },
    ),
  );
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient({this.token});
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String t) async => token = t;

  @override
  Future<void> clearToken({bool keepGuard = false}) async => token = null;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Widget Tests: Splash Screen (DESIGN.md 6.11)', () {
    testWidgets('splash selesai dengan durasi animasi yang di-override', (
      tester,
    ) async {
      await tester.pumpWidget(
        _buildSplashApp(
          authRepo: _FakeAuthRepo(),
          disableAnimations: true,
          minimumDisplayDuration: Duration.zero,
          animationDuration: Duration.zero,
          transitionDuration: Duration.zero,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('menampilkan logo, judul, keterangan sesi, dan progress indicator tipis', (tester) async {
      final fakeRepo = _FakeAuthRepo(user: const UserModel(id: 1, name: 'Petugas', email: 'p@ras.local', role: 'petugas', isActive: true));
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, initialToken: 'valid-token'));

      expect(find.byType(AppLogo), findsOneWidget);
      expect(find.text(AppStrings.splashAppName), findsOneWidget);
      expect(find.text(AppStrings.checkingSession), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      // Masih di splash screen sebelum 1 detik
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 600));
      // MainNavScreen memuat LivePulseDot berulang; cukup tuntaskan transisi.
      await tester.pump(const Duration(milliseconds: 250));
      // Setelah 1,0 detik dan sesi valid -> navigasi ke MainNavScreen
      expect(find.byType(MainNavScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('warna teks kontras selaras token di mode terang (putih penuh & putih 85%)', (tester) async {
      final fakeRepo = _FakeAuthRepo();
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, themeMode: ThemeMode.light));

      final titleWidget = tester.widget<Text>(find.text(AppStrings.splashAppName));
      expect(titleWidget.style?.color, const Color(0xFFFFFFFF));

      final descWidget = tester.widget<Text>(find.text(AppStrings.checkingSession));
      expect(descWidget.style?.color, const Color(0xD9FFFFFF));

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    testWidgets('warna teks kontras selaras token di mode gelap (#06282C penuh & #06282C 85%)', (tester) async {
      final fakeRepo = _FakeAuthRepo();
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, themeMode: ThemeMode.dark));

      final titleWidget = tester.widget<Text>(find.text(AppStrings.splashAppName));
      expect(titleWidget.style?.color, const Color(0xFF06282C));

      final descWidget = tester.widget<Text>(find.text(AppStrings.checkingSession));
      expect(descWidget.style?.color, const Color(0xD906282C));

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    testWidgets('rute jika belum login -> Masuk (LoginScreen)', (tester) async {
      final fakeRepo = _FakeAuthRepo(user: null);
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, initialToken: null));

      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('rute jika token 401 / kedaluwarsa -> Masuk dengan pesan "Sesi berakhir, silakan masuk lagi"', (tester) async {
      final fakeRepo = _FakeAuthRepo(shouldThrow401: true);
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, initialToken: 'expired-token'));

      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(AppStrings.sessionExpiredSplash), findsOneWidget);
    });

    testWidgets('rute jika server tidak terjangkau -> Masuk dengan pesan server tidak terjangkau', (tester) async {
      final fakeRepo = _FakeAuthRepo(shouldThrowNetwork: true);
      await tester.pumpWidget(_buildSplashApp(authRepo: fakeRepo, initialToken: 'valid-token'));

      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(AppStrings.serverUnreachableSplash), findsOneWidget);
    });
  });
}
