import 'package:flutter/material.dart';

/// Durasi motion bersama; setiap animasi tetap singkat dan berhingga.
class AppMotion {
  AppMotion._();

  static const Duration valueTransition = Duration(milliseconds: 180);
  static const Duration summaryCountUp = Duration(milliseconds: 480);
  static const Offset valueSlideOffset = Offset(0, 0.08);
}
