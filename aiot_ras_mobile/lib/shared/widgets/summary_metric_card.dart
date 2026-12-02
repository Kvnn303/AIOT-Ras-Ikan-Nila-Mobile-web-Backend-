import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/utils/status_utils.dart';
import '../../core/widgets/pressable_scale.dart';
import '../../theme/app_theme.dart';

/// Kartu status ringkasan yang dapat digunakan ulang; jumlah status tetap tepat.
class SummaryMetricCard extends StatelessWidget {
  const SummaryMetricCard({
    super.key,
    required this.level,
    required this.count,
    required this.icon,
    this.width = 84,
    this.height,
    this.onTap,
  });

  final String level;
  final int count;
  final IconData icon;
  final double width;
  final double? height;
  final VoidCallback? onTap;

  static double heightFor(
    BuildContext context, {
    required double width,
    required Iterable<String> levels,
  }) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final countStyle = theme.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final maxTextWidth = (width - 22).clamp(1.0, double.infinity).toDouble();

    double measure(String value, TextStyle? style, {int? maxLines}) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: maxLines,
      )..layout(maxWidth: maxTextWidth);
      return painter.height;
    }

    final labelHeight = levels
        .map((level) => measure(statusLabel(level), labelStyle, maxLines: 3))
        .fold<double>(
          0,
          (current, value) => math.max(current, value).toDouble(),
        );
    final contentHeight = 22 + 18 + 6 + measure('0', countStyle) + labelHeight;
    final minimumHeight = 116 * scaler.scale(1);

    return math.max(minimumHeight, contentHeight).ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dimmed = count == 0;
    final tileHeight = height ??
        heightFor(context, width: width, levels: [level]);
    final countStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
      color: tokens.onFor(level),
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final content = Container(
      key: Key('summary-tile-$level'),
      width: width,
      height: tileHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.bgFor(level),
        borderRadius: BorderRadius.circular(AppTheme.radiusTile),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tokens.baseFor(level)),
          const SizedBox(height: 6),
          Text(
            '$count',
            key: Key('summary-count-$level'),
            style: countStyle,
          ),
          Text(
            statusLabel(level),
            maxLines: 3,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.onFor(level),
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
          : PressableScale(
              onPressed: onTap,
              haptic: false,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusTile),
                child: content,
              ),
            ),
    );
  }
}
