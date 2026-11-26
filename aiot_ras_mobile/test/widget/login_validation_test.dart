import 'package:aiot_ras_mobile/core/constants/app_strings.dart';
import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildWrapper() {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const LoginScreen(),
    ),
  );
}

void main() {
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
  });
}
