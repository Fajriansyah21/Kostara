import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class KostaraArcDecoration extends StatelessWidget {
  final double height;
  final Color color;
  final bool dashed;

  const KostaraArcDecoration({
    super.key,
    this.height = 110,
    this.color = KostaraColors.softTaupe,
    this.dashed = true,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          painter: _ArcPainter(color: color, dashed: dashed),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final Color color;
  final bool dashed;

  const _ArcPainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final path = Path()
      ..moveTo(-16, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.45,
        -size.height * 0.15,
        size.width + 16,
        size.height * 0.56,
      );

    if (!dashed) {
      canvas.drawPath(path, paint);
    } else {
      const dashLength = 5.0;
      const gapLength = 5.0;
      for (final metric in path.computeMetrics()) {
        double distance = 0;
        while (distance < metric.length) {
          final end = (distance + dashLength).clamp(0.0, metric.length);
          canvas.drawPath(metric.extractPath(distance, end), paint);
          distance += dashLength + gapLength;
        }
      }
    }

    _drawPlusNode(canvas, Offset(size.width * 0.24, size.height * 0.43));
    _drawPlusNode(canvas, Offset(size.width * 0.76, size.height * 0.36));
  }

  void _drawPlusNode(Canvas canvas, Offset center) {
    const r = 8.0;
    final fill = Paint()..color = KostaraColors.warmIvory;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, r, fill);
    canvas.drawCircle(center, r, stroke);

    canvas.drawLine(
      Offset(center.dx - 3.2, center.dy),
      Offset(center.dx + 3.2, center.dy),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 3.2),
      Offset(center.dx, center.dy + 3.2),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.dashed != dashed;
  }
}
