import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

class WeeklyBarPoint {
  const WeeklyBarPoint({
    required this.label,
    required this.value,
    this.formattedPeak,
  });

  final String label;
  final double value;
  final String? formattedPeak;
}

/// Gráfico semanal de barras cápsula estilo Magpie con punto superior y burbuja en el pico.
class MagpieWeeklyBarChart extends StatelessWidget {
  const MagpieWeeklyBarChart({
    super.key,
    required this.points,
    required this.accentColor,
    required this.peakBadgeText,
    this.height = 148,
  });

  final List<WeeklyBarPoint> points;
  final Color accentColor;
  final String peakBadgeText;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxVal = points.isEmpty
        ? 0.0
        : points.map((e) => e.value).reduce(math.max);
    int peakIndex = 0;
    for (int i = 0; i < points.length; i++) {
      if (points[i].value >= points[peakIndex].value) {
        peakIndex = i;
      }
    }

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(points.length, (i) {
          final point = points[i];
          final isPeak = maxVal > 0 && i == peakIndex;
          final ratio = maxVal <= 0 ? 0.14 : (point.value / maxVal).clamp(0.14, 1.0);
          final barHeight = 84.0 * ratio;

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPeak && peakBadgeText.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: KaudalColors.amber,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        peakBadgeText,
                        style: const TextStyle(
                          color: KaudalColors.navy,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 22),
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 5),
                  decoration: BoxDecoration(
                    color: isPeak
                        ? accentColor
                        : context.kdTextMuted.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: isPeak ? 12 : 8,
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: isPeak
                        ? accentColor
                        : context.kdSurfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  point.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
                    color: isPeak
                        ? context.kdTextPrimary
                        : context.kdTextMuted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
