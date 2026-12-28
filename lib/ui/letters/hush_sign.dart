import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'owners_plate.dart' show ArcShape;

/// The rule that makes a game of the table of the house, always on the same red
/// sign: on its poster, on the card of its letter, on its page of "Como jogar" and
/// where people sit. Enamel over iron, like the "no smoking" of any old bar, screwed
/// on top of whatever was there: nobody takes it for small print.
class HushSign extends StatelessWidget {
  const HushSign({super.key});

  static final String text = Dica.casaSilencio.texto;

  /// Bake-time only. The sentence sets the measure: nine times as wide as high.
  static void paint(Canvas c, Rect r, {double lift = 9}) {
    final h = r.height, k = h / 80, plate = PlateShape(r, corner: 15 * k, cut: Cut.round);
    paintShadow(c, plate.at(), lift: lift);
    paintMetal(c, plate, metal: Metal.enamel, seed: 23, depth: 4.5 * k, bevel: 3.6 * k, groove: false, tarnish: .55, shine: .75);

    // One cream line all around, and the sentence as large as it goes.
    final line = plate.at(10 * k), words = Label(text, Face.title(h * .64), maxWidth: r.width - 122 * k), at = words.centredOn(r.center.translate(0, -1.5 * k));
    _glaze(c, r, k, (c, p) {
      c.drawPath(line, Paint.from(p)..style = PaintingStyle.stroke..strokeWidth = 2.6 * k);
      words.stampAt(at)(c, p);
    });
    for (final (i, x) in [r.left + 33 * k, r.right - 33 * k].indexed) {
      _bolt(c, Offset(x, r.center.dy), k, i);
    }
  }

  /// Cream paint on the red, that has gone through a few closing times.
  static void _glaze(Canvas c, Rect r, double k, Stamp print) {
    c.save();
    c.translate(0, 1.7 * k);
    print(c, Paint()..color = const Color(0xCC2A0405));
    c.restore();
    c.saveLayer(r.inflate(4), Paint());
    print(c, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xFFFFF9E8), Color(0xFFF7E8C6), Color(0xFFE6D2A8)], const [0, .55, 1]));
    c.drawRect(r.inflate(4), grit(Grit.wear, BlendMode.dstOut, .16, sx: .9, at: r.topLeft));
    c.restore();
  }

  /// A screw that has bitten the enamel down to the iron.
  static void _bolt(Canvas c, Offset at, double k, int seed) {
    final rnd = math.Random(40 + seed);
    c.drawPath(
      Path()..addPolygon([
        for (var j = 0; j < 14; j++)
          () {
            final a = j / 14 * 2 * math.pi, d = (13.5 + rnd.nextDouble() * 5.5) * k;
            return at + Offset(math.cos(a), math.sin(a)) * d;
          }(),
      ], true),
      Paint()..color = const Color(0xFF1B1210),
    );
    paintScrew(c, at, 9.6 * k, turn: .5 + seed * 1.7, metal: Metal.oldBrass);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: Baked(bakeKey: 'hush sign', bleed: const EdgeInsets.fromLTRB(22, 10, 22, 34), paint: (c, s) => paint(c, Offset.zero & s)),
  );
}

/// The same sign bent along the ring of the table, once in front of each person, when
/// the stairs of the cellar are open inside of it. It covers what the ring says.
///
/// Lengths are those of the table: laid in a square of twice [reach], the middle of
/// the square is the middle of the ring.
class HushArc extends StatelessWidget {
  const HushArc({super.key});

  static const reach = 456.0;
  static const _shape = ArcShape(centre: Offset.zero, inner: 372, outer: 451, half: 330, neck: 19), _box = Rect.fromLTRB(-396, 180, 396, 494);

  @override
  Widget build(BuildContext context) => Semantics(
    label: HushSign.text,
    child: CustomPaint(painter: _ArcPainter(CoreSpace.ratioOf(context), CoreSpace.lightOf(context)), size: const Size.square(reach * 2)),
  );

  static void _paint(Canvas c) {
    final r = _shape.rect, line = _shape.at(9), words = ArcLabel(HushSign.text, Face.title(55), centre: Offset.zero, radius: _shape.radius, most: 2 * _shape.half - 58);
    paintShadow(c, _shape.at(), lift: 12);
    paintMetal(c, _shape, metal: Metal.enamel, seed: 29, depth: 5, bevel: 3.8, groove: false, tarnish: .5, shine: .75);
    HushSign._glaze(c, r, 1, (c, p) {
      c.drawPath(line, Paint.from(p)..style = PaintingStyle.stroke..strokeWidth = 2.6);
      words.stamp(c, p);
    });
    for (final (i, at) in _shape.screws.indexed) {
      HushSign._bolt(c, at, .95, i);
    }
  }
}

class _ArcPainter extends CustomPainter {
  final double ratio;
  final Color light;
  _ArcPainter(this.ratio, this.light) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas canvas, Size size) {
    final sign = Bakery.get('hush arc', HushArc._box, ratio, HushArc._paint);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2);
    Bakery.draw(canvas, sign, HushArc._box, light: light);
    canvas.rotate(math.pi);
    Bakery.draw(canvas, sign, HushArc._box, light: light);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.ratio != ratio || old.light != light;
}
