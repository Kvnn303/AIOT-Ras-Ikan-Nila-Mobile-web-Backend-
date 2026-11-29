import 'package:flutter/material.dart';

import '../../core/constants/app_motion.dart';
import '../../core/utils/status_utils.dart';
import '../../theme/app_theme.dart';

/// Kartu status ringkasan yang dapat digunakan ulang.
/// Count-up berjalan satu kali saat nilai awal positif pertama kali tampil.
class SummaryMetricCard extends StatefulWidget {
  const SummaryMetricCard({
    super.key,
    required this.level,
    required this.count,
    required this.icon,
    this.onTap,
  });

  final String level;
  final int count;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  State<SummaryMetricCard> createState() => _SummaryMetricCardState();
}

class _SummaryMetricCardState extends State<SummaryMetricCard> {
  late bool _countUpFinished = widget.count <= 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _countUpFinished = true;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dimmed = widget.count == 0;
    final countStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
      color: tokens.onFor(widget.level),
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final content = Container(
      key: Key('summary-tile-${widget.level}'),
      width: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.bgFor(widget.level),
        borderRadius: BorderRadius.circular(AppTheme.radiusTile),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(widget.icon, size: 18, color: tokens.baseFor(widget.level)),
          const SizedBox(height: 6),
          _countText(countStyle),
          Text(
            statusLabel(widget.level),
            maxLines: 2,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.onFor(widget.level),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Opacity(
      opacity: dimmed ? 0.5 : 1,
      child: widget.onTap == null
          ? content
          : InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusTile),
              onTap: widget.onTap,
              child: content,
            ),
    );
  }

  Widget _countText(TextStyle? style) {
    if (_countUpFinished || MediaQuery.disableAnimationsOf(context)) {
      return Text(
        '${widget.count}',
        key: Key('summary-count-${widget.level}'),
        style: style,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: widget.count.toDouble()),
      duration: AppMotion.summaryCountUp,
      curve: Curves.easeOutCubic,
      onEnd: () {
        if (mounted && !_countUpFinished) {
          setState(() => _countUpFinished = true);
        }
      },
      builder: (context, value, child) => Text(
        '${value.round()}',
        key: Key('summary-count-${widget.level}'),
        style: style,
      ),
    );
  }
}
