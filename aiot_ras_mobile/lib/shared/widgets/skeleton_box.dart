import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Kerangka (skeleton) berbentuk komponen asli, bukan spinner di tengah
/// layar kosong (DESIGN.md 6.8).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
    this.animate = true,
  });

  final double? width;
  final double height;
  final double radius;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (!animate || MediaQuery.disableAnimationsOf(context)) return box;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: -1, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (context, offset, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) {
          final start = Alignment(-1.5 + offset * 1.5, 0);
          final tokens = context.tokens;
          return LinearGradient(
            begin: start,
            end: Alignment(start.x + 1.5, 0),
            colors: [tokens.surfaceAlt, tokens.surface, tokens.surfaceAlt],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(bounds);
        },
        child: child,
      ),
      child: box,
    );
  }
}

class SkeletonPondCard extends StatelessWidget {
  const SkeletonPondCard({super.key, this.animate = true});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.tokens.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: context.tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 150, height: 18, animate: animate),
              SkeletonBox(width: 78, height: 26, radius: 999, animate: animate),
            ],
          ),
          const SizedBox(height: 10),
          SkeletonBox(width: 110, height: 12, animate: animate),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.45,
            children: List.generate(
              6,
              (_) => SkeletonBox(height: 64, radius: 12, animate: animate),
            ),
          ),
          const SizedBox(height: 14),
          SkeletonBox(width: 200, height: 12, animate: animate),
        ],
      ),
    );
  }
}
