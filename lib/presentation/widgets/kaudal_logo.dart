import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

class KaudalLogo extends StatelessWidget {
  const KaudalLogo({
    super.key,
    this.darkSurface = false,
    this.size = 26,
    this.showWordmark = true,
  });

  final bool darkSurface;
  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final textColor = darkSurface ? KaudalColors.white : KaudalColors.navy;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                KaudalColors.electricBlue,
                KaudalColors.sky,
              ],
            ),
          ),
          child: Center(
            child: Icon(
              Icons.waves_rounded,
              size: size * 0.64,
              color: KaudalColors.white,
            ),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 8),
          Text(
            'kaudal',
            style: TextStyle(
              color: textColor,
              fontSize: size * 0.82,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ],
    );
  }
}
