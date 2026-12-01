import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/app_motion.dart';

/// Count-up display intended for summary metrics, never live sensor readings.
class CountUpText extends StatefulWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.decimals = 0,
    this.unit = '',
    this.style,
  });

  final double value;
  final int decimals;
  final String unit;
  final TextStyle? style;

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _startValue;
  late double _endValue;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _endValue = widget.value;
    _startValue = 0;
    _controller = AnimationController(vsync: this, duration: AppMotion.slow);
    if (widget.value == 0) {
      _controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.reduceMotion(context);
    if (_reduceMotion) {
      _controller.value = 1;
    } else if (_controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant CountUpText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _startValue = _endValue;
      _endValue = widget.value;
      _controller
        ..stop()
        ..value = 0;
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  String _format(double value) {
    final decimals = widget.decimals.clamp(0, 6).toInt();
    final pattern = decimals == 0
        ? '#,##0'
        : '#,##0.${List<String>.filled(decimals, '0').join()}';
    final formatted = NumberFormat(pattern, 'id_ID').format(value);
    return widget.unit.isEmpty ? formatted : '$formatted ${widget.unit}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finalText = _format(widget.value);
    return Semantics(
      label: finalText,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final value = _reduceMotion
                ? _endValue
                : _startValue + (_endValue - _startValue) * _controller.value;
            return Text(_format(value), style: widget.style);
          },
        ),
      ),
    );
  }
}
