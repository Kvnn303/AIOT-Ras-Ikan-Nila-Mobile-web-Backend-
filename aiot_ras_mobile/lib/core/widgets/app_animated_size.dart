import 'package:flutter/material.dart';

import '../constants/app_motion.dart';

/// Animates size when motion is enabled and avoids zero-duration layout work.
class AppAnimatedSize extends StatelessWidget {
  const AppAnimatedSize({
    super.key,
    required this.duration,
    required this.child,
    this.curve = AppMotion.transitionCurve,
    this.alignment = Alignment.center,
  });

  final Duration duration;
  final Widget child;
  final Curve curve;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final resolvedDuration = AppMotion.duration(context, duration);
    if (resolvedDuration == Duration.zero) return child;

    return AnimatedSize(
      duration: resolvedDuration,
      curve: curve,
      alignment: alignment,
      child: child,
    );
  }
}
