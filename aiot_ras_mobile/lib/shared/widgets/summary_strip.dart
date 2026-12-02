import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';
import 'app_page.dart';
import 'summary_metric_card.dart';

/// Jalur ringkasan lima status (DESIGN.md 6.5a).
/// Pada layar sempit, ujung ubin kelima memberi petunjuk bahwa jalur dapat digeser.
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
      child: Padding(
        key: const Key('summary-strip'),
        padding: const EdgeInsets.symmetric(
          horizontal: appPageHorizontalPadding,
          vertical: 8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 8.0;
            final isNarrow = MediaQuery.sizeOf(context).width < 480;
            final double tileWidth = isNarrow
                ? ((constraints.maxWidth - spacing * 4 - 16) / 4)
                      .clamp(56.0, 104.0)
                      .toDouble()
                : (constraints.maxWidth - spacing * 4) / levels.length;
            final tileHeight = SummaryMetricCard.heightFor(
              context,
              width: tileWidth,
              levels: levels,
            );
            final tiles = [
              for (final level in levels)
                SizedBox(
                  width: tileWidth,
                  child: SummaryMetricCard(
                    level: level,
                    count: countFor(level),
                    icon: _iconFor(level),
                    width: tileWidth,
                    height: tileHeight,
                    onTap: onTap == null ? null : () => onTap!(level),
                  ),
                ),
            ];

            if (isNarrow) {
              final contentWidth = tileWidth * levels.length +
                  spacing * (levels.length - 1);
              return SizedBox(
                key: const Key('summary-strip-scroll'),
                height: tileHeight,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: contentWidth,
                    child: Row(
                      children: [
                        for (var index = 0; index < tiles.length; index++) ...[
                          if (index > 0) const SizedBox(width: spacing),
                          tiles[index],
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }

            return SizedBox(
              height: tileHeight,
              child: Row(
                children: [
                  for (var index = 0; index < tiles.length; index++) ...[
                    if (index > 0) const SizedBox(width: spacing),
                    tiles[index],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
