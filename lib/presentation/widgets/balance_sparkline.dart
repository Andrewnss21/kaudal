import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

class BalanceSparkline extends StatelessWidget {
  const BalanceSparkline({
    super.key,
    required this.points,
    this.height = 46,
    this.lineColor = KaudalColors.sky,
  });

  final List<double> points;
  final double height;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(points: points, lineColor: lineColor),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.points, required this.lineColor});

  final List<double> points;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final data = points.length >= 2 ? points : [0.0, 0.0, 0.0];
    final minVal = data.reduce(math.min);
    final maxVal = data.reduce(math.max);
    final range = (maxVal - minVal).abs();

    const paddingRight = 18.0;
    const paddingVertical = 10.0;
    final usableWidth = size.width - paddingRight;
    final usableHeight = size.height - (paddingVertical * 2);

    final path = Path();
    final fillPath = Path();
    Offset lastPoint = Offset(0, size.height * 0.5);

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * usableWidth;
      final normalized = range < 0.001 ? 0.5 : (data[i] - minVal) / range;
      final y = paddingVertical + (1 - normalized) * usableHeight;
      final pt = Offset(x, y);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
        fillPath.moveTo(pt.dx, size.height);
        fillPath.lineTo(pt.dx, pt.dy);
      } else {
        final prevX = ((i - 1) / (data.length - 1)) * usableWidth;
        final controlX = (prevX + x) / 2;
        path.cubicTo(controlX, lastPoint.dy, controlX, y, x, y);
        fillPath.cubicTo(controlX, lastPoint.dy, controlX, y, x, y);
      }
      lastPoint = pt;
    }

    fillPath.lineTo(lastPoint.dx, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    // Punto luminoso al final (estilo Rial)
    canvas.drawCircle(
      lastPoint,
      7,
      Paint()..color = lineColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      lastPoint,
      4,
      Paint()..color = KaudalColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.lineColor != lineColor;
  }
}
