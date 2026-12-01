import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/status_utils.dart';
import '../../../core/widgets/count_up_text.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/skeleton_box.dart';
import '../data/admin_summary_model.dart';

class AdminSummaryPanel extends StatelessWidget {
  const AdminSummaryPanel({
    super.key,
    required this.summary,
    required this.onRetry,
    required this.onPondsTap,
    required this.onDevicesTap,
    required this.onAlertsTap,
    required this.onUsersTap,
  });

  final AsyncValue<AdminSummary> summary;
  final VoidCallback onRetry;
  final VoidCallback onPondsTap;
  final VoidCallback onDevicesTap;
  final VoidCallback onAlertsTap;
  final VoidCallback onUsersTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ringkasan Admin', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        summary.when(
          loading: () => _SummarySkeleton(
            animate: !MediaQuery.disableAnimationsOf(context),
          ),
          error: (error, _) => _SummaryError(error: error, onRetry: onRetry),
          data: (value) => _SummaryCards(
            summary: value,
            onPondsTap: onPondsTap,
            onDevicesTap: onDevicesTap,
            onAlertsTap: onAlertsTap,
            onUsersTap: onUsersTap,
          ),
        ),
      ],
    ),
  );
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({
    required this.summary,
    required this.onPondsTap,
    required this.onDevicesTap,
    required this.onAlertsTap,
    required this.onUsersTap,
  });

  final AdminSummary summary;
  final VoidCallback onPondsTap;
  final VoidCallback onDevicesTap;
  final VoidCallback onAlertsTap;
  final VoidCallback onUsersTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _SummaryCard(
            key: const Key('admin-summary-card-ponds'),
            index: 0,
            width: width,
            title: 'Kolam',
            icon: Icons.water_outlined,
            onTap: onPondsTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metric(
                  context,
                  'Total kolam',
                  summary.ponds.total,
                  'admin-summary-ponds-total',
                ),
                _metric(
                  context,
                  'Aktif',
                  summary.ponds.active,
                  'admin-summary-ponds-active',
                ),
                const SizedBox(height: 6),
                for (final level in const [
                  StatusLevels.normal,
                  StatusLevels.warning,
                  StatusLevels.danger,
                  StatusLevels.offline,
                  StatusLevels.noData,
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      key: Key('admin-summary-status-row-${_statusKey(level)}'),
                      children: [
                        Expanded(child: StatusChip(level: level)),
                        const SizedBox(width: 6),
                        CountUpText(
                          key: Key('admin-summary-status-${_statusKey(level)}'),
                          value: (summary.ponds.byStatus[level] ?? 0).toDouble(),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _SummaryCard(
            key: const Key('admin-summary-card-devices'),
            index: 1,
            width: width,
            title: 'Perangkat',
            icon: Icons.sensors_outlined,
            onTap: onDevicesTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metric(
                  context,
                  'Total',
                  summary.devices.total,
                  'admin-summary-devices-total',
                ),
                _metric(
                  context,
                  'Aktif',
                  summary.devices.active,
                  'admin-summary-devices-active',
                ),
                Row(
                  children: [
                    const Icon(Icons.wifi_off_outlined, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text('Offline', overflow: TextOverflow.ellipsis),
                    ),
                    CountUpText(
                      key: const Key('admin-summary-devices-offline'),
                      value: summary.devices.offline.toDouble(),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          _SummaryCard(
            key: const Key('admin-summary-card-alerts'),
            index: 2,
            width: width,
            title: 'Peringatan',
            icon: Icons.notifications_none_outlined,
            onTap: onAlertsTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metric(
                  context,
                  'Aktif',
                  summary.alerts.active,
                  'admin-summary-alerts-active',
                ),
                _metric(
                  context,
                  'Belum dibaca',
                  summary.alerts.unread,
                  'admin-summary-alerts-unread',
                ),
              ],
            ),
          ),
          _SummaryCard(
            key: const Key('admin-summary-card-users'),
            index: 3,
            width: width,
            title: 'Pengguna',
            icon: Icons.people_outline,
            onTap: onUsersTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metric(
                  context,
                  'Total',
                  summary.users.total,
                  'admin-summary-users-total',
                ),
                _metric(
                  context,
                  'Aktif',
                  summary.users.active,
                  'admin-summary-users-active',
                ),
                _metric(
                  context,
                  'Admin',
                  summary.users.admin,
                  'admin-summary-users-admin',
                ),
                _metric(
                  context,
                  'Petugas',
                  summary.users.petugas,
                  'admin-summary-users-petugas',
                ),
                _metric(
                  context,
                  'Google terhubung',
                  summary.users.googleLinked,
                  'admin-summary-users-google',
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _metric(
    BuildContext context,
    String label,
    int count,
    String key,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 6),
        CountUpText(
          key: Key(key),
          value: count.toDouble(),
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    ),
  );

  String _statusKey(String level) =>
      level == StatusLevels.noData ? 'no-data' : level;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    super.key,
    required this.index,
    required this.width,
    required this.title,
    required this.icon,
    required this.onTap,
    required this.child,
  });

  final double width;
  final int index;
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => StaggeredEntrance(
    key: ValueKey<String>('admin-summary-entrance-$index'),
    index: index,
    child: SizedBox(
      width: width,
      child: PressableScale(
        key: Key('admin-summary-tap-${title.toLowerCase()}'),
        onPressed: onTap,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (var index = 0; index < 4; index++)
            SizedBox(
              width: width,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: width * 0.7, height: 18, animate: animate),
                      const SizedBox(height: 10),
                      SkeletonBox(width: width * 0.5, height: 14, animate: animate),
                      const SizedBox(height: 6),
                      SkeletonBox(width: width * 0.65, height: 14, animate: animate),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _SummaryError extends StatelessWidget {
  const _SummaryError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is AppException
        ? (error as AppException).message
        : 'Ringkasan admin tidak dapat dimuat.';
    return Card(
      key: const Key('admin-summary-error'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('admin-summary-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
