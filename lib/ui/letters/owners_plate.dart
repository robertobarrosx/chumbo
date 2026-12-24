import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../core_space.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';

/// A plate bent along the bottom of a ring, with scooped shoulders and an ear at
/// each end for its screw. Lengths are measured along the middle of the band.
class ArcShape extends Outline {
  final Offset centre;
  final double inner, outer;

  /// From the middle of the plate to its shoulders, and from there to the screw.
  final double half, reach;

  /// Half the width of an ear.
  final double ear;
  const ArcShape({required this.centre, required this.inner, required this.outer, required this.half, this.reach = 17, this.ear = 15});

  double get radius => (inner + outer) / 2;

  /// The point [along] units to the right of the middle and [out] from the band.
  Offset point(double along, [double out = 0]) => centre + Offset(math.sin(along / radius), math.cos(along / radius)) * (radius + out);

  /// Where the screws go.
  List<Offset> get screws => [point(-half - reach), point(half + reach)];

  @override
  Rect get rect => at().getBounds();

  @override
  Path at([double inset = 0]) {
    final h = (outer - inner) / 2, scoop = h - ear + inset, w = ear - inset, right = <Offset>[];
    void put(double u, double v) => right.add(Offset(u, v));
    // The right half in the straightened plate, from the outer edge to the inner
    // one; the shoulders turn around the corners that were cut away.
    final from = math.asin((inset / scoop).clamp(0.0, 1.0)), turn = half - scoop * math.cos(from);
    for (var u = 0.0; u < turn; u += 6) {
      put(u, h - inset);
    }
    for (var i = 0; i <= 10; i++) {
      final a = from + (math.pi / 2 - from) * i / 10;
      put(half - scoop * math.cos(a), h - scoop * math.sin(a));
    }
    for (var i = 0; i <= 16; i++) {
      final a = math.pi / 2 - math.pi * i / 16;
      put(half + reach + w * math.cos(a), w * math.sin(a));
    }
    right.addAll([for (final p in right.reversed.skip(17)) Offset(p.dx, -p.dy)]);
    return Path()..addPolygon([
      for (final p in right) point(p.dx, p.dy),
      for (final p in right.reversed) point(-p.dx, p.dy),
    ], true);
  }
}

/// The bar has owners: a curved brass plate screwed over the motto of the ring,
/// "CASA DE ANA E BETO", readable from this side; the same one turned half round
/// the middle of the table faces the other person.
class OwnersPlate extends StatelessWidget {
  /// `Rotulo.casaDe(a, b)`; it is set in capitals.
  final String text;
  const OwnersPlate({super.key, required this.text});

  static const centre = Offset(500, 1111);

  /// What the picture covers in the 1000 x 2222 of the table, shadow included.
  static const box = Rect.fromLTRB(120, 1310, 880, 1600);

  /// The picture of the plate on this side, for the painter of the table.
  static ui.Image image(String text, double ratio) => Bakery.get(('owners', text), box, ratio, (c) => paint(c, text));

  /// Both plates, in the coordinates of the table.
  static void paintOn(Canvas c, String text, {required double ratio, Color light = const Color(0xFFFFFFFF)}) {
    final plate = image(text, ratio);
    for (var i = 0; i < 2; i++) {
      Bakery.draw(c, plate, box, light: light);
      if (i == 1) break;
      c
        ..save()
        ..translate(centre.dx * 2, centre.dy * 2)
        ..rotate(math.pi);
    }
    c.restore();
  }

  static const _least = 172.0, _most = 303.0;

  /// Bake-time only.
  static void paint(Canvas c, String text) {
    const inner = 386.0, outer = 441.0, mid = (inner + outer) / 2;
    final words = ArcLabel(text.toUpperCase(), Face.title(41, spacing: 2.4), centre: centre, radius: mid, most: 2 * _most), half = words.half * mid;
    final marks = half < _most - 34;
    var end = math.max(_least, half + (marks ? 62 : 20));
    final shape = ArcShape(centre: centre, inner: inner, outer: outer, half: end);
    paintShadow(c, shape.at(), lift: 9);
    paintMetal(c, shape, depth: 5, bevel: 4.5, groove: false, tarnish: .35, shine: 1.5, seed: 27);
    for (final (i, at) in shape.screws.indexed) {
      paintScrew(c, at, 8.6, turn: .7 + i * 1.9);
    }
    work(c, box, words.stamp, Craft.engraved, size: words.label.cap);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: CustomPaint(size: const Size(1000, 2222), painter: _Plates(text, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
  );
}

class _Plates extends CustomPainter {
  final String text;
  final double ratio;
  final Color light;
  const _Plates(this.text, this.ratio, this.light);

  @override
  void paint(Canvas canvas, Size size) => OwnersPlate.paintOn(canvas, text, ratio: ratio, light: light);

  @override
  bool shouldRepaint(_Plates old) => old.text != text || old.ratio != ratio || old.light != light;

  @override
  bool hitTest(Offset position) => false;
}
