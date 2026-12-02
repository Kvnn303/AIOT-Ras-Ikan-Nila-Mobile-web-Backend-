import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';

class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.onPressed,
    required this.child,
    this.enabled = true,
    this.borderRadius,
    this.haptic = true,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool enabled;
  final BorderRadius? borderRadius;
  final bool haptic;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  bool get _reduceMotion => AppMotion.reduceMotion(context);

  @override
  Widget build(BuildContext context) {
    final canPress = widget.enabled && widget.onPressed != null;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: Material(
        color: Colors.transparent,
        borderRadius: widget.borderRadius,
        clipBehavior: widget.borderRadius == null
            ? Clip.none
            : Clip.antiAlias,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: canPress
              ? () {
                  if (widget.haptic) {
                    unawaited(AppHaptics.selectionClick());
                  }
                  widget.onPressed!();
                }
              : null,
          onHighlightChanged: (pressed) {
            if (_reduceMotion || !mounted) return;
            setState(() => _pressed = pressed);
          },
          child: AnimatedScale(
            scale: _reduceMotion || !_pressed ? 1 : 0.97,
            duration: AppMotion.duration(context, AppMotion.fast),
            curve: AppMotion.transitionCurve,
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}
