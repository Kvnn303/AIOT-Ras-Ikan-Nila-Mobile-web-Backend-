import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import 'status_chip.dart';

class AnimatedStatusChip extends StatelessWidget {
  const AnimatedStatusChip({
    super.key,
    required this.level,
    this.large = false,
  });

  final String? level;
  final bool large;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.duration(context, AppMotion.fast),
    switchInCurve: AppMotion.entranceCurve,
    switchOutCurve: AppMotion.transitionCurve,
    child: StatusChip(
      key: ValueKey<String?>(level),
      level: level,
      large: large,
    ),
  );
}
