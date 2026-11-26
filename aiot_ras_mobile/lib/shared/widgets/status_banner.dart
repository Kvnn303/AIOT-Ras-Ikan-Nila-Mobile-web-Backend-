import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';
import '../../theme/app_theme.dart';

/// Spanduk status kolam penuh lebar (DESIGN.md 6.5).
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.level,
    required this.title,
    required this.description,
  });

  final String level;
  final String title;
  final String description;

  IconData get _icon => switch (level) {
    StatusLevels.normal => Icons.check_circle_outline,
    StatusLevels.warning => Icons.warning_amber_outlined,
    StatusLevels.danger => Icons.dangerous_outlined,
    StatusLevels.offline => Icons.wifi_off_outlined,
    _ => Icons.schedule,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final on = t.onFor(level);

    return Semantics(
      container: true,
      label: '$title. $description',
      child: Container(
        key: Key('status-banner-$level'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: t.bgFor(level),
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          border: Border.all(color: t.baseFor(level).withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, size: 28, color: t.baseFor(level)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(color: on),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(color: t.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keadaan kosong: ikon besar tonal, judul, satu kalimat penjelas.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: t.primaryTint, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: t.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(color: t.muted),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Keadaan galat: ikon, "Gagal memuat data", tombol Coba lagi.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.onRetry, this.detail});

  final VoidCallback onRetry;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_outlined, size: 48, color: t.muted),
          const SizedBox(height: 12),
          Text('Gagal memuat data', style: theme.textTheme.titleMedium),
          if (detail != null) ...[
            const SizedBox(height: 6),
            Text(
              detail!,
              style: theme.textTheme.bodySmall?.copyWith(color: t.muted),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.tonal(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
