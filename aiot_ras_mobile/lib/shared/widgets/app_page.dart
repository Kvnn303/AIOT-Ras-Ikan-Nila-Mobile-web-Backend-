import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

const double appPageHorizontalPadding = 16;

/// Lebar konten maksimum 480 px, di tengah pada layar lebar (DESIGN.md 7).
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppTheme.maxContentWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
