import 'package:flutter/material.dart';

import '../../core/widgets/status_chip.dart';
import '../../theme/app_theme.dart';

/// Bilah baca tetap di ATAS grafik saat scrub (DESIGN.md 6.7).
/// Tooltip tidak boleh melayang di bawah jari.
class ChartReadoutBar extends StatelessWidget {
  const ChartReadoutBar({
    super.key,
    required this.timeLabel,
    required this.valueText,
    required this.unit,
    required this.status,
  });

  final String? timeLabel;
  final String? valueText;
  final String unit;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final hasValue = valueText != null;

    return Container(
      key: const Key('chart-readout-bar'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusTile),
        border: Border.all(color: t.border),
      ),
      child: hasValue
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeLabel ?? '-',
                        style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 4,
                        children: [
                          Text(
                            valueText!,
                            key: const Key('chart-readout-value'),
                            softWrap: false,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: t.text,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              unit,
                              style: theme.textTheme.labelMedium?.copyWith(color: t.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                StatusChip(level: status),
              ],
            )
          : Row(
              children: [
                Icon(Icons.touch_app_outlined, size: 18, color: t.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tahan dan geser untuk menelusuri nilai',
                    style: theme.textTheme.bodySmall?.copyWith(color: t.muted),
                  ),
                ),
              ],
            ),
    );
  }
}
