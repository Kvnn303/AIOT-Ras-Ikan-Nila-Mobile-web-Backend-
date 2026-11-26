import 'package:aiot_ras_mobile/features/auth/screens/login_screen.dart';
import 'package:aiot_ras_mobile/shared/widgets/app_logo.dart';
import 'package:aiot_ras_mobile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('Widget Tests: AppLogo', () {
    testWidgets('menampilkan Image dengan semanticLabel dan wadah 3:2', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const AppLogo(size: AppLogoSize.large)));

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.semanticLabel, AppLogo.semanticLabel);
      expect(image.fit, BoxFit.contain);

      final container = tester.widget<Container>(
        find.byKey(const Key('app-logo')),
      );
      final decoration = container.decoration! as BoxDecoration;
      final tokens = tester.element(find.byKey(const Key('app-logo'))).tokens;
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AppTheme.radiusTile),
      );
      expect((decoration.border! as Border).top.color, tokens.border);

      final size = tester.getSize(find.byKey(const Key('app-logo')));
      expect(size.width / size.height, closeTo(3 / 2, 0.001));
    });

    testWidgets('layar login memuat logo ukuran besar', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.byType(AppLogo), findsOneWidget);
      expect(
        tester.widget<AppLogo>(find.byType(AppLogo)).size,
        AppLogoSize.large,
      );
    });

    testWidgets('errorBuilder menampilkan ikon token tanpa crash', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AppLogo(
            size: AppLogoSize.small,
            assetPath: 'assets/images/berkas-tidak-ada.png',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app-logo-fallback')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
