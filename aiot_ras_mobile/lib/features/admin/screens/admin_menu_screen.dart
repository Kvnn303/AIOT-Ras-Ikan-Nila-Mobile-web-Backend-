import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../../core/providers/app_providers.dart';
import 'admin_access_denied_screen.dart';
import 'admin_devices_screen.dart';
import 'admin_ponds_screen.dart';
import 'admin_thresholds_screen.dart';
import 'admin_users_screen.dart';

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
            index: 0,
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
            index: 1,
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
            index: 2,
            key: const Key('admin-menu-thresholds'),
            icon: Icons.tune_outlined,
            title: 'Ambang Batas',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AdminThresholdsScreen(),
              ),
            ),
          ),
          _AdminMenuCard(
            index: 3,
            key: const Key('admin-menu-users'),
            icon: Icons.people_outline,
            title: 'Pengguna',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AdminUsersScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminMenuCard extends StatelessWidget {
  const _AdminMenuCard({
    super.key,
    required this.index,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final int index;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, size: 24, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );

    return StaggeredEntrance(
      key: ValueKey<String>('admin-menu-entrance-$index'),
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: PressableScale(
          onPressed: onTap,
          child: Card(
            margin: EdgeInsets.zero,
            child: content,
          ),
        ),
      ),
    );
  }
}
