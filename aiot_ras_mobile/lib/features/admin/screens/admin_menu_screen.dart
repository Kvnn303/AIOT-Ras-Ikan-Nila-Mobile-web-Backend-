import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import 'admin_access_denied_screen.dart';
import 'admin_devices_screen.dart';
import 'admin_ponds_screen.dart';
import 'admin_thresholds_screen.dart';

class AdminMenuScreen extends ConsumerWidget {
  const AdminMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).user?.role != 'admin') {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AdminMenuCard(
            key: const Key('admin-menu-ponds'),
            icon: Icons.water_outlined,
            title: 'Kolam',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AdminPondsScreen(),
              ),
            ),
          ),
          _AdminMenuCard(
            key: const Key('admin-menu-devices'),
            icon: Icons.sensors_outlined,
            title: 'Perangkat',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AdminDevicesScreen(),
              ),
            ),
          ),
          _AdminMenuCard(
            key: const Key('admin-menu-thresholds'),
            icon: Icons.tune_outlined,
            title: 'Ambang Batas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AdminThresholdsScreen(),
              ),
            ),
          ),
          const _AdminMenuCard(
            icon: Icons.people_outline,
            title: 'Pengguna',
            disabled: true,
          ),
        ],
      ),
    );
  }
}

class _AdminMenuCard extends StatelessWidget {
  const _AdminMenuCard({
    super.key,
    required this.icon,
    required this.title,
    this.disabled = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, size: 24, color: disabled ? colors.onSurfaceVariant : colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (disabled)
            Chip(
              label: const Text('Segera'),
              avatar: const Icon(Icons.schedule, size: 16),
            )
          else
            Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: disabled
          ? Semantics(
              button: true,
              enabled: false,
              label: '$title, segera',
              child: ExcludeSemantics(child: content),
            )
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: content,
            ),
    );
  }
}
