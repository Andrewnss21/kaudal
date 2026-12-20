import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

/// Monograma oficial "K" de Kaudal cargado desde `assets/images/kaudal_logo.png`.
class KaudalLogo extends StatelessWidget {
  const KaudalLogo({
    super.key,
    this.darkSurface,
    this.size = 28,
    this.showWordmark = true,
  });

  /// Si se omite, se adapta automáticamente al tema activo (claro u oscuro).
  final bool? darkSurface;
  final double size;
  final bool showWordmark;

  static const String assetPath = 'assets/images/kaudal_logo.png';

  @override
  Widget build(BuildContext context) {
    final onDark = darkSurface ?? context.isDarkMode;
    final textColor = onDark ? KaudalColors.darkTextPrimary : KaudalColors.navy;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.26),
            border: onDark
                ? Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.8,
                  )
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 9),
          Text(
            'kaudal',
            style: TextStyle(
              color: textColor,
              fontSize: size * 0.78,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ],
    );
  }
}
