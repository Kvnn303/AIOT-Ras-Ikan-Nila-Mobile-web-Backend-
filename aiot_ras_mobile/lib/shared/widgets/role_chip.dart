import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Chip peran bersama untuk Beranda dan Akun.
class RoleChip extends StatelessWidget {
  const RoleChip({
    super.key,
    required this.label,
    required this.role,
    this.onPrimary = false,
  });

  final String label;
  final String role;
  final bool onPrimary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final icon = role == 'admin'
        ? Icons.admin_panel_settings_outlined
        : Icons.water_drop_outlined;
    final foreground = onPrimary ? tokens.primaryContrast : tokens.primary;
    final background = onPrimary
        ? tokens.primaryContrast.withValues(alpha: 0.12)
        : tokens.primaryTint;

    return Semantics(
      key: const Key('role-chip'),
      label: 'Peran $label',
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
