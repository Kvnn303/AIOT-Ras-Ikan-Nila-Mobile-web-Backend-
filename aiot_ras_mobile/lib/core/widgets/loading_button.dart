import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../../theme/app_theme.dart';

/// Button with stable dimensions and a single, guarded loading state.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.outlined = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outlined;
  final Widget? icon;

  Widget _content(BuildContext context) {
    if (loading) {
      return SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          key: const Key('loading-button-spinner'),
          strokeWidth: 2,
          value: AppMotion.reduceMotion(context) ? 0.7 : null,
        ),
      );
    }
    if (outlined && icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [icon!, const SizedBox(width: 8), Text(label)],
      );
    }
    return Text(label, style: const TextStyle(fontWeight: FontWeight.bold));
  }

  @override
  Widget build(BuildContext context) {
    final callback = loading || onPressed == null
        ? null
        : () {
            unawaited(AppHaptics.lightImpact());
            onPressed!();
          };
    final child = SizedBox(
      height: 20,
      child: Center(child: _content(context)),
    );
    if (outlined) {
      return OutlinedButton(
        onPressed: callback,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusButton),
          ),
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: callback,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusButton),
        ),
      ),
      child: child,
    );
  }
}
