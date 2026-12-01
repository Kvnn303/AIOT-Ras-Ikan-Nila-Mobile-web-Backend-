import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';

/// One-shot fade and upward entrance with a bounded per-index delay.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.duration = AppMotion.slow,
  });

  final int index;
  final Widget child;
  final Duration duration;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curvedAnimation;
  Timer? _delayTimer;
  bool _started = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.entranceCurve,
    );
  }

  @override
  void didUpdateWidget(covariant StaggeredEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _finishImmediately();
    } else if (!_started && !_completed) {
      _started = true;
      final delay = AppMotion.staggerDelay * widget.index.clamp(0, 20);
      if (delay == Duration.zero) {
        _controller.forward();
      } else {
        _delayTimer = Timer(delay, () {
          if (mounted && !_completed) _controller.forward();
        });
      }
    }
  }

  void _finishImmediately() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _completed = true;
    _controller.stop();
    _controller.value = 1;
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _curvedAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curvedAnimation,
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final progress = _curvedAnimation.value;
          final offset = AppMotion.reduceMotion(context)
              ? Offset.zero
              : Offset(0, 12 * (1 - progress));
          return Transform.translate(offset: offset, child: child);
        },
      ),
    );
  }
}
