import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';
import '../../theme/app_theme.dart';

/// Jalur ringkasan lima status (DESIGN.md 6.5a).
/// Jumlah kelimanya selalu = total kolam; yang bernilai 0 tetap tampil redup.
class SummaryStrip extends StatelessWidget {
  const SummaryStrip({super.key, required this.summary, this.onTap});

  final StatusSummary summary;
  final ValueChanged<String>? onTap;

  static const List<String> levels = [
    StatusLevels.normal,
    StatusLevels.warning,
    StatusLevels.danger,
    StatusLevels.offline,
    StatusLevels.noData,
  ];

  int countFor(String level) => switch (level) {
    StatusLevels.normal => summary.normal,
    StatusLevels.warning => summary.warning,
    StatusLevels.danger => summary.danger,
    StatusLevels.offline => summary.offline,
    _ => summary.noData,
  };

  IconData _iconFor(String level) => switch (level) {
    StatusLevels.normal => Icons.check_circle_outline,
    StatusLevels.warning => Icons.warning_amber_outlined,
    StatusLevels.danger => Icons.dangerous_outlined,
    StatusLevels.offline => Icons.wifi_off_outlined,
    _ => Icons.schedule,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          'Ringkasan ${summary.total} kolam: ${summary.normal} normal, ${summary.warning} waspada, ${summary.danger} bahaya, ${summary.offline} offline, ${summary.noData} belum ada data',
      child: SingleChildScrollView(
        key: const Key('summary-strip'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (var i = 0; i < levels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _SummaryTile(
                level: levels[i],
                count: countFor(levels[i]),
                icon: _iconFor(levels[i]),
                dimmed: countFor(levels[i]) == 0,
                onTap: onTap == null ? null : () => onTap!(levels[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.level,
    required this.count,
    required this.icon,
    required this.dimmed,
    this.onTap,
  });

  final String level;
  final int count;
  final IconData icon;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final content = Container(
      key: Key('summary-tile-$level'),
      width: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: t.bgFor(level),
        borderRadius: BorderRadius.circular(AppTheme.radiusTile),
        border: Border.all(color: t.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: t.baseFor(level)),
          const SizedBox(height: 6),
          Text(
            '$count',
            key: Key('summary-count-$level'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: t.onFor(level),
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            statusLabel(level),
            maxLines: 2,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: t.onFor(level),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: dimmed ? 0.5 : 1,
      child: onTap == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusTile),
              onTap: onTap,
              child: content,
            ),
    );
  }
}
