import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Lines drawn by a pen, as filled shapes, up to a part of their length.

/// The ink of the people at the table.
const penInk = Color(0xFF1B1830);

/// A line through [points], [width] thick in the middle and thin at both ends.
/// [t] is how much of it has been drawn: the nib rests at the end.
Path penLine(List<Offset> points, double width, [double t = 1]) {
  final path = Path(), last = (points.length - 1) * t.clamp(0.0, 1.0);
  if (last <= 0) return path;
  final up = <Offset>[], down = <Offset>[];
  Offset at(double x) {
    final i = x.floor().clamp(0, points.length - 2);
    return Offset.lerp(points[i], points[i + 1], x - i)!;
  }

  double half(double x) {
    final k = x / (points.length - 1);
    return width / 2 * (.42 + .58 * math.pow(math.sin(math.pi * math.min(1, k * .9 + .08)), .6));
  }

  void put(double x) {
    final d = at(math.min(points.length - 1.0, x + .05)) - at(math.max(0, x - .05)), e = Offset(-d.dy, d.dx) / math.max(.0001, d.distance) * half(x);
    up.add(at(x) + e);
    down.add(at(x) - e);
  }

  for (var i = 0; i <= last; i++) {
    put(i.toDouble());
  }
  if (last != last.floor()) put(last);
  path
    ..fillType = PathFillType.nonZero
    ..addPolygon([...up, ...down.reversed], true);
  // The nib goes round the same way as the line, or it would punch a hole in it.
  if (t < 1) path.addPolygon([for (var i = 0; i < 14; i++) at(last) + Offset(math.cos(i * math.pi / 7), -math.sin(i * math.pi / 7)) * half(last)], true);
  return path;
}

/// A cross in a box, a little larger than the box: two strokes, one by one.
Path penCross(Rect box, [double t = 1]) {
  final w = box.width, a = box.topLeft, x = Path();
  List<Offset> bow(Offset from, Offset to, double belly) => [
    for (var i = 0; i <= 14; i++) Offset.lerp(from, to, i / 14)! + Offset(-(to - from).dy, (to - from).dx) * belly * math.sin(math.pi * i / 14),
  ];
  x.addPath(penLine(bow(a + Offset(-w * .1, -w * .04), a + Offset(w * 1.12, w * 1.03), .035), w * .14, t / .46), Offset.zero);
  if (t > .54) x.addPath(penLine(bow(a + Offset(w * 1.1, -w * .12), a + Offset(-w * .04, w * 1.1), -.045), w * .14, (t - .54) / .46), Offset.zero);
  return x;
}

/// Around something, the way one circles a word on a list: it starts at the top
/// left and runs past its own beginning.
Path penLoop(Rect around, [double t = 1, int seed = 1]) {
  final rnd = math.Random(seed), a = rnd.nextDouble() * 6, b = rnd.nextDouble() * 6;
  double square(double v) => v.sign * math.pow(v.abs(), .6).toDouble();
  const n = 120;
  return penLine([
    for (var i = 0; i <= n; i++)
      () {
        final k = i / n, w = (.6 + k * 1.09) * 2 * math.pi, out = 1 + .05 * math.max(0, k - .86) / .14;
        return around.center +
            Offset(
              square(math.cos(w)) * around.width / 2 * (.985 + .015 * out) + 1.8 * math.sin(w * 2 + a),
              square(math.sin(w)) * around.height / 2 * out + 2.4 * math.sin(w * 1.5 + b),
            );
      }(),
  ], 5.6, t);
}
