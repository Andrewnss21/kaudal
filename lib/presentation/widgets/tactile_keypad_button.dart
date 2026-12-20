import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Botón ultra-ligero para calculadora y teclado numérico:
/// - Stateless: cero `setState`, cero `AnimationController`, cero sombras o blur.
/// - Dispara `HapticFeedback.selectionClick()` de forma no bloqueante en `onTapDown`.
/// - Feedback visual inmediato mediante `InkWell` con `highlightColor` sutil.
class TactileKeypadButton extends StatelessWidget {
  const TactileKeypadButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.height = 52,
    this.borderRadius = 20,
    this.backgroundColor = Colors.transparent,
    this.heavyHaptic = false,
  });

  final Widget child;
  final VoidCallback onPressed;
  final double height;
  final double borderRadius;
  final Color backgroundColor;
  final bool heavyHaptic;

  void _triggerHaptic(TapDownDetails _) {
    if (heavyHaptic) {
      unawaited(HapticFeedback.lightImpact());
    } else {
      unawaited(HapticFeedback.selectionClick());
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlight = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.06);

    return Material(
      color: backgroundColor,
      borderRadius: radius,
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTapDown: _triggerHaptic,
        onTap: onPressed,
        borderRadius: radius,
        splashFactory: NoSplash.splashFactory,
        highlightColor: highlight,
        child: SizedBox(
          height: height,
          child: Center(child: child),
        ),
      ),
    );
  }
}
