import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Symmetric ant mark used for the ANT Studio App launcher icon and logo.
///
/// Draws around the origin in a 150 x 150 unit box; scale the canvas before
/// calling.
void paintAntMark(Canvas canvas, Color color, {double phase = 0}) {
  final Paint fill = Paint()
    ..color = color
    ..style = PaintingStyle.fill;
  final Paint stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // Abdomen, thorax, head
  canvas.drawPath(_hexagon(const Offset(0, 34), 19, 24), fill);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(-10, -16, 10, 12),
      const Radius.circular(9),
    ),
    fill,
  );
  canvas.drawPath(_hexagon(const Offset(0, -36), 14, 16), fill);

  for (final double side in <double>[1, -1]) {
    canvas.save();
    canvas.scale(side, 1);
    _paintSide(canvas, stroke, phase * side);
    canvas.restore();
  }
}

void _paintSide(Canvas canvas, Paint stroke, double phase) {
  // Antenna: two straight segments with a bend, like the studio logo.
  canvas.drawPath(
    Path()
      ..moveTo(6, -48)
      ..lineTo(17, -66)
      ..lineTo(30, -74),
    stroke,
  );

  // Three legs: out from the thorax to a knee, then down and out.
  const List<List<Offset>> legs = <List<Offset>>[
    <Offset>[Offset(9, -14), Offset(30, -26), Offset(46, -18)],
    <Offset>[Offset(9, -4), Offset(34, -8), Offset(58, 22)],
    <Offset>[Offset(9, 6), Offset(30, 24), Offset(40, 52)],
  ];
  for (final List<Offset> leg in legs) {
    canvas.drawPath(
      Path()
        ..moveTo(leg[0].dx, leg[0].dy)
        ..lineTo(leg[1].dx, leg[1].dy)
        ..lineTo(leg[2].dx, leg[2].dy),
      stroke,
    );
  }
}

Path _hexagon(Offset center, double rx, double ry) {
  final Path path = Path();
  for (int i = 0; i < 6; i++) {
    final double a = -math.pi / 2 + i * math.pi / 3;
    final Offset p = center + Offset(math.cos(a) * rx, math.sin(a) * ry);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Small ant mark widget (the launcher icon's ant).
class AntMark extends StatelessWidget {
  const AntMark({super.key, required this.color, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _AntMarkPainter(color: color)),
    );
  }
}

class _AntMarkPainter extends CustomPainter {
  const _AntMarkPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 150);
    paintAntMark(canvas, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AntMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
