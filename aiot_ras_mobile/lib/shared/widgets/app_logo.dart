import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Ukuran logo. Rasio wadah selalu 3:2 agar logo tidak terdistorsi.
enum AppLogoSize {
  small(width: 72, height: 48),
  medium(width: 120, height: 80),
  large(width: 180, height: 120);

  const AppLogoSize({required this.width, required this.height});

  final double width;
  final double height;
}

/// Logo aplikasi di dalam wadah membulat (radius 12) dengan garis tipis
/// token `border`. Berkas logo tidak diubah: `BoxFit.contain` menjaga rasio
/// asli 3:2 dan latar gelapnya.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.size,
    this.assetPath = defaultAssetPath,
  });

  static const String defaultAssetPath = 'assets/images/logo.png';

  static const String semanticLabel = 'Logo AIoT RAS Monitoring Kolam';

  final AppLogoSize size;
  final String assetPath;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AppTheme.radiusTile);
    return Container(
      key: const Key('app-logo'),
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: radius,
        border: Border.all(color: t.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusTile - 1),
        child: ColoredBox(
          color: t.surface,
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            semanticLabel: semanticLabel,
            errorBuilder: (context, error, stackTrace) => Center(
              child: Icon(
                Icons.water_drop_outlined,
                key: const Key('app-logo-fallback'),
                color: t.primary,
                size: size.height * 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
