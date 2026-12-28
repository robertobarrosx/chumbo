import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'lettering.dart';
import 'theme.dart';

/// The house ornaments. All of them come from the table: its compass, the fans
/// of its corners, the lozenges of its rails.

/// Compass with [rays] split blades around a ring, as on the back of the cards.
Path compassPath(Offset at, double r, {int rays = 8, bool ring = true}) {
  final p = Path()..fillType = PathFillType.evenOdd;
  void blade(double a, double len, double half, double base) {
    final d = Offset(math.cos(a), math.sin(a)), e = Offset(-d.dy, d.dx);
    p
      ..addPolygon([at + d * len, at + d * base + e * half, at + d * (base * .92)], true)
      ..addPolygon([at + d * len * .86, at + d * (base * 1.1) - e * half * .82, at + d * (base * 1.05) - e * half * .18], true);
  }

  for (var i = 0; i < rays; i++) {
    final long = i.isEven;
    blade(i * math.pi * 2 / rays - math.pi / 2, r * (long ? 1 : .66), r * (long ? .14 : .095), r * .415);
  }
  if (ring) {
    p
      ..addOval(Rect.fromCircle(center: at, radius: r * .393))
      ..addOval(Rect.fromCircle(center: at, radius: r * .354));
  }
  return p;
}

/// Quarter fan opening towards +x +y from its corner at the origin.
Path fanPath(double r, {int blades = 6}) {
  final p = Path()..fillType = PathFillType.evenOdd, step = math.pi / 2 / blades, gap = step * .11;
  for (var k = 0; k < blades; k++) {
    final a0 = k * step + gap, a1 = (k + 1) * step - gap, m = (a0 + a1) / 2;
    p
      ..moveTo(math.cos(a0) * r * .26, math.sin(a0) * r * .26)
      ..lineTo(math.cos(a0) * r * .79, math.sin(a0) * r * .79)
      ..quadraticBezierTo(math.cos(m) * r, math.sin(m) * r, math.cos(a1) * r * .79, math.sin(a1) * r * .79)
      ..lineTo(math.cos(a1) * r * .26, math.sin(a1) * r * .26)
      ..close();
  }
  return p
    ..moveTo(0, 0)
    ..lineTo(r * .19, 0)
    ..arcToPoint(Offset(0, r * .19), radius: Radius.circular(r * .19))
    ..close();
}

/// [fanPath] in the four corners of [r], or in all but the lower right one when
/// something else lies on the [last].
Path cornerFans(Rect r, double size, {bool last = true}) {
  final out = Path()..fillType = PathFillType.evenOdd;
  for (final (i, fan) in eachFan(r, size).indexed) {
    if (i != 2 || last) out.addPath(fan, Offset.zero);
  }
  return out;
}

/// The same, one by one: to work four small places instead of the whole of [r].
List<Path> eachFan(Rect r, double size) {
  final fan = fanPath(size);
  return [
    for (final (i, at) in [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft].indexed) fan.transform((Matrix4.translationValues(at.dx, at.dy, 0)..rotateZ(i * math.pi / 2)).storage),
  ];
}

Path lozenge(Offset at, double w, double h) => Path()..addPolygon([at.translate(0, -h / 2), at.translate(w / 2, 0), at.translate(0, h / 2), at.translate(-w / 2, 0)], true);

/// The flame of the signs of the house, [h] high from the origin up. Its [heart] is
/// left empty, or not, where it is too small to have one.
Path firePath(double h, {bool heart = true}) {
  Path lick(double h, double foot) => Path()
    ..moveTo(h * .06, foot - h)
    ..cubicTo(h * .11, foot - h * .72, h * .4, foot - h * .55, h * .36, foot - h * .22)
    ..cubicTo(h * .33, foot + h * .03, -h * .33, foot + h * .03, -h * .36, foot - h * .22)
    ..cubicTo(-h * .39, foot - h * .46, -h * .2, foot - h * .52, -h * .17, foot - h * .7)
    ..cubicTo(-h * .1, foot - h * .6, -h * .06, foot - h * .62, -h * .05, foot - h * .58)
    ..cubicTo(-h * .1, foot - h * .78, h * .02, foot - h * .88, h * .06, foot - h)
    ..close();
  final p = Path()
    ..fillType = PathFillType.evenOdd
    ..addPath(lick(h, 0), Offset.zero);
  return heart ? (p..addPath(lick(h * .5, -h * .06), Offset.zero)) : p;
}

/// Spindle rule: two tapered lines meeting at a lozenge, with a dot either side.
Path rulePath(Offset middle, double width, {double weight = 5}) {
  final p = Path(), half = width / 2, w = weight / 2, gap = weight * 4.2;
  for (final s in const [-1.0, 1.0]) {
    p
      ..addPolygon([
        middle.translate(s * half, 0),
        middle.translate(s * (gap + weight * 3), -w),
        middle.translate(s * (gap + weight * 1.6), 0),
        middle.translate(s * (gap + weight * 3), w),
      ], true)
      ..addOval(Rect.fromCircle(center: middle.translate(s * gap * .92, 0), radius: w * .9));
  }
  return p..addPath(lozenge(middle, weight * 3.6, weight * 3.6), Offset.zero);
}

/// A row of lozenges along [path].
Path beadsAlong(Path path, {double gap = 30, double size = 14}) {
  final out = Path();
  for (final m in path.computeMetrics()) {
    final n = math.max(1, (m.length / gap).round()), step = m.length / n;
    for (var i = 0; i < n; i++) {
      final t = m.getTangentForOffset(i * step)!, d = Offset(math.cos(t.angle), -math.sin(t.angle)), e = Offset(-d.dy, d.dx);
      out.addPolygon([t.position - d * (size / 2), t.position + e * size * .31, t.position + d * (size / 2), t.position - e * size * .31], true);
    }
  }
  return out;
}

/// Divider worked into whatever is behind it.
class Rule extends StatelessWidget {
  final double width, weight;
  final Craft craft;
  final Color? color;
  const Rule({super.key, this.width = 420, this.weight = 5, this.craft = Craft.letterpress, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: weight * 4,
    child: Baked(
      bakeKey: ('rule', weight, craft, color),
      bleed: const EdgeInsets.all(12),
      paint: (c, s) => work(c, Offset.zero & s, (cv, p) => cv.drawPath(rulePath(s.center(Offset.zero), s.width, weight: weight), p), craft, color: color ?? (craft == Craft.letterpress ? Tone.ink : null), size: 30),
    ),
  );
}
