import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../stage/assets.dart';

/// The stub of a candle of the house: the shortest one of the table in blue wax, under
/// the fire the house plays with. [flare] goes from 0, burning in peace, to 1.
class HouseCandle extends StatefulWidget {
  final GameAssets assets;
  final double flare;
  const HouseCandle({super.key, required this.assets, this.flare = 0});

  @override
  State<HouseCandle> createState() => _HouseCandleState();
}

class _HouseCandleState extends State<HouseCandle> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier(0.0);
  late final _clock = createTicker((t) => _time.value = t.inMicroseconds / 1e6)..start();

  @override
  void initState() {
    super.initState();
    _clock;
  }

  @override
  void dispose() {
    _clock.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: _StubPainter(widget.assets, _time, widget.flare)));
}

class _StubPainter extends CustomPainter {
  final GameAssets a;
  final ValueNotifier<double> time;
  final double flare;
  _StubPainter(this.a, this.time, this.flare) : super(repaint: time);

  /// Pale wax to blue: only how light it was stays, times [k].
  static ColorFilter _blue(double k) => ColorFilter.matrix([
    for (final to in const [.30, .47, 1.0]) ...[.30 * to * k, .59 * to * k, .11 * to * k, 0, 0],
    0, 0, 0, 1, 0, //
  ]);
  static final _wax = _blue(1.05), _lit = _blue(1.5);

  @override
  void paint(Canvas c, Size size) {
    if (a.bare) return;
    const name = 'candle_c';
    final t = time.value, m = a.candle(name), wick = Offset(m.wick.dx * size.width, m.wick.dy * size.height), foot = Offset(size.width * .5, size.height * .9);
    final power = (.9 + .12 * noise1(t * 6, 35)) * (1 + .75 * flare), glow = Paint()..blendMode = BlendMode.plus;

    // On the table around it: its shadow, and its light over that.
    c.save();
    c.translate(foot.dx, foot.dy);
    c.scale(1, .42);
    c.drawCircle(Offset.zero, size.width * .62, Paint()..shader = ui.Gradient.radial(Offset.zero, size.width * .62, const [Color(0xE6030102), Color(0xBF030102), Color(0x00030102)], const [0, .6, 1]));
    c.restore();
    for (final (at, r, k) in [(foot, size.width * 1.9, .34), (wick, size.width * 1.25, .3)]) {
      c.drawCircle(at, r, glow..shader = ui.Gradient.radial(at, r, [Color.fromRGBO(62, 120, 255, math.min(1, k * power)), Color.fromRGBO(30, 75, 214, k * .3), const Color(0x001E4BD6)], const [0, .42, 1]));
    }
    final to = Offset.zero & size;
    void wax(String k, Paint p) {
      final image = a.image(k);
      c.drawImageRect(image, Offset.zero & Size(image.width.toDouble(), image.height.toDouble()), to, p..filterQuality = FilterQuality.medium);
    }

    wax(name, Paint()..colorFilter = _wax);
    wax('${name}_glow', Paint()
      ..colorFilter = _lit
      ..blendMode = BlendMode.plus
      ..color = Color.fromRGBO(0, 0, 0, math.min(1, .8 * power)));

    const fire = Size(250, 330);
    final k = size.width / 96 * .86;
    c
      ..save()
      ..translate(wick.dx - fire.width * .5 * k, wick.dy - fire.height * .72 * k)
      ..scale(k);
    final sh = a.fx('flame');
    for (final (i, v) in [fire.width, fire.height, t, .37, power, 0.0, 1.0, 1.0].indexed) {
      sh.setFloat(i, v);
    }
    c
      ..drawRect(Offset.zero & fire, Paint()..shader = sh)
      ..restore();
  }

  @override
  bool shouldRepaint(_StubPainter old) => old.flare != flare || old.a != a;
}
