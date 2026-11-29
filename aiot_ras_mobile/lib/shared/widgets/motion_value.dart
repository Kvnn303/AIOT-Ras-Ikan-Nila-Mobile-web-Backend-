import 'package:flutter/material.dart';

import '../../core/constants/app_motion.dart';

/// Transisi berhingga bagi nilai yang berubah tanpa menginterpolasi datanya.
class MotionValue extends StatelessWidget {
  const MotionValue({
    super.key,
    required this.valueKey,
    required this.child,
  });

  final Object valueKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyedChild = KeyedSubtree(
      key: ValueKey<Object>(valueKey),
      child: child,
    );
    if (MediaQuery.disableAnimationsOf(context)) return keyedChild;

    return AnimatedSwitcher(
      duration: AppMotion.valueTransition,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final position = Tween<Offset>(
          begin: AppMotion.valueSlideOffset,
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: position, child: child),
        );
      },
      child: keyedChild,
    );
  }
}
