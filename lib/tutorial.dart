import 'dart:async';

import 'package:flutter/material.dart';

import 'state.dart';

/// Anchors the first-run tutorial can spotlight.
class TutorialKeys {
  static final GlobalKey homeDownloader = GlobalKey();
  static final GlobalKey homeTts = GlobalKey();
  static final GlobalKey homeClone = GlobalKey();
  static final GlobalKey bottomNav = GlobalKey();
  static final GlobalKey downloaderInput = GlobalKey();
  static final GlobalKey ttsGenerate = GlobalKey();
  static final GlobalKey moreList = GlobalKey();
}

class TutorialStep {
  const TutorialStep({
    this.key,
    this.tab = 0,
    required this.title,
    required this.body,
  });

  /// Widget spotlighted for this step; `null` shows a centred card.
  final GlobalKey? key;
  final int tab;
  final String title;
  final String body;
}

final List<TutorialStep> kTutorialSteps = <TutorialStep>[
  TutorialStep(
    key: TutorialKeys.homeDownloader,
    title: 'Video Downloader',
    body:
        'TikTok သို့မဟုတ် YouTube link ထည့်ပြီး video / audio / subtitle ကို save လုပ်ပါ။',
  ),
  TutorialStep(
    key: TutorialKeys.homeTts,
    title: 'Text To Speech',
    body: 'မြန်မာစာသားရိုက်ထည့်ပြီး ဖုန်းရဲ့ TTS voice နဲ့ အသံဖိုင် ထုတ်ပါ။',
  ),
  TutorialStep(
    key: TutorialKeys.homeClone,
    title: 'Voice Clone',
    body: 'Reference အသံ တင်ပြီး sample အသံ ထုတ်နိုင်ပါတယ်။',
  ),
  TutorialStep(
    key: TutorialKeys.bottomNav,
    title: 'Navigation',
    body:
        'အောက်ဘား ၅ ခုနဲ့ Downloader, TTS, Clone, More ကို အလွယ်တကူ ပြောင်းနိုင်ပါတယ်။',
  ),
  TutorialStep(
    key: TutorialKeys.downloaderInput,
    tab: 1,
    title: 'Link ထည့်ရန်',
    body:
        'Link ကို ဒီနေရာမှာ paste လုပ်ပါ။ TikTok short link ကိုလည်း လက်ခံပါတယ်။',
  ),
  TutorialStep(
    key: TutorialKeys.ttsGenerate,
    tab: 2,
    title: 'အသံထုတ်ရန်',
    body:
        'စာသားရိုက်ပြီး Generate နှိပ်ပါ။ ထွက်လာတဲ့ ဖိုင်ကို နားထောင်နိုင်ပါတယ်။',
  ),
  TutorialStep(
    key: TutorialKeys.moreList,
    tab: 4,
    title: 'More',
    body: 'Projects, Settings, Model Weights နဲ့ Help ကို ဒီကနေ ဝင်နိုင်ပါတယ်။',
  ),
  TutorialStep(
    title: 'အဆင်သင့်ဖြစ်ပါပြီ',
    body:
        'Try နှိပ်ပြီး Downloader မှာ စတင်စမ်းကြည့်ပါ။ End နှိပ်ရင် ပြန်ရပါမယ်။',
  ),
];

/// First-run walkthrough: dims the screen, spotlights one UI target at a time
/// with a moving highlight ring and advances with Continue.
class TutorialOverlay extends StatefulWidget {
  const TutorialOverlay({super.key, required this.state});

  final StudioState state;

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay> {
  final GlobalKey _box = GlobalKey();
  Rect _target = Rect.zero;
  int _resolving = -1;
  Timer? _resolveTimer;

  @override
  void initState() {
    super.initState();
    _scheduleResolve();
  }

  @override
  void didUpdateWidget(covariant TutorialOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleResolve();
  }

  TutorialStep get _step => kTutorialSteps[
      widget.state.tutorialStep.clamp(0, kTutorialSteps.length - 1)];

  /// Switches to the step's tab, then re-measures the target once the page
  /// animation has settled.
  void _scheduleResolve() {
    if (_resolving == widget.state.tutorialStep) return;
    _resolving = widget.state.tutorialStep;
    _resolveTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final TutorialStep step = _step;
      if (widget.state.tab != step.tab) {
        widget.state.go(step.tab);
        _resolveTimer = Timer(const Duration(milliseconds: 420), () {
          if (mounted) setState(() {});
        });
      } else {
        _resolveTimer = Timer(const Duration(milliseconds: 80), () {
          if (mounted) setState(() {});
        });
      }
    });
  }

  @override
  void dispose() {
    _resolveTimer?.cancel();
    super.dispose();
  }

  Rect _measure() {
    final GlobalKey? key = _step.key;
    final BuildContext? mine = _box.currentContext;
    final BuildContext? target = key?.currentContext;
    if (key == null || mine == null || target == null) return Rect.zero;
    final RenderBox? box = mine.findRenderObject() as RenderBox?;
    final RenderBox? other = target.findRenderObject() as RenderBox?;
    if (box == null || other == null || !other.hasSize) return Rect.zero;
    final Offset topLeft = box.globalToLocal(other.localToGlobal(Offset.zero));
    return (topLeft & other.size).inflate(6);
  }

  void _next() {
    final StudioState s = widget.state;
    if (s.tutorialStep >= kTutorialSteps.length - 1) {
      s.endTutorial();
      return;
    }
    s.tutorialStep++;
    _resolving = -1;
    s.notifyListeners();
  }

  void _tryIt() {
    widget.state.endTutorial();
    widget.state.go(1);
  }

  @override
  Widget build(BuildContext context) {
    final Rect measured = _measure();
    if (measured != _target) {
      _target = measured;
    }
    final TutorialStep step = _step;
    final bool last = widget.state.tutorialStep >= kTutorialSteps.length - 1;

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size screen = constraints.biggest;
          const double cardWidth = 320;
          final double cardLeft = ((screen.width - cardWidth) / 2).clamp(
              8.0, (screen.width - cardWidth - 8).clamp(0.0, double.infinity));
          double cardTop;
          if (_target == Rect.zero) {
            cardTop = screen.height * 0.34;
          } else if (_target.bottom + 250 < screen.height) {
            cardTop = _target.bottom + 20;
          } else {
            cardTop = (_target.top - 250).clamp(8.0, screen.height - 230);
          }
          return Stack(
            key: _box,
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: _Spotlight(rect: _target),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                left: cardLeft,
                top: cardTop,
                width: cardWidth,
                child: _TutorialCard(
                  step: widget.state.tutorialStep + 1,
                  total: kTutorialSteps.length,
                  title: step.title,
                  body: step.body,
                  last: last,
                  onEnd: widget.state.endTutorial,
                  onNext: last ? _tryIt : _next,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Soft card that carries the lesson text and the Continue / Try controls.
class _TutorialCard extends StatelessWidget {
  const _TutorialCard({
    required this.step,
    required this.total,
    required this.title,
    required this.body,
    required this.last,
    required this.onEnd,
    required this.onNext,
  });

  final int step;
  final int total;
  final String title;
  final String body;
  final bool last;
  final VoidCallback onEnd;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    const Color accent = Color(0xFFB4FF39);
    return Material(
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF191B1F), Color(0xFF111214)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x73000000),
              blurRadius: 38,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$step / $total',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: accent,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onEnd,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF82878F),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                    shape: const StadiumBorder(),
                  ).copyWith(
                    overlayColor: WidgetStateProperty.all(
                      Colors.white.withOpacity(0.06),
                    ),
                    textStyle: WidgetStateProperty.all(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  child: const Text('End'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.35,
                letterSpacing: 0.2,
                color: Color(0xFFEDEEF0),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(
                fontSize: 13.2,
                height: 1.78,
                letterSpacing: 0.1,
                fontWeight: FontWeight.w400,
                color: Color(0xFF9EA3AD),
              ),
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: accent.withOpacity(0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FilledButton(
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: const Color(0xFF0B0C0E),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 26, vertical: 12),
                    minimumSize: const Size(0, 42),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  child: Text(last ? 'Try' : 'Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrim with a moving cut-out plus a pulsing ring around the target.
///
/// The pulse is sampled at [pulseFps] and painted on its own small layer, so
/// only the ring's bounding box repaints rather than the whole screen on every
/// vsync. The scrim repaints only while the cut-out slides between steps.
class _Spotlight extends StatefulWidget {
  const _Spotlight({required this.rect});
  final Rect rect;

  @override
  State<_Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<_Spotlight>
    with SingleTickerProviderStateMixin {
  static const int pulseFps = 20;
  static const int pulsePeriodMs = 1300;

  final ValueNotifier<double> _pulse = ValueNotifier<double>(0);
  Timer? _pulseTimer;

  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  late Rect _from = widget.rect;
  late Rect _to = widget.rect;

  @override
  void initState() {
    super.initState();
    _pulseTimer = Timer.periodic(
      const Duration(milliseconds: 1000 ~/ pulseFps),
      (Timer _) {
        if (!mounted || widget.rect == Rect.zero) return;
        _pulse.value =
            (DateTime.now().millisecondsSinceEpoch % pulsePeriodMs) /
                pulsePeriodMs;
      },
    );
  }

  @override
  void didUpdateWidget(covariant _Spotlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rect != widget.rect) {
      _from =
          Rect.lerp(_from, _to, Curves.easeOutCubic.transform(_move.value))!;
      _to = widget.rect;
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    _pulse.dispose();
    _move.dispose();
    super.dispose();
  }

  Rect get _current => _from == _to
      ? _to
      : Rect.lerp(_from, _to, Curves.easeOutCubic.transform(_move.value))!;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _move,
      builder: (BuildContext context, Widget? _) {
        final Rect rect = _current;
        final bool hasSpot = widget.rect != Rect.zero && !rect.isEmpty;
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ScrimPainter(rect: rect, hasSpot: hasSpot),
                ),
              ),
            ),
            if (hasSpot)
              Positioned.fromRect(
                rect: rect.inflate(_RingPainter.maxSpread),
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (BuildContext context, Widget? _) => CustomPaint(
                      painter: _RingPainter(size: rect.size, pulse: _pulse.value),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter({required this.rect, required this.hasSpot});
  final Rect rect;
  final bool hasSpot;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint scrim = Paint()..color = const Color(0x9E000000);
    if (!hasSpot || rect.isEmpty) {
      canvas.drawRect(Offset.zero & size, scrim);
      return;
    }
    final RRect hole = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    final Path path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(hole)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, scrim);
  }

  @override
  bool shouldRepaint(covariant _ScrimPainter old) =>
      old.rect != rect || old.hasSpot != hasSpot;
}

/// Paints only the highlight ring, in a layer sized to
/// `rect.inflate(maxSpread)` so the pulse never dirties the full screen.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.size, required this.pulse});
  static const double maxSpread = 16;
  final Size size;
  final double pulse;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final RRect hole = RRect.fromRectAndRadius(
      Rect.fromLTWH(maxSpread, maxSpread, size.width, size.height),
      const Radius.circular(18),
    );
    final double spread = 4 + 10 * pulse;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        hole.outerRect.inflate(spread),
        Radius.circular(18 + spread),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB4FF39).withOpacity(0.9 - pulse * 0.75),
    );
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFB4FF39),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.size != size || old.pulse != pulse;
}
