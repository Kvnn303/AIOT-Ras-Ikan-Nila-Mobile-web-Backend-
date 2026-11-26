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
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonPondCard extends StatelessWidget {
  const SkeletonPondCard({super.key});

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
            children: const [
              SkeletonBox(width: 150, height: 18),
              SkeletonBox(width: 78, height: 26, radius: 999),
            ],
          ),
          const SizedBox(height: 10),
          const SkeletonBox(width: 110, height: 12),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.45,
            children: List.generate(6, (_) => const SkeletonBox(height: 64, radius: 12)),
          ),
          const SizedBox(height: 14),
          const SkeletonBox(width: 200, height: 12),
        ],
      ),
    );
  }
}
