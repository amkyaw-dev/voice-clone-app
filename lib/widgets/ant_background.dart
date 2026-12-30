import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Ant trail drawn behind every page: ants wander, stop to rest and start
/// again, so the motion never turns into a constant loop.
class AntBackground extends StatefulWidget {
  const AntBackground({super.key, this.count = 9});
  final int count;

  @override
  State<AntBackground> createState() => _AntBackgroundState();
}

class _AntBackgroundState extends State<AntBackground>
    with SingleTickerProviderStateMixin {
  final math.Random _rng = math.Random(11);
  final List<_Ant> _ants = <_Ant>[];
  final ValueNotifier<int> _repaint = ValueNotifier<int>(0);
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _elapsed = 0;
  double _sincePaint = 0;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _seed(Size size) {
    _ants
      ..clear()
      ..addAll(List<_Ant>.generate(widget.count, (int i) {
        return _Ant(
          x: size.width * (0.12 + _rng.nextDouble() * 0.76),
          y: size.height * (0.10 + _rng.nextDouble() * 0.80),
          heading: _rng.nextDouble() * math.pi * 2,
          size: 20 + _rng.nextDouble() * 6,
          cruise: 26 + _rng.nextDouble() * 26,
          opacity: 0.18 + _rng.nextDouble() * 0.12,
          seed: _rng.nextDouble() * 100,
          walkTime: 2.5 + _rng.nextDouble() * 4,
        );
      }));
  }

  void _onTick(Duration elapsed) {
    final double dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    if (_size == Size.zero) return;
    _elapsed += dt;
    final double t = _elapsed;

    for (final _Ant a in _ants) {
      if (a.restTime > 0) {
        a.restTime -= dt;
        a.speed = _approach(a.speed, 0, dt * 40);
        a.phase += dt * 2.2;
        if (a.restTime <= 0) {
          a.walkTime = 2.5 + _rng.nextDouble() * 4.5;
          a.heading += (_rng.nextDouble() - 0.5) * 1.7;
        }
      } else {
        a.walkTime -= dt;
        a.speed = _approach(a.speed, a.cruise, dt * 34);
        final double drift = math.sin(t * 0.55 + a.seed) * 0.34 +
            math.sin(t * 1.47 + a.seed * 2.3) * 0.16;
        a.heading += drift * dt * (0.4 + a.speed / a.cruise);
        a.phase += dt * a.speed * 0.55;
        if (a.walkTime <= 0) {
          a.restTime = 0.5 + _rng.nextDouble() * 1.1;
        }
      }

      const double margin = 34;
      if (a.x < margin) a.heading = _turnToward(a.heading, 0, dt * 2.4);
      if (a.x > _size.width - margin) {
        a.heading = _turnToward(a.heading, math.pi, dt * 2.4);
      }
      if (a.y < margin)
        a.heading = _turnToward(a.heading, math.pi / 2, dt * 2.4);
      if (a.y > _size.height - margin) {
        a.heading = _turnToward(a.heading, -math.pi / 2, dt * 2.4);
      }

      a.x += math.cos(a.heading) * a.speed * dt;
      a.y += math.sin(a.heading) * a.speed * dt;
      a.x = a.x.clamp(14.0, _size.width - 14);
      a.y = a.y.clamp(14.0, _size.height - 14);
    }
    // Cap the repaint to 30 fps: the walk is slow, and a full-screen repaint
    // every vsync is what made the background feel heavy on phones.
    _sincePaint += dt;
    if (_sincePaint >= 1 / 30) {
      _sincePaint = 0;
      _repaint.value++;
    }
  }

  static double _approach(double value, double target, double step) {
    if (value < target) return math.min(target, value + step);
    if (value > target) return math.max(target, value - step);
    return target;
  }

  static double _turnToward(double from, double to, double step) {
    final double delta = math.atan2(math.sin(to - from), math.cos(to - from));
    if (delta.abs() <= step) return to;
    return from + delta.sign * step;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = constraints.biggest;
        if (size != _size && size.isFinite && size.width > 0) {
          _size = size;
          _seed(size);
        }
        return RepaintBoundary(
          child: CustomPaint(
            painter: _AntPainter(ants: _ants, repaint: _repaint),
            size: Size.infinite,
          ),
        );
      },
    );
  }
}

class _Ant {
  _Ant({
    required this.x,
    required this.y,
    required this.heading,
    required this.size,
    required this.cruise,
    required this.opacity,
    required this.seed,
    required this.walkTime,
  });

  double x;
  double y;
  double heading;
  double speed = 0;
  double phase = 0;
  double walkTime;
  double restTime = 0;
  final double size;
  final double cruise;
  final double opacity;
  final double seed;
}

class _AntPainter extends CustomPainter {
  _AntPainter({required this.ants, required Listenable repaint})
      : super(repaint: repaint);
  final List<_Ant> ants;

  @override
  void paint(Canvas canvas, Size size) {
    for (final _Ant a in ants) {
      canvas.save();
      canvas.translate(a.x, a.y);
      canvas.rotate(a.heading + math.pi / 2);
      final double scale = a.size / 104;
      canvas.scale(scale);
      canvas.translate(0, math.sin(a.phase * 2) * 1.4);
      drawAnt(canvas, Colors.white.withOpacity(a.opacity), a.phase);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _AntPainter oldDelegate) => false;
}

/// Ant silhouette matching the studio logo: hexagon head / thorax / abdomen,
/// two bent antennae and three pairs of bent legs.
void drawAnt(Canvas canvas, Color color, [double phase = 0]) {
  final Paint fill = Paint()
    ..color = color
    ..style = PaintingStyle.fill;
  final Paint stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // Head, thorax, abdomen
  canvas.drawPath(_hex(0, -28, 11, 14), fill);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(-8, -12, 8, 12),
      const Radius.circular(7),
    ),
    fill,
  );
  canvas.drawPath(_hex(0, 30, 14, 18), fill);

  // Antennae
  _wobble(canvas, const Offset(4, -38), phase * 1.5, 0.10, () {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(5, -11)
        ..lineTo(5, -25),
      stroke,
    );
  });
  canvas.save();
  canvas.translate(0, 0);
  canvas.scale(-1, 1);
  _wobble(canvas, const Offset(4, -38), phase * 1.5 + 0.8, 0.10, () {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(5, -11)
        ..lineTo(5, -25),
      stroke,
    );
  });
  canvas.restore();

  // Legs: three pairs, alternating swing
  const List<List<Offset>> legs = <List<Offset>>[
    <Offset>[Offset(9, -7), Offset(20, -6)],
    <Offset>[Offset(10, 1), Offset(22, 6)],
    <Offset>[Offset(9, 9), Offset(19, 18)],
  ];
  for (int i = 0; i < legs.length; i++) {
    final List<Offset> leg = legs[i];
    final double swing = math.sin(phase * 2 + i * 2.1) * 0.32;
    _wobble(canvas, Offset(6, -8 + i * 8), -swing, 0.0, () {
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(leg[0].dx, leg[0].dy)
          ..lineTo(leg[1].dx, leg[1].dy),
        stroke,
      );
    });
    canvas.save();
    canvas.scale(-1, 1);
    _wobble(canvas, Offset(6, -8 + i * 8), swing, 0.0, () {
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(leg[0].dx, leg[0].dy)
          ..lineTo(leg[1].dx, leg[1].dy),
        stroke,
      );
    });
    canvas.restore();
  }
}

void _wobble(
  Canvas canvas,
  Offset pivot,
  double angle,
  double extra,
  VoidCallback draw,
) {
  canvas.save();
  canvas.translate(pivot.dx, pivot.dy);
  canvas.rotate(angle + extra);
  draw();
  canvas.restore();
}

Path _hex(double cx, double cy, double halfW, double halfH) {
  return Path()
    ..moveTo(cx, cy - halfH)
    ..lineTo(cx + halfW, cy - halfH * 0.45)
    ..lineTo(cx + halfW, cy + halfH * 0.45)
    ..lineTo(cx, cy + halfH)
    ..lineTo(cx - halfW, cy + halfH * 0.45)
    ..lineTo(cx - halfW, cy - halfH * 0.45)
    ..close();
}
