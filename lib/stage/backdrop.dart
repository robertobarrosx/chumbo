import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'assets.dart';

/// Which lights burn in the hero scene. Values ease towards their target.
class BackdropMood {
  final double lamp, near, far, red, dim;
  const BackdropMood({this.lamp = 1, this.near = 1, this.far = 1, this.red = 0, this.dim = 1});

  static const menu = BackdropMood();
  static const reading = BackdropMood(lamp: .42, near: .75, far: .5, dim: .62);

  /// Only the winner's candles are left. Player 0 sits on the near side.
  static BackdropMood victory(int winner) => winner == 0
      ? const BackdropMood(lamp: .22, near: 1.25, far: 0, dim: .8)
      : const BackdropMood(lamp: .22, near: 0, far: 1.4, dim: .8);

  static BackdropMood lerp(BackdropMood a, BackdropMood b, double t) => BackdropMood(
    lamp: ui.lerpDouble(a.lamp, b.lamp, t)!,
    near: ui.lerpDouble(a.near, b.near, t)!,
    far: ui.lerpDouble(a.far, b.far, t)!,
    red: ui.lerpDouble(a.red, b.red, t)!,
    dim: ui.lerpDouble(a.dim, b.dim, t)!,
  );
}

/// The living room behind every menu: light layers, candle flicker and a
/// parallax that follows the hand holding the phone.
class Backdrop extends StatefulWidget {
  final GameAssets assets;
  final BackdropMood mood;
  const Backdrop({super.key, required this.assets, this.mood = BackdropMood.menu});

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier(0.0);
  late final Ticker _ticker;
  late BackdropMood _now = const BackdropMood(lamp: 0, near: 0, far: 0, dim: 0);
  StreamSubscription<AccelerometerEvent>? _sensor;
  Offset _raw = Offset.zero, _rest = Offset.zero, _tilt = Offset.zero;
  bool _seen = false;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    if (!kIsWeb) {
      _sensor = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
        _raw = Offset(e.x, e.y) / 9.81;
        if (!_seen) _rest = _raw;
        _seen = true;
      }, onError: (_) {}, cancelOnError: true);
    }
  }

  void _tick(Duration t) {
    final dt = min((t - _last).inMicroseconds / 1e6, .05), time = t.inMicroseconds / 1e6;
    _last = t;
    _now = BackdropMood.lerp(_now, widget.mood, 1 - exp(-dt * 2.2));
    // The neutral pose drifts to wherever the phone is held.
    _rest += (_raw - _rest) * min(1, dt * .35);
    final drift = Offset(sin(time * .21), cos(time * .17)) * .16;
    final want = Offset((_raw.dx - _rest.dx).clamp(-.5, .5), (_rest.dy - _raw.dy).clamp(-.5, .5)) * 1.7 + drift;
    _tilt += (want - _tilt) * (1 - exp(-dt * 5));
    _frame.value = time;
  }

  @override
  void dispose() {
    _sensor?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: _BackdropPainter(this), size: Size.infinite));
}

class _BackdropPainter extends CustomPainter {
  final _BackdropState b;
  _BackdropPainter(this.b) : super(repaint: b._frame);

  double _flicker(double t, int seed) => .82 + .20 * noise1(t * 6.5, seed) + .08 * noise1(t * 17, seed + 1);

  @override
  void paint(Canvas canvas, Size size) {
    final a = b.widget.assets..newFrame(), t = b._frame.value, m = b._now;
    final img = a.image(GameAssets.menuLayers.first);
    final iw = img.width.toDouble(), ih = img.height.toDouble();
    // Cover fit with a little overscan, so parallax never shows an edge.
    final k = min(iw / size.width, ih / size.height) * .955;
    final w = size.width * k / iw, h = size.height * k / ih;
    final sh = a.fx('menu');
    var i = 0;
    void f(double v) => sh.setFloat(i++, v);
    f(size.width);
    f(size.height);
    f((1 - w) / 2);
    f((1 - h) / 2);
    f(w);
    f(h);
    final hiccup = noise1(t * .5, 3) > .88 ? .5 * noise1(t * 21, 4) : 0.0;
    f(m.lamp * m.dim * (1 - hiccup - .03 * noise1(t * 9, 5)));
    f(m.near * m.dim * _flicker(t, 41));
    f(m.far * m.dim * _flicker(t + 9, 47));
    f(m.red * m.dim);
    for (final n in GameAssets.menuLayers) {
      f((a.menu[n] is num ? a.menu[n] as num : (a.menu[n] as Map?)?['scale'] as num? ?? 1).toDouble());
    }
    f(b._tilt.dx * .016);
    f(b._tilt.dy * .011);
    f(t);
    f(1);
    canvas.drawRect(Offset.zero & size, Paint()..shader = sh);
    _flames(canvas, size, Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h), k);
    final o = a.fx('overlay');
    i = 0;
    for (final v in [size.width, size.height, t, .55, .05, 0.0, 0.0, 0.0, 0.0, 0.0]) {
      o.setFloat(i++, v);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = o);
  }

  /// The art has no flames of its own: a still picture of one is a white cut-out.
  /// These burn, lean with the phone and go out with their side of the table.
  void _flames(Canvas canvas, Size size, Rect src, double k) {
    final a = b.widget.assets, t = b._frame.value, m = b._now, spots = a.menu['flames'] as Map?;
    if (spots == null) return;
    final art = a.image(GameAssets.menuLayers.first).height;
    const fs = Size(250, 330);
    // Depth in the art, flame height and wick below its centre in art pixels.
    for (final (side, depth, tall, drop, power) in [('far', .128, 64.0, 29.0, m.far), ('near', .612, 146.0, 66.0, m.near)]) {
      if (power < .02) continue;
      final unit = tall / 92 / k;
      for (final (n, spot) in (spots[side] as List).indexed) {
        final uv = Offset((spot[0] as num).toDouble() - b._tilt.dx * .016 * (depth - .45), (spot[1] as num) + drop / art - b._tilt.dy * .011 * (depth - .45));
        final wick = Offset((uv.dx - src.left) / src.width * size.width, (uv.dy - src.top) / src.height * size.height);
        final seed = n * .37 + (side == 'near' ? .1 : .6);
        canvas
          ..save()
          ..translate(wick.dx - fs.width * .5 * unit, wick.dy - fs.height * .72 * unit)
          ..scale(unit);
        final sh = a.fx('flame');
        var i = 0;
        for (final v in [fs.width, fs.height, t, seed, power * (.93 + .12 * noise1(t * 5 + n * 9, 33)), -b._tilt.dx * .3, .3 + .7 * m.dim, 0.0]) {
          sh.setFloat(i++, v);
        }
        canvas
          ..drawRect(Offset.zero & fs, Paint()..shader = sh)
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.b != b;
}
