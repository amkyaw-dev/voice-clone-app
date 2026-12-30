import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../state.dart';
import '../theme.dart';

/// Get Started screen on Android/iOS: the provider's intro motion file
/// (`assets/intro_motion.html`) plays full-bleed in clean mode behind the
/// Flutter Get Started pill.
Widget build(BuildContext context, StudioState state) {
  if (Platform.isAndroid || Platform.isIOS) {
    return _MotionIntro(state: state);
  }
  return _IoOnboarding(state: state);
}

class _MotionIntro extends StatefulWidget {
  const _MotionIntro({required this.state});
  final StudioState state;

  @override
  State<_MotionIntro> createState() => _MotionIntroState();
}

class _MotionIntroState extends State<_MotionIntro> {
  late final WebViewController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF050506))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _ready = true);
          },
        ),
      )
      ..loadFlutterAsset('assets/intro_motion.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050506),
      body: Center(
        child: SizedBox(
          width: 430,
          child: Stack(
            fit: StackFit.expand,
            children: [
              WebViewWidget(controller: _controller),
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _ready ? 0 : 1,
                  duration: const Duration(milliseconds: 400),
                  child: const ColoredBox(color: Color(0xFF050506)),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: PillButton(
                      label: widget.state.t('onboarding.start'),
                      icon: Icons.arrow_forward_rounded,
                      onTap: widget.state.finishOnboarding,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Native fallback used on desktop builds where no WebView is available.
class _IoOnboarding extends StatefulWidget {
  const _IoOnboarding({required this.state});
  final StudioState state;

  @override
  State<_IoOnboarding> createState() => _IoOnboardingState();
}

class _IoOnboardingState extends State<_IoOnboarding>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 430,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _wave,
                    builder: (context, _) => CustomPaint(
                      painter: _WavePainter(phase: _wave.value),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Spacer(flex: 2),
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [C.oceanDeep, C.ocean],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                                color: C.ocean.withOpacity(0.35),
                                blurRadius: 40),
                          ],
                        ),
                        child: Icon(Icons.graphic_eq_rounded,
                            size: 50, color: C.text),
                      ),
                      const SizedBox(height: 24),
                      Text('ANT Studio App',
                          style: TextStyle(
                              fontSize: 30, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text(
                        widget.state.t('onboarding.sub'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 14, color: C.muted, height: 1.5),
                      ),
                      const Spacer(),
                      PillButton(
                        label: widget.state.t('onboarding.start'),
                        icon: Icons.arrow_forward_rounded,
                        onTap: widget.state.finishOnboarding,
                      ),
                      const Spacer(flex: 1),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({required this.phase});
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    const int bars = 26;
    final double step = size.width / bars;
    final Paint paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = step * 0.35;

    for (int i = 0; i < bars; i++) {
      final double t = i / bars;
      final double wave = math.sin((t * 2 * math.pi) + phase * 2 * math.pi);
      final double h = (0.10 + (wave + 1) / 2 * 0.28) * size.height;
      paint.color = Color.lerp(C.oceanDeep, C.ocean, t)!.withOpacity(0.16);
      final double x = step * (i + 0.5);
      canvas.drawLine(
        Offset(x, size.height / 2 - h / 2),
        Offset(x, size.height / 2 + h / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.phase != phase;
}
