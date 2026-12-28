import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The dark between two places. While the game loads or a table is laid, a fuse
/// burns across it.
class Curtain extends StatefulWidget {
  /// 0..1 while there is something to wait for, or null.
  final double? progress;
  final Widget child;
  const Curtain({super.key, required this.progress, required this.child});

  @override
  State<Curtain> createState() => CurtainState();
}

class CurtainState extends State<Curtain> with TickerProviderStateMixin {
  late final _dark = AnimationController(vsync: this, value: 1);
  late final Ticker _clock = createTicker(_burn);
  final _fuse = _Fuse();
  Duration _last = Duration.zero;

  /// Whoever touches the glass now touches what is under it.
  bool _through = false;

  @override
  void initState() {
    super.initState();
    if (widget.progress != null) _clock.start();
  }

  @override
  void didUpdateWidget(Curtain oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = widget.progress, before = oldWidget.progress;
    if (now == null || before != null && now >= before) return;
    // Another cord. One that burns in no time is not worth showing.
    _fuse.light(after: .3);
    if (_clock.isActive) return;
    _last = Duration.zero;
    _clock.start();
  }

  void _burn(Duration t) {
    final passed = (t - _last).inMicroseconds / 1e6;
    _last = t;
    // The spark runs after the loading, never jumps.
    final want = widget.progress ?? 1;
    _fuse.step(passed, _fuse.burnt + (want - _fuse.burnt) * (1 - exp(-min(passed, .05) * 7)));
    if (_dark.value == 0) _clock.stop();
  }

  Future<void> close({bool slow = false}) {
    setState(() => _through = false);
    return _dark.animateTo(1, duration: Duration(milliseconds: slow ? 420 : 170), curve: Curves.easeIn);
  }

  /// With [touch] fingers go through it from now on. Otherwise they wait for the
  /// light: two quick taps on a button would press another on the next screen.
  Future<void> open({bool slow = false, bool touch = false}) async {
    setState(() => _through = touch);
    // Whoever saw it burn sees it get to the end.
    if (widget.progress == null && _clock.isActive && _fuse.time > 0) await Future<void>.delayed(const Duration(milliseconds: 260));
    if (mounted) await _dark.animateTo(0, duration: Duration(milliseconds: slow ? 700 : 320), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _dark.dispose();
    _clock.dispose();
    _fuse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      AnimatedBuilder(
        animation: _dark,
        builder: (context, child) => _dark.value == 0
            ? const SizedBox.shrink()
            : IgnorePointer(
                ignoring: _through,
                child: Opacity(
                  opacity: _dark.value,
                  child: ColoredBox(color: const Color(0xFF000000), child: _clock.isActive || widget.progress != null ? child : null),
                ),
              ),
        child: CustomPaint(painter: _FusePainter(_fuse), size: Size.infinite),
      ),
    ],
  );
}

class _Spark {
  Offset p, v;
  double life;
  final double full;
  _Spark(this.p, this.v, this.life) : full = life;
}

class _Fuse extends ChangeNotifier {
  /// [time] runs from when it can be seen.
  double burnt = 0, time = 0;
  final sparks = <_Spark>[];
  final _r = Random(3);

  void light({required double after}) {
    burnt = 0;
    time = -after;
    sparks.clear();
  }

  void step(double passed, double to) {
    final dt = min(passed, .05);
    burnt = to;
    time += passed;
    for (final s in sparks) {
      s.life -= dt;
      s.p += s.v * dt;
      s.v += Offset(0, 260 * dt);
    }
    sparks.removeWhere((s) => s.life <= 0);
    for (var i = 0; i < 2 && burnt < .995 && time > 0; i++) {
      final a = -pi / 2 + (_r.nextDouble() - .5) * 2.6, v = 30 + _r.nextDouble() * 130;
      sparks.add(_Spark(Offset.zero, Offset(cos(a), sin(a)) * v, .2 + _r.nextDouble() * .5));
    }
    notifyListeners();
  }
}

/// A cord hanging in the dark: grey ash behind the spark, twine ahead of it.
class _FusePainter extends CustomPainter {
  final _Fuse f;
  _FusePainter(this.f) : super(repaint: f);

  @override
  void paint(Canvas canvas, Size size) {
    final seen = (f.time / .3).clamp(0.0, 1.0);
    if (seen == 0) return;
    if (seen < 1) canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, seen));
    _cord(canvas, size);
    if (seen < 1) canvas.restore();
  }

  void _cord(Canvas canvas, Size size) {
    final k = size.shortestSide / 1000, w = 560 * k, y = size.height * .5;
    Offset at(double t) => Offset(size.width / 2 + (t - .5) * w, y + sin(t * pi) * 26 * k);
    Path cord(double a, double b) {
      final p = Path()..moveTo(at(a).dx, at(a).dy);
      for (var i = 1; i <= 24; i++) {
        final q = at(a + (b - a) * i / 24);
        p.lineTo(q.dx, q.dy);
      }
      return p;
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 7 * k;
    final b = f.burnt.clamp(0.0, 1.0);
    if (b < 1) {
      canvas.drawPath(cord(b, 1), line..color = const Color(0xFF6E5434));
      canvas.drawPath(
        cord(b, 1),
        line
          ..strokeWidth = 2 * k
          ..color = const Color(0xFFB08D58),
      );
    }
    if (b > .01) {
      canvas.drawPath(
        cord(0, b),
        line
          ..strokeWidth = 3 * k
          ..color = const Color(0xFF241B16),
      );
    }
    if (b >= .998) return;
    final tip = at(b), glow = 74 * k * (1 + .12 * sin(f.time * 31) + .08 * sin(f.time * 53));
    canvas.drawCircle(
      tip,
      glow,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(tip, glow, const [Color(0xFFFFF3D0), Color(0x99FF9A3C), Color(0x22FF5A1A), Color(0x00000000)], const [0, .12, .45, 1]),
    );
    for (final s in f.sparks) {
      final l = s.life / s.full, p = tip + s.p * k * 2.2;
      canvas.drawLine(
        p,
        p - s.v * .022 * k * 2.2,
        Paint()
          ..blendMode = BlendMode.plus
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.6 * k
          ..color = Color.fromRGBO(255, 150 + (90 * l).round(), 70, l),
      );
    }
  }

  @override
  bool shouldRepaint(_FusePainter old) => old.f != f;
}
