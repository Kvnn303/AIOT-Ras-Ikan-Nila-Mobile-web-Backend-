import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Durasi motion bersama; setiap animasi tetap singkat dan berhingga.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration base = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration staggerDelay = Duration(milliseconds: 40);
  static const Curve entranceCurve = Curves.easeOutCubic;
  static const Curve transitionCurve = Curves.easeInOut;

  // Existing callers keep their established API while using bounded durations.
  static const Duration valueTransition = fast;
  static const Duration summaryCountUp = slow;
  static const Offset valueSlideOffset = Offset(0, 0.08);

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration duration(BuildContext context, Duration value) =>
      reduceMotion(context) ? Duration.zero : value;
}

/// Haptics are optional feedback and safely degrade on web and test platforms.
class AppHaptics {
  AppHaptics._();

  static Future<void> lightImpact() => _safely(HapticFeedback.lightImpact);
  static Future<void> selectionClick() =>
      _safely(HapticFeedback.selectionClick);
  static Future<void> mediumImpact() => _safely(HapticFeedback.mediumImpact);

  static Future<void> _safely(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Haptics are optional; unsupported platforms must remain functional.
    }
  }
}
