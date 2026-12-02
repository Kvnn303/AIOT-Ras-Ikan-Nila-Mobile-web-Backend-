import 'package:flutter/material.dart';

import '../../core/constants/app_motion.dart';
import '../../core/utils/status_utils.dart';
import '../../theme/app_theme.dart';

/// Ringkasan status seluruh kolam yang memakai status akhir dari daftar kolam.
class PondHealthSummaryCard extends StatelessWidget {
  const PondHealthSummaryCard({
    super.key,
    required this.summary,
    required this.height,
  });

  final StatusSummary summary;
  final double height;

  static const _statuses = <(String, String, IconData)>[
    (StatusLevels.normal, 'Normal', Icons.check_circle_outline),
    (StatusLevels.warning, 'Waspada', Icons.warning_amber_outlined),
    (StatusLevels.danger, 'Bahaya', Icons.dangerous_outlined),
    (StatusLevels.offline, 'Offline', Icons.wifi_off_outlined),
    (StatusLevels.noData, 'Belum ada data', Icons.schedule_outlined),
  ];

  int _count(String status) => switch (status) {
    StatusLevels.normal => summary.normal,
    StatusLevels.warning => summary.warning,
    StatusLevels.danger => summary.danger,
    StatusLevels.offline => summary.offline,
    _ => summary.noData,
  };

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final card = _card(context, progress: 1);
    if (reduceMotion) return card;

    return TweenAnimationBuilder<double>(
      key: const Key('pond-health-entrance'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.duration(context, AppMotion.slow),
      curve: AppMotion.entranceCurve,
      builder: (context, progress, _) => _card(context, progress: progress),
    );
  }

  Widget _card(BuildContext context, {required double progress}) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final legends = _statuses
        .map((item) => (item.$1, item.$2, item.$3, _count(item.$1)))
        .toList();
    final segments = <String>[
      for (final (status, _, _) in _statuses)
        for (var i = 0; i < _count(status); i++) status,
    ];
    final normalCount = summary.normal;
    final total = summary.total;

    return Semantics(
      key: const Key('pond-health-summary-semantics'),
      container: true,
      label: '$normalCount dari $total kolam Normal',
      child: ExcludeSemantics(
        child: Container(
          key: const Key('pond-health-summary'),
          height: height,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: tokens.border),
            boxShadow: theme.brightness == Brightness.dark
                ? null
                : [
                    BoxShadow(
                      color: tokens.text.withValues(alpha: 0.07),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: CustomPaint(
                  painter: _PondStatusRingPainter(
                    segments: segments,
                    progress: progress,
                    colors: tokens,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$normalCount/$total',
                          key: const Key('pond-health-normal-count'),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: tokens.text,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Normal',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 6.0;
                    final itemWidth = (constraints.maxWidth - spacing) / 2;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final (status, label, icon, count) in legends)
                          SizedBox(
                            width: itemWidth,
                            child: Row(
                              children: [
                                Icon(
                                  icon,
                                  key: Key('pond-health-icon-$status'),
                                  size: 16,
                                  color: tokens.baseFor(status),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '$label $count',
                                    key: Key('pond-health-status-$status'),
                                    maxLines: 2,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: tokens.text,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PondStatusRingPainter extends CustomPainter {
  const _PondStatusRingPainter({
    required this.segments,
    required this.progress,
    required this.colors,
  });

  final List<String> segments;
  final double progress;
  final StatusColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final basePaint = Paint()
      ..color = colors.surfaceAlt
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, basePaint);

    if (segments.isEmpty) return;
    const gap = 0.035;
    final segmentSweep = (2 * 3.141592653589793) / segments.length;
    for (var index = 0; index < segments.length; index++) {
      final color = colors.baseFor(segments[index]);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        bounds,
        -3.141592653589793 / 2 + segmentSweep * index,
        (segmentSweep - gap).clamp(0.0, segmentSweep).toDouble() * progress,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PondStatusRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.segments != segments ||
      oldDelegate.colors != colors;
}
