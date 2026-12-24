import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../grit.dart';
import '../lettering.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart' show gild;

/// Letters that are all outline around their windows. A sprig in there would pass
/// for a part of the letter, and make an E out of a C and a D out of an O: the
/// ornament stays on the ground, behind them.
const _clean = {'A', 'B', 'C', 'D', 'G', 'O', 'P', 'Q', 'R', 'U'};

/// The first letter of a page, printed from a block of wood: whatever the graver
/// took away, letter and vine, stays the colour of the paper. Bake-time only.
/// [seed] turns the vine about, so that no two blocks are alike.
void paintInitial(Canvas c, Rect r, String letter, {int seed = 0, Color ink = Tone.ink}) {
  final u = r.width / 100, box = r.inflate(4 * u);
  final cut = Paint()..blendMode = BlendMode.dstOut;
  final label = Label(letter, Face.title(87 * u), maxWidth: 74 * u), at = label.centredOn(r.center.translate(0, -1.6 * u)), stamp = label.stampAt(at);

  c.saveLayer(box, Paint());
  c.drawPath(sheetPath(r, seed + 5, wear: .7 * u, tear: 0), Paint()..color = ink);
  // A white line inside the edge, thicker below, where the hand pressed.
  final line = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(r.deflate(4 * u))
    ..addRect(Rect.fromLTRB(r.left + 5.7 * u, r.top + 5.5 * u, r.right - 5.7 * u, r.bottom - 6 * u));
  c.drawPath(line, cut);

  c.save();
  c.clipRect(r.deflate(8 * u));
  c.translate(r.center.dx, r.center.dy);
  c.scale((seed & 1) == 0 ? u : -u, u);
  c.rotate((seed ~/ 2) % 2 * math.pi);
  _vine(c, seed, cut, Paint()..color = ink, sprig: !_clean.contains(letter));
  c.restore();

  // Ink all around the letter first, so that it stands clear of the leaves.
  for (var i = 0; i < 20; i++) {
    c.save();
    c.translate(math.cos(i * math.pi / 10) * 3.6 * u, math.sin(i * math.pi / 10) * 3.6 * u);
    stamp(c, Paint()..color = ink);
    c.restore();
  }
  stamp(c, cut);

  // A few strokes of shadow on the letter itself, from the lower left.
  c.saveLayer(box, Paint());
  for (var x = -100.0; x < 200; x += 3.7) {
    c.drawLine(Offset(r.left + x * u, r.bottom), Offset(r.left + (x + 46) * u, r.bottom - 46 * u), Paint()..strokeWidth = 1.05 * u..color = ink);
  }
  c.saveLayer(box, Paint()..blendMode = BlendMode.dstIn);
  stamp(c, Paint()..color = const Color(0xFF000000));
  c.save();
  c.translate(2.4 * u, -2.8 * u);
  stamp(c, Paint()..blendMode = BlendMode.dstOut);
  c.restore();
  c.restore();
  c.restore();

  // The press never inks a block evenly.
  c.drawRect(box, grit(Grit.wear, BlendMode.dstOut, .3, sx: .9 * u, at: r.topLeft));
  c.drawRect(box, grit(Grit.speck, BlendMode.dstOut, .3, sx: .6 * u, at: r.topLeft * 1.7));
  c.restore();
}

/// The same letter once somebody has seen it: gold leaf where the graver cut.
void gildInitial(Canvas c, Rect r, String letter) {
  final u = r.width / 100, label = Label(letter, Face.title(87 * u), maxWidth: 74 * u), at = label.centredOn(r.center.translate(0, -1.6 * u));
  gild(c, at & label.size, label.stampAt(at), size: label.cap);
}

/// A curl in every corner and a [sprig] up the middle, or clean ink there, on a
/// square of 100 units around the origin.
void _vine(Canvas c, int seed, Paint cut, Paint ink, {bool sprig = true}) {
  final rnd = math.Random(seed * 37 + 11);
  Offset polar(double r, double a) => Offset(math.cos(a) * r, math.sin(a) * r);

  /// Pointed leaf from [at] towards [a], with its midrib left standing.
  void leaf(Offset at, double a, double long, double wide) {
    final d = polar(1, a), n = Offset(-d.dy, d.dx), tip = at + d * long + n * (wide * .3);
    final up = at + d * (long * .34) + n * wide, down = at + d * (long * .6) - n * (wide * .8);
    c.drawPath(
      Path()
        ..moveTo(at.dx, at.dy)
        ..quadraticBezierTo(up.dx, up.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(down.dx, down.dy, at.dx, at.dy)
        ..close(),
      cut,
    );
    c.drawLine(at + d * (long * .2), at + d * (long * .72) + n * (wide * .14), Paint()
      ..color = ink.color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round);
  }

  void curl(Offset heart, double reach, double from, double turns, int way) {
    const n = 48, width = 4.6;
    Offset at(double t) => heart + polar(reach * (1 - .86 * math.pow(t, .72)), from + way * turns * 2 * math.pi * t);
    final left = <Offset>[], right = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final t = i / n, p = at(t), q = at(t + .002) - p, e = Offset(-q.dy, q.dx) / q.distance * (width / 2 * (1 - .5 * t));
      left.add(p + e);
      right.add(p - e);
    }
    for (final (t, long) in [(.02, .92), (.2, .86), (.4, .6)]) {
      final p = at(t), q = at(t + .002) - p, a = math.atan2(q.dy, q.dx);
      leaf(p, a - way * (1.05 + rnd.nextDouble() * .3), reach * long, reach * .36 * -way);
    }
    // The curl lies over its leaves, with a hair of ink between them.
    c.drawPath(Path()..addPolygon([...left, ...right.reversed], true), Paint()
      ..color = ink.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    c.drawPath(Path()..addPolygon([...left, ...right.reversed], true), cut);
    c.drawCircle(at(1), 2.7, cut);
  }

  for (var i = 0; i < 90; i++) {
    c.drawCircle(Offset(rnd.nextDouble() * 88 - 44, rnd.nextDouble() * 88 - 44), .6 + rnd.nextDouble() * .3, cut);
  }
  // Up the middle, for the letters that have a window.
  c.drawRect(sprig ? const Rect.fromLTRB(-10, -42, 10, 42) : const Rect.fromLTRB(-33, -42, 33, 42), ink);
  if (sprig) {
    for (var y = 34.0; y > -40; y -= 12) {
      leaf(Offset(0, y), -math.pi / 2 + .82, 13.5, 4.4);
      leaf(Offset(0, y - 4), -math.pi / 2 - .82, 13.5, -4.4);
    }
    c.drawPath(Path()..addPolygon(const [Offset(-1.3, 42), Offset(-.7, -42), Offset(.7, -42), Offset(1.3, 42)], true), cut);
  }
  for (var i = 0; i < 4; i++) {
    c.save();
    c.scale(i.isEven ? 1 : -1, i < 2 ? 1 : -1);
    // Under every curl a disc of clean ink, or the dots would run into it.
    c.drawCircle(const Offset(-28, -28), 19, ink);
    curl(const Offset(-29, -29), 13.4 + rnd.nextDouble() * 1.4, 1.1 + rnd.nextDouble() * .4, 1.55 + rnd.nextDouble() * .2, 1);
    leaf(const Offset(-41, -9), math.pi / 2 - .25, 15, 5);
    leaf(const Offset(-37, -7), math.pi / 2 - .9, 11, -4);
    c.restore();
  }
}
