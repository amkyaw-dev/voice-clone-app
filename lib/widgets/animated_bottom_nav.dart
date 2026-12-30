import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'ant_mark.dart';

/// Figma-style animated bottom bar: the selected slot lifts out of the bar as
/// a floating ant badge while the bar's notch slides along with it.
class AnimatedBottomNav extends StatefulWidget {
  const AnimatedBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.icons,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<IconData> icons;

  static const Color accent = Color(0xFFB4FF39);

  @override
  State<AnimatedBottomNav> createState() => _AnimatedBottomNavState();
}

class _AnimatedBottomNavState extends State<AnimatedBottomNav>
    with SingleTickerProviderStateMixin {
  static const double _barTop = 34;
  static const double _barHeight = 62;
  static const double _badgeRadius = 23;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  late double _from = widget.index.toDouble();
  late double _to = _from;

  @override
  void didUpdateWidget(covariant AnimatedBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _from = _lerp(Curves.easeOutCubic.transform(_controller.value));
      _to = widget.index.toDouble();
      _controller.forward(from: 0);
    }
  }

  double _lerp(double t) => _from + (_to - _from) * t;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: SizedBox(
        height: _barTop + _barHeight,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            final int count = widget.icons.length;
            return AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) {
                final double raw = _controller.value;
                final double notchX =
                    width * (_lerp(Curves.easeOutCubic.transform(raw)) + 0.5) / count;
                final double badgeX =
                    width * (_lerp(Curves.easeOutBack.transform(raw)) + 0.5) / count;
                final double pop = 1 + 0.10 * math.sin(math.pi * raw);

                return Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _barTop,
                      height: _barHeight,
                      child: CustomPaint(
                        painter: _NavBarPainter(
                          notchX: notchX,
                          color: C.card,
                          border: C.stroke,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _barTop,
                      height: _barHeight,
                      child: Row(
                        children: <Widget>[
                          for (int i = 0; i < count; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.onChanged(i),
                                child: Center(
                                  child: Icon(
                                    widget.icons[i],
                                    size: 23,
                                    color: i == widget.index
                                        ? (C.isDay
                                            ? const Color(0xFF4E9A00)
                                            : AnimatedBottomNav.accent)
                                        : C.muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: badgeX - _badgeRadius,
                      top: _barTop - 4 - _badgeRadius,
                      width: _badgeRadius * 2,
                      height: _badgeRadius * 2,
                      child: Transform.scale(
                        scale: pop,
                        child: const _AntBadge(),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _AntBadge extends StatelessWidget {
  const _AntBadge();

  @override
  Widget build(BuildContext context) {
    const Color accent = AnimatedBottomNav.accent;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF101114),
        border: Border.all(color: accent, width: 2.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withOpacity(0.32),
            blurRadius: 14,
            spreadRadius: 1,
          ),
          const BoxShadow(
            color: Color(0x59000000),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipOval(
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: CustomPaint(
            painter: _AntBadgePainter(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _AntBadgePainter extends CustomPainter {
  const _AntBadgePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + size.height * 0.02);
    canvas.scale(size.width / 150 * 0.82);
    paintAntMark(canvas, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AntBadgePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _NavBarPainter extends CustomPainter {
  const _NavBarPainter({
    required this.notchX,
    required this.color,
    required this.border,
  });

  final double notchX;
  final Color color;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    const double radius = 30;
    const double halfWidth = 34;
    const double depth = 28;

    final RRect bar = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(radius),
    );
    final double x = notchX;
    final Path valley = Path()
      ..moveTo(x - halfWidth, -26)
      ..lineTo(x - halfWidth, 0)
      ..cubicTo(x - halfWidth * 0.50, 0, x - halfWidth * 0.56, depth, x, depth)
      ..cubicTo(x + halfWidth * 0.56, depth, x + halfWidth * 0.50, 0, x + halfWidth, 0)
      ..lineTo(x + halfWidth, -26)
      ..close();

    final Path shape = Path.combine(
      PathOperation.difference,
      Path()..addRRect(bar),
      valley,
    );

    canvas.drawPath(
      shape.shift(const Offset(0, 7)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawPath(shape, Paint()..color = color);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(covariant _NavBarPainter oldDelegate) =>
      oldDelegate.notchX != notchX ||
      oldDelegate.color != color ||
      oldDelegate.border != border;
}
