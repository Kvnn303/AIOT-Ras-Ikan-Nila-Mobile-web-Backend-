import 'package:flutter/material.dart';

import '../../core/constants/app_motion.dart';

/// Fade nilai lama/baru tanpa membuat angka sensor di antaranya.
/// Penanda teks hanya muncul sebentar setelah nilai benar-benar berubah.
class MotionValue extends StatefulWidget {
  const MotionValue({
    super.key,
    required this.valueKey,
    required this.child,
  });

  final Object valueKey;
  final Widget child;

  @override
  State<MotionValue> createState() => _MotionValueState();
}

class _MotionValueState extends State<MotionValue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _markerController = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  )..addStatusListener(_handleMarkerStatus);
  late final CurvedAnimation _markerOpacity = CurvedAnimation(
    parent: _markerController,
    curve: AppMotion.entranceCurve,
  );
  bool _showUpdatedMarker = false;

  @override
  void didUpdateWidget(covariant MotionValue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valueKey == widget.valueKey) return;
    if (AppMotion.reduceMotion(context)) {
      _showUpdatedMarker = false;
      _markerController.stop();
      return;
    }
    _showUpdatedMarker = true;
    _markerController.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context) && _showUpdatedMarker) {
      _showUpdatedMarker = false;
      _markerController.stop();
    }
  }

  void _handleMarkerStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted && _showUpdatedMarker) {
      setState(() => _showUpdatedMarker = false);
    }
  }

  @override
  void dispose() {
    _markerController.removeStatusListener(_handleMarkerStatus);
    _markerOpacity.dispose();
    _markerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyedChild = KeyedSubtree(
      key: ValueKey<Object>(widget.valueKey),
      child: widget.child,
    );
    final reduceMotion = AppMotion.reduceMotion(context);
    final value = reduceMotion
        ? keyedChild
        : AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.valueTransition),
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

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 4,
      runSpacing: 2,
      children: [
        value,
        if (_showUpdatedMarker && !reduceMotion)
          FadeTransition(
            opacity: _markerOpacity,
            child: Text(
              'Baru diperbarui',
              key: const Key('sensor-value-updated-marker'),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
