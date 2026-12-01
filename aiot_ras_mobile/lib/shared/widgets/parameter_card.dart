import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/sensor_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/status_utils.dart';
import '../../core/widgets/animated_status_chip.dart';
import '../../features/readings/data/reading_model.dart';
import '../../features/readings/data/threshold_model.dart';
import '../../theme/app_theme.dart';
import 'motion_value.dart';

/// Kartu parameter detail kolam (DESIGN.md 6.4).
/// Nilai, rentang normal dari `thresholds`, bilah posisi, sparkline 24 jam,
/// dan waktu pembaruan. Dapat ditekan membuka Riwayat parameter.
class ParameterCard extends StatelessWidget {
  const ParameterCard({
    super.key,
    required this.meta,
    required this.reading,
    required this.threshold,
    required this.sparkline,
    required this.recordedAt,
    required this.offline,
    this.onTap,
  });

  final SensorMeta meta;
  final ParameterReading? reading;
  final ThresholdModel? threshold;
  final List<SeriesPoint>? sparkline;
  final String? recordedAt;
  final bool offline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final value = reading?.value;
    final hasValue = value != null;
    final status = hasValue ? reading?.status : null;
    final effective = offline ? StatusLevels.offline : status;
    final isStatusTint =
        effective == StatusLevels.warning || effective == StatusLevels.danger;

    final decimals = threshold?.decimals ?? meta.decimalPlaces;
    final valueText = hasValue
        ? NumberFormatter.trim(value, maxDecimals: decimals)
        : null;
    final readingUnit = reading?.unit;
    final unitText = readingUnit == null || readingUnit.isEmpty
        ? meta.unit
        : readingUnit;
    final range = _rangeText();

    final card = Container(
      key: Key('parameter-card-${meta.key}'),
      decoration: BoxDecoration(
        color: isStatusTint ? t.bgFor(effective) : t.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: isStatusTint
              ? t.baseFor(effective).withValues(alpha: 0.35)
              : t.border,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: Key('parameter-card-icon-${meta.key}'),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isStatusTint ? t.bgFor(effective) : t.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  meta.icon,
                  size: 20,
                  color: isStatusTint ? t.baseFor(effective) : t.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.label,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 4),
                    AnimatedStatusChip(level: effective),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasValue)
            MotionValue(
              valueKey: valueText!,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 4,
                children: [
                  Text(
                    valueText,
                    key: Key('parameter-card-value-${meta.key}'),
                    softWrap: false,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: offline ? t.muted : t.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      unitText,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: t.muted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Belum ada data',
              key: Key('parameter-card-empty-${meta.key}'),
              style: theme.textTheme.titleMedium?.copyWith(
                color: t.muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          if (range.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              range,
              key: Key('parameter-card-range-${meta.key}'),
              style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
            ),
          ],
          if (threshold != null && hasValue) ...[
            const SizedBox(height: 8),
            _PositionBar(
              value: value,
              threshold: threshold!,
              status: effective,
              normalLabel: range,
            ),
          ],
          if (sparkline != null && sparkline!.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              key: Key('parameter-card-sparkline-${meta.key}'),
              child: CustomPaint(
                painter: _SparklinePainter(
                  points: sparkline!,
                  lineColor: t.chartLine,
                ),
                size: const Size(double.infinity, 40),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            DateFormatter.updateLine(recordedAt, offline: offline),
            key: Key('parameter-card-updated-${meta.key}'),
            style: theme.textTheme.labelSmall?.copyWith(color: t.muted),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        onTap: onTap,
        child: card,
      ),
    );
  }

  String _rangeText() {
    final th = threshold;
    if (th == null) return '';
    final unit = meta.unit == 'pH' ? '' : meta.unit;
    final decimals = th.decimals;
    if (th.normalMin != null && th.normalMax != null) {
      return normalRangeLabel(
        NumberFormatter.trim(th.normalMin, maxDecimals: decimals),
        NumberFormatter.trim(th.normalMax, maxDecimals: decimals),
        unit: unit,
      );
    }
    if (th.normalMin != null) {
      return normalRangeLabel(
        NumberFormatter.trim(th.normalMin, maxDecimals: decimals),
        null,
        unit: unit,
      );
    }
    if (th.normalMax != null) {
      return normalRangeLabel(
        null,
        NumberFormatter.trim(th.normalMax, maxDecimals: decimals),
        unit: unit,
      );
    }
    return '';
  }
}

class _PositionBar extends StatelessWidget {
  const _PositionBar({
    required this.value,
    required this.threshold,
    required this.status,
    required this.normalLabel,
  });

  final double? value;
  final ThresholdModel threshold;
  final String? status;
  final String normalLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final lo = threshold.dangerMin ?? threshold.normalMin;
    final hi = threshold.dangerMax ?? threshold.normalMax;
    if (lo == null || hi == null || hi <= lo) return const SizedBox.shrink();

    final raw = (value! - lo) / (hi - lo);
    final clamped = raw.clamp(0.0, 1.0);
    final below = raw < 0;
    final above = raw > 1;
    final statusColor = t.baseFor(status);

    return Semantics(
      label:
          '${normalLabel.isEmpty ? 'Rentang normal' : normalLabel}; posisi nilai ${NumberFormatter.trim(value, maxDecimals: threshold.decimals)}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final markerLeft = (width * clamped).clamp(0.0, width - 1);
          final bandStart = threshold.normalMin != null
              ? ((threshold.normalMin! - lo) / (hi - lo)).clamp(0.0, 1.0)
              : 0.0;
          final bandEnd = threshold.normalMax != null
              ? ((threshold.normalMax! - lo) / (hi - lo)).clamp(0.0, 1.0)
              : 1.0;

          return SizedBox(
            height: 16,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: t.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Positioned(
                  left: width * bandStart,
                  width: math.max(1, width * (bandEnd - bandStart)),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: t.normalContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Positioned(
                  left: markerLeft - 5,
                  child: Row(
                    children: [
                      if (below || above)
                        Icon(
                          below ? Icons.arrow_left : Icons.arrow_right,
                          size: 12,
                          color: statusColor,
                        ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.surface, width: 2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.points, required this.lineColor});

  final List<SeriesPoint> points;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final values = points.map((p) => p.avg).toList();
    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if (maxV - minV < 0.001) {
      minV -= 0.5;
      maxV += 0.5;
    }
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    Offset pointAt(int index) {
      final dx = points.length == 1
          ? size.width / 2
          : size.width * index / (points.length - 1);
      final dy =
          size.height - ((values[index] - minV) / (maxV - minV)) * size.height;
      return Offset(dx, dy);
    }

    if (points.length == 1) {
      canvas.drawCircle(pointAt(0), 3, Paint()..color = lineColor);
      return;
    }

    for (var i = 0; i < points.length; i++) {
      final offset = pointAt(i);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}
