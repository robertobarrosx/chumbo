import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../grit.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';

/// Metal and gold for shapes that are not plates. Bake-time only.

/// A piece of metal of any shape. [paintMetal] cuts better plates, but it needs
/// an outline that can be inset; this one makes do with a path.
void paintCast(Canvas c, Path shape, {Metal metal = Metal.brass, double depth = 6, double bevel = 4, double lift = 10, double shine = 1, double tarnish = 1, int seed = 1}) {
  final r = shape.getBounds(), box = r.inflate(bevel * 3 + 4), rnd = math.Random(seed), off = Offset(rnd.nextDouble() * 400, rnd.nextDouble() * 400);
  if (lift > 0) paintShadow(c, shape, lift: lift);
  for (var i = depth; i > 0; i -= .8) {
    c.drawPath(shape.shift(Offset(0, i)), Paint()..color = Color.lerp(metal.deep, metal.tarnish, .35 + .65 * i / depth)!);
  }
  c.saveLayer(box, Paint());
  c.drawPath(
    shape,
    Paint()
      ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
        Color.lerp(metal.light, metal.spec, .3)!,
        metal.light,
        metal.mid,
        Color.lerp(metal.mid, metal.deep, .7)!,
      ], const [0, .28, .62, 1]),
  );
  c.save();
  c.clipPath(shape);
  final hot = Offset(r.left + r.width * (.25 + rnd.nextDouble() * .3), r.top);
  c.drawRect(
    r,
    Paint()
      ..blendMode = BlendMode.softLight
      ..shader = ui.Gradient.radial(hot, r.longestSide * .6, [metal.spec.withValues(alpha: .7 * shine), metal.spec.withValues(alpha: 0)]),
  );
  c.drawRect(r, grit(metal.rolled ? Grit.brushed : Grit.grain, BlendMode.overlay, .42, sx: 1.6, sy: .7, at: off));
  c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .4 * tarnish, sx: 1.5, at: off * 1.7, tint: metal.tarnish));
  c.drawRect(r, grit(Grit.speck, BlendMode.multiply, .4 * tarnish, sx: 1, at: off * 1.3, tint: metal.tarnish));
  if (metal.wash != null) c.drawRect(r, Paint()..blendMode = BlendMode.color..color = metal.wash!);
  c.restore();

  /// Whatever of the shape lies within [by] of its edge.
  void rim(Offset by, double blur, Color color) {
    c.saveLayer(box, Paint()..blendMode = BlendMode.srcATop);
    c.drawRect(box, Paint()..color = color);
    c.saveLayer(box, Paint()..blendMode = BlendMode.dstOut);
    c.drawPath(shape.shift(by), Paint()..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null);
    c.restore();
    c.restore();
  }

  rim(Offset(0, -bevel), bevel * .3, metal.dark.withValues(alpha: .8));
  rim(Offset(0, bevel), bevel * .22, metal.spec.withValues(alpha: .85));
  rim(const Offset(0, 1.4), 0, metal.spec);
  c.restore();
}

/// Gold leaf on a dark ground: [stamp] in bright brass, bitten all around.
void gild(Canvas c, Rect area, Stamp stamp, {double size = 48, bool across = false}) {
  final k = (size / 48).clamp(.5, 2.0), box = area.inflate(8 * k);
  void at(double x, double y, Paint p) {
    c.save();
    c.translate(x, y);
    stamp(c, p);
    c.restore();
  }

  at(0, 3.2 * k, Paint()..color = const Color(0xB3050100)..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * k));
  for (var i = 0; i < 8; i++) {
    at(math.cos(i * math.pi / 4) * 1.5 * k, math.sin(i * math.pi / 4) * 1.5 * k + .5 * k, Paint()..color = const Color(0xD9261003));
  }
  c.saveLayer(box, Paint());
  stamp(c, Paint()..color = Tone.brass);
  c.drawRect(
    box,
    Paint()
      ..blendMode = BlendMode.srcATop
      ..shader = across
          ? ui.Gradient.linear(area.topLeft, area.bottomRight, const [Color(0xFFFFF3C8), Color(0xFFD9A552), Color(0xFFFBE3A2), Color(0xFFB98338), Color(0xFFF2CE84), Color(0xFFC08B3E), Color(0xFFFFEDB8)], const [0, .17, .34, .5, .67, .84, 1])
          : ui.Gradient.linear(area.topCenter, area.bottomCenter, const [Color(0xFFFFF7DC), Color(0xFFF8DD9A), Color(0xFFDDAC5A), Color(0xFFC08C3E), Color(0xFFF3D08A), Color(0xFFE2B262)], const [0, .26, .5, .56, .7, 1]),
  );
  c.drawRect(box, grit(Grit.brushed, BlendMode.overlay, .3, sx: 1.4, sy: .6, at: area.topLeft));
  // The scratches fall outside of the gold as well: only what is gold stays.
  c.saveLayer(box, Paint()..blendMode = BlendMode.dstIn);
  stamp(c, Paint());
  c.restore();
  c.saveLayer(box, Paint()..blendMode = BlendMode.srcATop);
  c.drawRect(box, Paint()..color = const Color(0xCCFFFBE8));
  c.saveLayer(box, Paint()..blendMode = BlendMode.dstOut);
  at(0, 1.5 * k, Paint());
  c.restore();
  c.restore();
  c.restore();
}

/// Letters around a circle, reading from inside when they stand at the bottom.
class ArcLabel {
  final Label label;
  final double radius;
  final Offset centre;

  /// How far to the right along the circle, for a last letter with a long tail.
  final double drift;
  final double _most;

  /// The words take [most] units at the very most: a long line gets narrower
  /// letters, down to [squeeze] of their width, before it gets smaller ones.
  ArcLabel(String text, TextStyle style, {required this.centre, required this.radius, this.drift = 0, double most = double.infinity, double squeeze = 1}) : _most = most, label = Label(text, style, maxWidth: most / squeeze);

  /// How narrow the letters came out.
  double get narrow => math.min(1, _most / label.width);
  double get width => label.width * narrow;

  /// Half of the angle that the words take.
  double get half => width / 2 / radius;

  /// One letter at a time, with the middle of the capitals on the circle.
  Stamp get stamp => (c, p) {
    assert(() {
      Label.audit?.call(label);
      return true;
    }());
    final boxes = label.boxes();
    for (var i = 0; i < label.text.length; i++) {
      if (boxes[i].isEmpty) continue;
      final a = ((boxes[i].center.dx - label.width / 2) * narrow + drift) / radius, one = Label(label.text[i], label.style.copyWith(fontSize: label.cap));
      c.save();
      c.translate(centre.dx + math.sin(a) * radius, centre.dy + math.cos(a) * radius);
      c.rotate(-a);
      if (narrow < 1) c.scale(narrow, 1);
      one.stampAt(Offset(-one.width / 2, -one.capMiddle))(c, p);
      c.restore();
    }
  };
}
