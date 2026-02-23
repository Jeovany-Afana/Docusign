// lib/widgets/signature_canvas.dart
import 'package:flutter/material.dart';

class SignatureCanvas extends StatelessWidget {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final double strokeWidth;
  final Color strokeColor;
  final Function(Offset) onStrokeStart;
  final Function(Offset) onStrokeUpdate;
  final VoidCallback onStrokeEnd;

  const SignatureCanvas({
    super.key,
    required this.strokes,
    required this.currentStroke,
    required this.strokeWidth,
    required this.strokeColor,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) => onStrokeStart(details.localPosition),
      onPanUpdate: (details) => onStrokeUpdate(details.localPosition),
      onPanEnd: (_) => onStrokeEnd(),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _SignaturePainter(
            strokes: strokes,
            currentStroke: currentStroke,
            strokeWidth: strokeWidth,
            strokeColor: strokeColor,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final double strokeWidth;
  final Color strokeColor;

  _SignaturePainter({
    required this.strokes,
    required this.currentStroke,
    required this.strokeWidth,
    required this.strokeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Dessine les traits terminés
    for (final stroke in strokes) {
      _drawSmoothStroke(canvas, stroke, paint);
    }

    // Dessine le trait en cours
    if (currentStroke.isNotEmpty) {
      _drawSmoothStroke(canvas, currentStroke, paint);
    }
  }

  void _drawSmoothStroke(Canvas canvas, List<Offset> points, Paint paint) {
    if (points.isEmpty) return;

    if (points.length == 1) {
      canvas.drawCircle(points.first, strokeWidth / 2, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
      return;
    }

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      if (i < points.length - 1) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midPoint = Offset(
          (p0.dx + p1.dx) / 2,
          (p0.dy + p1.dy) / 2,
        );
        path.quadraticBezierTo(p0.dx, p0.dy, midPoint.dx, midPoint.dy);
      } else {
        path.lineTo(points[i].dx, points[i].dy);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SignaturePainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.currentStroke != currentStroke ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.strokeColor != strokeColor;
  }
}