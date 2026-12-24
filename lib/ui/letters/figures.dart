import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../game/letters.dart';
import '../../game/rules.dart';
import '../grit.dart';
import '../hud/law_card.dart' show paintLawSeal;
import '../lettering.dart';
import '../mode_emblems.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';
import 'key.dart';

/// What each letter brings, as an object, for the gifts that have no picture of
/// their own. Fills [r], about square. Bake-time only.
void paintGift(Canvas c, Rect r, Gift gift) {
  final k = r.shortestSide / 200;
  c.save();
  c.translate(r.center.dx, r.center.dy);
  c.scale(k);
  switch (gift) {
    case Gift.saint:
      _saint(c);
    case Gift.tab:
      _tab(c);
    case Gift.watch:
      _watch(c);
    case Gift.laws:
      paintLawSeal(c, const Offset(-37, 26), 60, Law.troco.index, wax: const Color(0xFF7E1614));
      paintLawSeal(c, const Offset(41, -26), 60, Law.silencio.index, wax: const Color(0xFF3B2A4C));
    case Gift.house:
      paintHouseFire(c, Offset.zero, 98);
    case Gift.lawful:
      c.rotate(.72);
      c.translate(0, -42);
      paintCast(c, keyPath(), depth: 6, bevel: 3.2, lift: 9, seed: 4);
    case Gift.owners:
      _thumbs(c);
  }
  c.restore();
}

/// The emblem of the house by its own light: brass cup, ivory candles, blue fire.
void paintHouseFire(Canvas c, Offset at, double r) {
  final art = modeArt(GameMode.house), place = (Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(r / 100, r / 100, 1, 1)).storage;
  final solid = art.ink.transform(place), fire = art.accent.transform(place), box = Rect.fromCircle(center: at, radius: r * 1.5);
  c.drawPath(fire, Paint()
    ..color = const Color(0xFF2E8CFF)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .26));
  paintCast(c, solid, depth: r * .035, bevel: r * .022, lift: r * .06, seed: 6, tarnish: .7);
  c.drawPath(fire, Paint()
    ..color = const Color(0xCC5FB4FF)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .07));
  final b = fire.getBounds();
  c.saveLayer(box, Paint());
  c.drawPath(
    fire,
    Paint()
      ..shader = ui.Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xFF1D55D6), Color(0xFF3C93FF), Color(0xFFA7DCFF), Color(0xFFF2FCFF)], const [0, .34, .74, 1]),
  );
  c.saveLayer(box, Paint()..blendMode = BlendMode.srcATop);
  c.drawPath(fire, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * .09
    ..color = const Color(0xE6163FB8)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .035));
  c.restore();
  c.restore();
}

/// A slip out of the book of debts, with the pencil that wrote it.
void _tab(Canvas c) {
  c.save();
  c.rotate(-.09);
  const r = Rect.fromLTRB(-66, -92, 66, 90);
  paintPaper(c, r, seed: 61, torn: const {AxisDirection.up}, age: .55, thickness: 3);
  for (var y = -48.0; y < 84; y += 25) {
    c.drawLine(Offset(-58, y), Offset(58, y), Paint()..strokeWidth = 1.2..color = const Color(0x667A9AA6));
  }
  c.drawLine(const Offset(-40, -80), const Offset(-40, 86), Paint()..strokeWidth = 1.4..color = const Color(0x80A33A30));
  final tally = Path();
  void group(double x, double y, int n) {
    for (var i = 0; i < math.min(n, 4); i++) {
      tally.addPolygon([Offset(x + i * 12, y), Offset(x + i * 12 + 4.4, y - 1), Offset(x + i * 12 + 1.6, y + 38), Offset(x + i * 12 - 2.4, y + 39)], true);
    }
    if (n > 4) tally.addPolygon([Offset(x - 9, y + 30), Offset(x - 7, y + 34), Offset(x + 48, y + 9), Offset(x + 46, y + 4)], true);
  }

  group(-20, -66, 5);
  group(-20, -16, 5);
  group(-20, 34, 3);
  work(c, r, (cv, p) => cv.drawPath(tally, p), Craft.pencil, size: 40, color: const Color(0xFF221C1C));
  // Struck out in red: that one was paid.
  work(c, r, (cv, p) => cv.drawPath(Path()..addPolygon(const [Offset(-37, -38), Offset(46, -52), Offset(47, -47), Offset(-36, -32)], true), p), Craft.rubber, size: 40, color: Tone.redInk);
  c.restore();
  c.save();
  c.translate(38, 14);
  c.rotate(.62);
  _pencil(c, 176);
  c.restore();
}

/// A stub of red pencil, tip up, [long] in all.
void _pencil(Canvas c, double long) {
  final y0 = -long / 2, body = Rect.fromLTRB(-11, y0 + 34, 11, y0 + long - 26);
  final outline = Path()
    ..addPolygon([Offset(0, y0), Offset(11, y0 + 34), Offset(11, y0 + long), Offset(-11, y0 + long), Offset(-11, y0 + 34)], true);
  paintShadow(c, outline, lift: 9);
  Paint across(List<Color> colors) => Paint()..shader = ui.Gradient.linear(const Offset(-11, 0), const Offset(11, 0), colors, const [0, .3, .34, .68, .72, 1]);
  c.drawPath(Path()..addPolygon([Offset(0, y0), Offset(11, y0 + 36), Offset(-11, y0 + 36)], true), across(const [Color(0xFFB58A55), Color(0xFFD9B27C), Color(0xFFE9C893), Color(0xFFDDB680), Color(0xFFC0935C), Color(0xFF94683A)]));
  c.drawPath(Path()..addPolygon([Offset(0, y0), Offset(4.2, y0 + 13), Offset(-4.2, y0 + 13)], true), Paint()..color = const Color(0xFF1C1614));
  c.drawRect(body, across(const [Color(0xFF6E1512), Color(0xFF8F1D18), Color(0xFFC2362C), Color(0xFFB02A22), Color(0xFF7E1814), Color(0xFF4E0D0B)]));
  c.drawRect(body, grit(Grit.wear, BlendMode.softLight, .6, sx: .5));
  final ring = Rect.fromLTRB(-12, body.bottom - 2, 12, body.bottom + 14);
  c.drawRect(ring, across(const [Color(0xFF7A5220), Color(0xFFCD9A48), Color(0xFFFFF2C9), Color(0xFFE0B25E), Color(0xFF9A6A2C), Color(0xFF5E3A12)]));
  c.drawRect(Rect.fromLTRB(-10.5, ring.bottom, 10.5, y0 + long), across(const [Color(0xFF8E4A45), Color(0xFFBF6F68), Color(0xFFD98C84), Color(0xFFCB7A72), Color(0xFFA85C55), Color(0xFF7A3B37)]));
}

/// A holy card, for as long as the real one is not there.
void _saint(Canvas c) {
  c.save();
  c.rotate(-.07);
  const r = Rect.fromLTRB(-62, -94, 62, 94);
  paintPaper(c, r, seed: 71, age: .5, thickness: 3, foldsX: const [.5], foldsY: const [.5]);
  final arch = Path()
    ..moveTo(-46, 76)
    ..lineTo(-46, -28)
    ..arcToPoint(const Offset(46, -28), radius: const Radius.circular(46))
    ..lineTo(46, 76)
    ..close();
  work(c, r, (cv, p) => cv.drawPath(arch, p), Craft.letterpress, color: const Color(0xFF274A66), size: 60);
  final rays = Path();
  for (var i = 0; i < 18; i++) {
    final a = i * math.pi / 9, d = Offset(math.cos(a), math.sin(a)), e = Offset(-d.dy, d.dx);
    rays.addPolygon([const Offset(0, -24) + d * 25 + e * 2.2, const Offset(0, -24) + d * (i.isEven ? 42 : 34), const Offset(0, -24) + d * 25 - e * 2.2], true);
  }
  c.save();
  c.clipPath(arch);
  gild(c, r, (cv, p) => cv.drawPath(rays..addOval(Rect.fromCircle(center: const Offset(0, -24), radius: 22)), p), size: 24);
  final robe = Path()
    ..moveTo(-34, 78)
    ..quadraticBezierTo(-32, 16, -14, 0)
    ..quadraticBezierTo(-19, -40, 0, -42)
    ..quadraticBezierTo(19, -40, 14, 0)
    ..quadraticBezierTo(32, 16, 34, 78)
    ..close();
  work(c, r, (cv, p) => cv.drawPath(robe, p), Craft.letterpress, color: const Color(0xFF5E2A1C), size: 50);
  // The folds, the cord and two hands put together. No face: he never was.
  final folds = Path();
  void fold(double x0, double y0, double x1, double y1, double w) => folds.addPolygon([Offset(x0, y0), Offset(x1 + w, y1), Offset(x1 - w, y1)], true);
  fold(-15, 2, -25, 76, 2.6);
  fold(-8, 30, -11, 76, 2.2);
  fold(9, 30, 10, 76, 2.2);
  fold(15, 2, 25, 76, 2.6);
  folds.addOval(Rect.fromCenter(center: const Offset(0, -20), width: 27, height: 35));
  work(c, r, (cv, p) => cv.drawPath(folds, p), Craft.letterpress, color: const Color(0xFF2B100A), size: 40);
  work(c, r, (cv, p) => cv.drawOval(Rect.fromCenter(center: const Offset(0, -18), width: 19, height: 27), p), Craft.letterpress, color: const Color(0xFFD9A77B), size: 30);
  final hands = Path()
    ..moveTo(0, 2)
    ..quadraticBezierTo(8, 12, 7, 27)
    ..lineTo(-7, 27)
    ..quadraticBezierTo(-8, 12, 0, 2)
    ..close();
  work(c, r, (cv, p) => cv.drawPath(hands, p), Craft.letterpress, color: const Color(0xFFD9A77B), size: 30);
  c.drawLine(const Offset(0, 5), const Offset(0, 26), Paint()..strokeWidth = 1.3..color = const Color(0xCC4A2413));
  final cord = Path()..addPolygon(const [Offset(-20, 33), Offset(20, 33), Offset(20, 37.5), Offset(-20, 37.5)], true)..addPolygon(const [Offset(-3, 36), Offset(1.4, 36), Offset(-2, 62), Offset(-6, 62)], true);
  work(c, r, (cv, p) => cv.drawPath(cord, p), Craft.letterpress, color: const Color(0xFFD8B26A), size: 30);
  c.restore();
  c.restore();
}

/// A pocket watch with nothing to point with.
void _watch(Canvas c) {
  Path ring(Offset at, double r, double w) => Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: at, radius: r))
    ..addOval(Rect.fromCircle(center: at, radius: r - w));
  paintCast(c, ring(const Offset(0, -84), 17, 6), depth: 4, bevel: 2);
  paintCast(c, Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-9, -76, 9, -56), const Radius.circular(3))), depth: 4, bevel: 2);
  const at = Offset(0, 16);
  paintCast(c, Path()..addOval(Rect.fromCircle(center: at, radius: 78)), depth: 8, bevel: 5, lift: 12);
  final dial = Rect.fromCircle(center: at, radius: 62);
  c.drawOval(dial.inflate(3), Paint()..color = const Color(0xFF3A230C));
  c.drawOval(dial, Paint()..shader = ui.Gradient.radial(dial.center.translate(-16, -22), 100, const [Color(0xFFFFFBEE), Color(0xFFEFE2C4), Color(0xFFBFA777)], const [0, .6, 1]));
  final marks = Path();
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6, d = Offset(math.sin(a), -math.cos(a)), e = Offset(-d.dy, d.dx), w = i == 7 ? 4.4 : 2.4;
    marks.addPolygon([at + d * 55 + e * w, at + d * 55 - e * w, at + d * (i % 3 == 0 ? 40 : 45) - e * w * .6, at + d * (i % 3 == 0 ? 40 : 45) + e * w * .6], true);
  }
  work(c, dial, (cv, p) => cv.drawPath(marks..addOval(Rect.fromCircle(center: at, radius: 5)), p), Craft.letterpress, size: 40);
  c.drawPath(
    Path()
      ..addArc(dial.deflate(6), -2.7, 1.1)
      ..arcTo(dial.deflate(20), -1.6, -1.1, false)
      ..close(),
    Paint()..color = const Color(0x8CFFFFFF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
  );
}

/// Two thumbs pressed into brass, one for each owner.
void _thumbs(Canvas c) {
  const r = Rect.fromLTRB(-98, -62, 98, 62);
  final plate = PlateShape(r, corner: 16);
  paintShadow(c, plate.at(), lift: 12);
  paintMetal(c, plate, depth: 7, bevel: 5, seed: 12);
  paintScrew(c, const Offset(0, -38), 7, turn: .7);
  paintScrew(c, const Offset(0, 38), 7, turn: 2.1);
  for (final s in const [-1.0, 1.0]) {
    c.save();
    c.translate(s * 46, 0);
    c.rotate(s * .16);
    work(c, const Rect.fromLTRB(-32, -42, 32, 42), (cv, p) => cv.drawPath(thumbPrint(), p), Craft.engraved, size: 26);
    c.restore();
  }
}

/// The lines of a thumb, 60 by 80 around the origin.
Path thumbPrint() {
  final p = Path()..fillType = PathFillType.nonZero;
  void line(List<Offset> pts, double w) {
    final up = <Offset>[], down = <Offset>[];
    for (var i = 0; i < pts.length; i++) {
      final d = pts[math.min(i + 1, pts.length - 1)] - pts[math.max(i - 1, 0)], e = Offset(-d.dy, d.dx) / math.max(.01, d.distance);
      final h = w / 2 * math.min(1, math.min(i, pts.length - 1 - i) / 3 + .3);
      up.add(pts[i] + e * h);
      down.add(pts[i] - e * h);
    }
    p.addPolygon([...up, ...down.reversed], true);
  }

  // A loop: ridges that rise, go around the core and leave on the same side.
  for (var k = 0; k < 6; k++) {
    final w = 4.5 + k * 5.0, h = 7.0 + k * 6.0, from = k.isEven ? .1 : -.16;
    line([
      for (var i = 0; i <= 26; i++)
        () {
          final a = math.pi * (1 + from) - math.pi * (1 + from * 1.6) * i / 26;
          return Offset(math.cos(a) * w + (i > 18 ? (i - 18) * .25 : 0), -math.sin(a) * h + 2 + k * 1.4);
        }(),
    ], 2.7);
  }
  for (var k = 0; k < 5; k++) {
    final y = 13.0 + k * 6.2, w = 27.0 - k * k * .9;
    line([for (var i = 0; i <= 20; i++) Offset(-w + 2 * w * i / 20, y + 4.5 * math.sin(math.pi * i / 20) - (k == 0 && i > 7 && i < 13 ? 1 : 0))], 2.7);
  }
  return p;
}
