import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';
import 'summary_metric_card.dart';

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
              SummaryMetricCard(
                level: levels[i],
                count: countFor(levels[i]),
                icon: _iconFor(levels[i]),
                onTap: onTap == null ? null : () => onTap!(levels[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
