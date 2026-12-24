import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'bakery.dart';
import 'core_space.dart';
import 'lettering.dart';

/// The house pictograms, cut like punches: solid masses, tapered points, no
/// uniform strokes. Drawn on a 100 x 100 grid as a single even-odd path.
enum Glyph {
  sound,
  soundOff,
  music,
  musicOff,
  vibration,
  vibrationOff,
  flash,
  pause,
  back,
  next,
  up,
  down,
  close,
  check,
  swapSeats,
  spin,
  faceToFace,
  sideBySide,
  quickDraw,
  chance,
  skull,
  candle,
  candleOut,
  clock,
  eye,
  hand,
  lock,
  chain,
  shellLive,
  shellBlank,
  saw,
  pencil,
  book,
  gear,
  tally,
  point,
  key,
}

/// [Path.combine] whose holes stay holes: the web engine forgets that the
/// result is even-odd and fills some of them.
Path pathOp(PathOperation op, Path a, Path b) => Path.combine(op, a, b)..fillType = PathFillType.evenOdd;

final _cache = <Glyph, Path>{};

/// The pictogram on its 100 x 100 grid.
Path glyphPath(Glyph g) => _cache[g] ??= _draw(g);

/// A stamp that draws [g] inside [r] with whatever paint the craft uses.
Stamp glyphStamp(Glyph g, Rect r) => (c, p) {
  c.save();
  c.translate(r.left, r.top);
  c.scale(r.width / 100, r.height / 100);
  c.drawPath(glyphPath(g), p);
  c.restore();
};

/// Works a pictogram into the surface (bake-time only).
void paintGlyph(Canvas c, Glyph g, Rect r, Craft craft, {Color? color}) => work(c, r, glyphStamp(g, r), craft, color: color, size: r.height * .8);

/// A pictogram as a widget: flat by default, or worked with a [craft] (baked).
class GlyphIcon extends StatelessWidget {
  final Glyph glyph;
  final double size;
  final Color color;
  final Craft? craft;
  const GlyphIcon(this.glyph, {super.key, this.size = 56, required this.color, this.craft});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: craft == null
        ? CustomPaint(painter: _FlatGlyph(glyph, lit(color, CoreSpace.lightOf(context))))
        : Baked(
            bakeKey: ('glyph', glyph, color, craft),
            bleed: EdgeInsets.all(size * .2),
            paint: (c, s) => paintGlyph(c, glyph, Offset.zero & s, craft!, color: color),
          ),
  );
}

class _FlatGlyph extends CustomPainter {
  final Glyph glyph;
  final Color color;
  _FlatGlyph(this.glyph, this.color);
  @override
  void paint(Canvas canvas, Size size) => glyphStamp(glyph, Offset.zero & size)(canvas, Paint()..color = color);
  @override
  bool shouldRepaint(_FlatGlyph old) => old.glyph != glyph || old.color != color;
}

Path _draw(Glyph g) {
  final p = Path()..fillType = PathFillType.evenOdd;
  Offset polar(double x, double y, double r, double deg) => Offset(x + r * math.cos(deg * math.pi / 180), y + r * math.sin(deg * math.pi / 180));
  void circle(double x, double y, double r) => p.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  void ring(double x, double y, double r, double w) {
    circle(x, y, r);
    circle(x, y, r - w);
  }

  Path polygon(List<double> v) => Path()..addPolygon([for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], true);
  void poly(List<double> v) => p.addPath(polygon(v), Offset.zero);

  /// Crescent stroke: thick in the middle, pointed at both ends.
  void crescent(double x, double y, double r, double from, double sweep, double w) {
    const n = 22;
    p.addPolygon([
      for (var i = 0; i <= n; i++) polar(x, y, r + w / 2 * math.sin(math.pi * i / n), from + sweep * i / n),
      for (var i = n; i >= 0; i--) polar(x, y, r - w / 2 * math.sin(math.pi * i / n), from + sweep * i / n),
    ], true);
  }

  /// Straight graver cut from a to b, [w] wide at [t], pointed at both ends.
  void cut(double x1, double y1, double x2, double y2, double w, [double t = .5]) {
    final a = Offset(x1, y1), b = Offset(x2, y2), d = (b - a) / (b - a).distance, n = Offset(-d.dy, d.dx) * w / 2, m = Offset.lerp(a, b, t)!;
    p.addPolygon([a, m + n, b, m - n], true);
  }

  void bar(double x1, double y1, double x2, double y2, double w) {
    final a = Offset(x1, y1), b = Offset(x2, y2), d = (b - a) / (b - a).distance, n = Offset(-d.dy, d.dx) * w / 2;
    p.addPolygon([a + n, b + n, b - n, a - n], true);
  }

  void horn() {
    p
      ..moveTo(10, 38)
      ..lineTo(26, 38)
      ..quadraticBezierTo(42, 32, 53, 14)
      ..quadraticBezierTo(49, 50, 53, 86)
      ..quadraticBezierTo(42, 68, 26, 62)
      ..lineTo(10, 62)
      ..quadraticBezierTo(15, 50, 10, 38)
      ..close();
  }

  void flame(double x, double base, double h) {
    final w = h * .36;
    p
      ..moveTo(x + h * .04, base - h)
      ..cubicTo(x + w * .3, base - h * .72, x + w * 1.15, base - h * .52, x + w, base - h * .24)
      ..cubicTo(x + w * .82, base + h * .06, x - w * .82, base + h * .06, x - w, base - h * .24)
      ..cubicTo(x - w * 1.12, base - h * .5, x - w * .1, base - h * .62, x + h * .04, base - h)
      ..close()
      ..moveTo(x, base - h * .42)
      ..cubicTo(x + w * .5, base - h * .22, x + w * .42, base - h * .06, x, base - h * .05)
      ..cubicTo(x - w * .42, base - h * .06, x - w * .4, base - h * .2, x, base - h * .42)
      ..close();
  }

  void holder() {
    p
      ..moveTo(33, 50)
      ..quadraticBezierTo(50, 45, 67, 50)
      ..lineTo(67, 84)
      ..quadraticBezierTo(82, 84, 86, 90)
      ..lineTo(80, 96)
      ..lineTo(20, 96)
      ..lineTo(14, 90)
      ..quadraticBezierTo(18, 84, 33, 84)
      ..close();
  }

  Path turned(Path q, double x, double y, double turn) => q.transform((Matrix4.translationValues(x, y, 0)..rotateZ(turn)).storage);
  Path union(Path a, Path b) => pathOp(PathOperation.union, a, b);

  switch (g) {
    case Glyph.sound:
      horn();
      crescent(44, 50, 24, -46, 92, 9);
      crescent(44, 50, 43, -50, 100, 11);
    case Glyph.soundOff:
      horn();
      p.addPath(union(polygon([60, 36, 66, 32, 80, 46, 94, 64, 90, 68, 75, 55]), polygon([94, 36, 90, 32, 75, 45, 60, 64, 66, 68, 80, 54])), Offset.zero);
    case Glyph.music:
      final head = Path()..addOval(const Rect.fromLTWH(-15, -11, 30, 22));
      p.addPath(
        union(
          union(polygon([33, 24, 90, 8, 84, 30, 41, 41, 41, 74, 33, 74]), polygon([76, 20, 84, 18, 84, 62, 76, 62])),
          union(turned(head, 27, 76, -.42), turned(head, 70, 64, -.42)),
        ),
        Offset.zero,
      );
    case Glyph.musicOff || Glyph.vibrationOff:
      // Struck through, with air around the stroke.
      final gap = polygon([3, 12, 14, 3, 97, 86, 86, 97]), bar = polygon([6, 13, 13, 6, 94, 88, 88, 94]);
      p.addPath(pathOp(PathOperation.difference, glyphPath(g == Glyph.musicOff ? Glyph.music : Glyph.vibration), gap), Offset.zero);
      p.addPath(bar, Offset.zero);
    case Glyph.vibration:
      p.addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(33, 14, 67, 86), const Radius.circular(6)));
      p.addRect(const Rect.fromLTRB(39, 24, 61, 70));
      circle(50, 78, 3.4);
      for (final s in [-1.0, 1.0]) {
        poly([50 + s * 23, 26, 50 + s * 31, 38, 50 + s * 24, 50, 50 + s * 31, 62, 50 + s * 23, 74, 50 + s * 35, 62, 50 + s * 29, 50, 50 + s * 35, 38]);
        poly([50 + s * 37, 33, 50 + s * 45, 42, 50 + s * 39, 50, 50 + s * 45, 58, 50 + s * 37, 67, 50 + s * 50, 58, 50 + s * 44, 50, 50 + s * 50, 42]);
      }
    case Glyph.flash:
      p.addPolygon([for (var i = 0; i < 20; i++) polar(50, 50, i.isOdd ? 17 : (i % 4 == 0 ? 47 : 33), i * 18 - 90)], true);
      circle(50, 50, 8.5);
    case Glyph.pause:
      poly([24, 14, 44, 18, 41, 50, 44, 82, 24, 86, 28, 50]);
      poly([56, 18, 76, 14, 72, 50, 76, 86, 56, 82, 59, 50]);
    case Glyph.back:
      poly([8, 50, 50, 14, 43, 38, 92, 33, 85, 50, 92, 67, 43, 62, 50, 86]);
    case Glyph.next:
      poly([92, 50, 50, 14, 57, 38, 8, 33, 15, 50, 8, 67, 57, 62, 50, 86]);
    case Glyph.up:
      poly([50, 4, 88, 48, 63, 41, 68, 94, 50, 86, 32, 94, 37, 41, 12, 48]);
    case Glyph.down:
      poly([50, 96, 88, 52, 63, 59, 68, 6, 50, 14, 32, 6, 37, 59, 12, 52]);
    case Glyph.close:
      p.addPath(union(polygon([16, 10, 56, 45, 90, 84, 84, 90, 45, 56, 10, 16]), polygon([84, 10, 90, 16, 56, 56, 16, 90, 10, 84, 45, 45])), Offset.zero);
    case Glyph.check:
      p
        ..moveTo(8, 54)
        ..lineTo(24, 44)
        ..quadraticBezierTo(34, 54, 41, 66)
        ..quadraticBezierTo(60, 32, 94, 10)
        ..quadraticBezierTo(64, 46, 44, 92)
        ..quadraticBezierTo(28, 68, 8, 54)
        ..close();
    case Glyph.swapSeats || Glyph.spin:
      // Two blades chasing each other around the table.
      for (final s in [0.0, 180.0]) {
        const n = 18;
        Offset edge(int i, double side) => polar(50, 50, 34 + side * 6.5 * math.sin(math.pi / 2 * i / n), -124 + s + 118 * i / n);
        p.addPolygon([
          for (var i = 0; i <= n; i++) edge(i, 1),
          polar(50, 50, 49, -10 + s),
          polar(50, 50, 33, 30 + s),
          polar(50, 50, 17, -14 + s),
          for (var i = n; i >= 0; i--) edge(i, -1),
        ], true);
      }
      if (g == Glyph.swapSeats) {
        circle(50, 50, 8);
      } else {
        poly([50, 30, 56, 50, 50, 70, 44, 50]);
      }
    case Glyph.faceToFace:
      for (final s in [1.0, -1.0]) {
        circle(50, 50 - s * 38, 11);
        p
          ..moveTo(22, 50 - s * 11)
          ..quadraticBezierTo(26, 50 - s * 27, 50, 50 - s * 26)
          ..quadraticBezierTo(74, 50 - s * 27, 78, 50 - s * 11)
          ..close();
      }
      poly([6, 50, 28, 45.5, 72, 45.5, 94, 50, 72, 54.5, 28, 54.5]);
    case Glyph.sideBySide:
      for (final x in [27.0, 73.0]) {
        circle(x, 27, 12.5);
        p
          ..moveTo(x - 23, 68)
          ..quadraticBezierTo(x - 20, 43, x, 43)
          ..quadraticBezierTo(x + 20, 43, x + 23, 68)
          ..close();
      }
      poly([4, 81, 20, 76, 80, 76, 96, 81, 80, 86, 20, 86]);
    case Glyph.quickDraw:
      // A pistol out of its holster, with speed cuts.
      p
        ..moveTo(22, 20)
        ..lineTo(94, 17)
        ..lineTo(94, 32)
        ..lineTo(60, 35)
        ..quadraticBezierTo(60, 50, 46, 50)
        ..lineTo(40, 50)
        ..quadraticBezierTo(36, 68, 39, 86)
        ..quadraticBezierTo(26, 94, 11, 86)
        ..quadraticBezierTo(18, 64, 20, 46)
        ..quadraticBezierTo(13, 40, 8, 26)
        ..close()
        ..moveTo(44, 37)
        ..lineTo(53, 36.5)
        ..quadraticBezierTo(52, 44, 43, 44)
        ..close();
      cut(54, 62, 96, 57, 8, .3);
      cut(50, 77, 84, 73, 8, .3);
      cut(48, 92, 70, 89, 7, .3);
    case Glyph.chance:
      // A die seen from the corner.
      poly([50, 5, 90, 26, 50, 47, 10, 26]);
      poly([8, 32, 47, 52.5, 47, 95, 8, 74]);
      poly([92, 32, 92, 74, 53, 95, 53, 52.5]);
      p
        ..addOval(const Rect.fromLTWH(41, 20.5, 18, 11))
        ..addOval(const Rect.fromLTWH(14, 45, 10, 14))
        ..addOval(const Rect.fromLTWH(30, 70, 10, 14))
        ..addOval(const Rect.fromLTWH(59, 72, 10, 14))
        ..addOval(const Rect.fromLTWH(67.5, 57, 10, 14))
        ..addOval(const Rect.fromLTWH(76, 42.5, 10, 14));
    case Glyph.skull:
      p
        ..moveTo(50, 5)
        ..cubicTo(80, 4, 92, 27, 88, 50)
        ..cubicTo(87, 59, 80, 62, 75, 66)
        ..quadraticBezierTo(74, 76, 72, 84)
        ..lineTo(65, 80)
        ..lineTo(61, 93)
        ..lineTo(54, 84)
        ..lineTo(50, 96)
        ..lineTo(46, 84)
        ..lineTo(39, 93)
        ..lineTo(35, 80)
        ..lineTo(28, 84)
        ..quadraticBezierTo(26, 76, 25, 66)
        ..cubicTo(20, 62, 13, 59, 12, 50)
        ..cubicTo(8, 27, 20, 4, 50, 5)
        ..close()
        ..moveTo(20, 45)
        ..quadraticBezierTo(30, 36, 43, 47)
        ..quadraticBezierTo(43, 61, 31, 62)
        ..quadraticBezierTo(20, 58, 20, 45)
        ..close()
        ..moveTo(80, 45)
        ..quadraticBezierTo(70, 36, 57, 47)
        ..quadraticBezierTo(57, 61, 69, 62)
        ..quadraticBezierTo(80, 58, 80, 45)
        ..close()
        ..moveTo(50, 55)
        ..lineTo(57, 71)
        ..lineTo(50, 68)
        ..lineTo(43, 71)
        ..close();
    case Glyph.candle:
      flame(50, 42, 38);
      holder();
      p
        ..moveTo(39, 53)
        ..lineTo(45, 52)
        ..quadraticBezierTo(45, 64, 42, 72)
        ..quadraticBezierTo(39, 64, 39, 53)
        ..close();
    case Glyph.candleOut:
      holder();
      p
        ..addRect(const Rect.fromLTRB(39, 56, 61, 84))
        ..moveTo(49, 42)
        ..cubicTo(32, 32, 66, 26, 46, 4)
        ..cubicTo(80, 24, 46, 32, 54, 42)
        ..close();
    case Glyph.clock:
      ring(50, 55, 40, 9);
      poly([41, 2, 59, 2, 56, 13, 44, 13]);
      p.addPath(union(polygon([50, 26, 54.5, 52, 50, 62, 45.5, 52]), polygon([42, 51, 54, 53, 73, 67, 50, 60])), Offset.zero);
    case Glyph.eye:
      p
        ..moveTo(2, 52)
        ..quadraticBezierTo(26, 18, 50, 18)
        ..quadraticBezierTo(74, 18, 98, 52)
        ..quadraticBezierTo(74, 84, 50, 84)
        ..quadraticBezierTo(26, 84, 2, 52)
        ..close()
        ..moveTo(15, 52)
        ..quadraticBezierTo(32, 74, 50, 74)
        ..quadraticBezierTo(68, 74, 85, 52)
        ..quadraticBezierTo(68, 29, 50, 29)
        ..quadraticBezierTo(32, 29, 15, 52)
        ..close();
      circle(50, 51, 18);
      p.addOval(const Rect.fromLTRB(46, 39, 54, 63));
    case Glyph.hand:
      // Open palm, fingers up: cover the table.
      Path finger(double x, double top, double w, double lean) =>
          turned(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-w / 2, top, w / 2, 20), Radius.circular(w / 2))), x, 56, lean);
      var hand = Path()
        ..moveTo(25, 50)
        ..lineTo(76, 50)
        ..quadraticBezierTo(80, 74, 66, 96)
        ..lineTo(36, 96)
        ..quadraticBezierTo(24, 84, 25, 50)
        ..close();
      for (final f in [finger(31.5, -40, 11.6, -.13), finger(44.5, -51, 12, -.04), finger(57.8, -48, 12, .05), finger(70.4, -35, 11, .17)]) {
        hand = union(hand, f);
      }
      hand = union(
        hand,
        Path()
          ..moveTo(27, 60)
          ..quadraticBezierTo(16, 50, 7, 50)
          ..quadraticBezierTo(2, 55, 8, 61)
          ..quadraticBezierTo(22, 74, 36, 94)
          ..close(),
      );
      p.addPath(hand, Offset.zero);
      p
        ..moveTo(31, 67)
        ..quadraticBezierTo(48, 72, 71, 59)
        ..quadraticBezierTo(50, 79, 31, 67)
        ..close()
        ..moveTo(43, 91)
        ..quadraticBezierTo(41, 79, 54, 73)
        ..quadraticBezierTo(48, 81, 49, 91)
        ..close();
    case Glyph.lock:
      p
        ..moveTo(26, 46)
        ..lineTo(26, 32)
        ..cubicTo(26, -2, 74, -2, 74, 32)
        ..lineTo(74, 46)
        ..lineTo(62, 46)
        ..lineTo(62, 32)
        ..cubicTo(62, 14, 38, 14, 38, 32)
        ..lineTo(38, 46)
        ..close()
        ..moveTo(16, 46)
        ..lineTo(84, 46)
        ..quadraticBezierTo(80, 72, 84, 92)
        ..quadraticBezierTo(50, 100, 16, 92)
        ..quadraticBezierTo(20, 72, 16, 46)
        ..close()
        ..moveTo(50, 58)
        ..cubicTo(60, 58, 61, 69, 54, 72)
        ..lineTo(57, 86)
        ..lineTo(43, 86)
        ..lineTo(46, 72)
        ..cubicTo(39, 69, 40, 58, 50, 58)
        ..close();
    case Glyph.chain:
      Path link(double x, double y) => turned(
        pathOp(
          PathOperation.difference,
          Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 50, height: 32), const Radius.circular(16))),
          Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 32, height: 14), const Radius.circular(7))),
        ),
        x,
        y,
        .785,
      );
      p.addPath(link(27, 27), Offset.zero);
      p.addPath(link(73, 73), Offset.zero);
      bar(37, 37, 63, 63, 9);
    case Glyph.shellLive:
      // Tall brass, and the sun on the hull.
      p.addRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(29, 3, 71, 57), topLeft: const Radius.circular(7), topRight: const Radius.circular(7)));
      p.addPath(Path()..addPolygon([for (var i = 0; i < 20; i++) polar(50, 31, i.isEven ? 17 : 9.5, i * 18 - 90)], true), Offset.zero);
      circle(50, 31, 5);
      p.addRect(const Rect.fromLTRB(28, 61, 72, 70));
      p.addRect(const Rect.fromLTRB(28, 73, 72, 87));
      p.addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(23, 90, 77, 98), const Radius.circular(2)));
    case Glyph.shellBlank:
      // Hollow hull with two bands, a rolled lip and a short brass.
      p
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(26, 2, 74, 9), const Radius.circular(2)))
        ..addRect(const Rect.fromLTRB(29, 12, 71, 74))
        ..addRect(const Rect.fromLTRB(35, 18, 65, 25))
        ..addRect(const Rect.fromLTRB(35, 35, 65, 42))
        ..addRect(const Rect.fromLTRB(35, 52, 65, 68))
        ..addRect(const Rect.fromLTRB(28, 78, 72, 87))
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(23, 90, 77, 98), const Radius.circular(2)));
    case Glyph.saw:
      final teeth = <double>[6, 34];
      for (var i = 0; i < 9; i++) {
        teeth.addAll([6 + i * 6.6, 46.0 + i * 1.1, 9.5 + i * 6.6, 56.0 + i * 1.1]);
      }
      p.addPath(
        union(
          polygon([...teeth, 66, 58, 66, 26]),
          Path()
            ..fillType = PathFillType.evenOdd
            ..addPath(polygon([62, 22, 84, 16, 97, 30, 94, 74, 80, 80, 66, 64]), Offset.zero)
            ..addPath(polygon([74, 32, 84, 28, 88, 36, 86, 62, 79, 64, 74, 54]), Offset.zero),
        ),
        Offset.zero,
      );
    case Glyph.pencil:
      poly([72, 6, 94, 28, 84, 38, 62, 16]);
      poly([57, 21, 79, 43, 32, 88, 12, 68]);
      poly([8, 74, 26, 92, 4, 96]);
    case Glyph.book:
      p
        ..moveTo(47, 20)
        ..quadraticBezierTo(28, 8, 6, 14)
        ..lineTo(6, 80)
        ..quadraticBezierTo(28, 74, 47, 88)
        ..close()
        ..moveTo(53, 20)
        ..quadraticBezierTo(72, 8, 94, 14)
        ..lineTo(94, 80)
        ..quadraticBezierTo(72, 74, 53, 88)
        ..close();
      for (final y in [30.0, 44.0, 58.0]) {
        poly([15, y - 2, 38, y + 3, 38, y + 8, 15, y + 3]);
        poly([85, y - 2, 62, y + 3, 62, y + 8, 85, y + 3]);
      }
    case Glyph.gear:
      p.addPolygon([
        for (var i = 0; i < 8; i++)
          for (final (r, a) in const [(35.0, -16.0), (47.0, -10.5), (47.0, 10.5), (35.0, 16.0)]) polar(50, 50, r, i * 45 + a),
      ], true);
      ring(50, 50, 21, 7);
    case Glyph.tally:
      // Four strokes and the one that closes the account.
      var all = Path();
      for (final (x, lean) in const [(17.0, 2.0), (36.0, -1.0), (55.0, 1.0), (74.0, -2.0)]) {
        all = union(all, polygon([x - lean, 8, x + 6, 46, x + lean, 94, x - 6, 50]));
      }
      p.addPath(union(all, polygon([0, 76, 44, 44, 98, 22, 52, 58])), Offset.zero);
    case Glyph.point:
      // The pointing hand of old notices, cuff and all.
      final hand = Path()
        ..moveTo(25, 35)
        ..cubicTo(33, 32, 35, 22, 44, 21)
        ..cubicTo(51, 20, 56, 25, 61, 29)
        ..lineTo(91, 29)
        ..cubicTo(100, 29, 100, 43, 91, 43)
        ..lineTo(68, 43)
        ..cubicTo(77, 43, 77, 55, 68, 55)
        ..cubicTo(75, 55, 75, 66, 65, 66)
        ..cubicTo(71, 66, 70, 77, 60, 77)
        ..lineTo(47, 77)
        ..cubicTo(37, 77, 32, 70, 25, 68)
        ..close();
      final folds = Path()
        ..addPolygon(const [Offset(41, 41), Offset(52, 40.4), Offset(68, 41.4), Offset(68, 44.4), Offset(52, 44)], true)
        ..addPolygon(const [Offset(49, 55), Offset(60, 53.4), Offset(70, 53.6), Offset(70, 56.6), Offset(60, 56.8)], true)
        ..addPolygon(const [Offset(49, 66), Offset(59, 64.4), Offset(67, 64.6), Offset(67, 67.6), Offset(59, 67.8)], true)
        ..addPolygon(const [Offset(40, 33), Offset(50, 29.4), Offset(61, 27.6), Offset(63, 30.6), Offset(51, 32.6)], true);
      p.addPath(pathOp(PathOperation.difference, hand, folds), Offset.zero);
      p.addRRect(RRect.fromLTRBR(2, 27, 20, 76, const Radius.circular(4)));
      for (final y in const [40.0, 51.5, 63.0]) {
        circle(11, y, 2.8);
      }
    case Glyph.key:
      Path bar(double l, double t, double r, double b) => Path()..addRect(Rect.fromLTRB(l, t, r, b));
      Path disc(double r) => Path()..addOval(Rect.fromCircle(center: const Offset(0, -31), radius: r));
      Path less(Path a, Path b) => pathOp(PathOperation.difference, a, b);
      var key = union(disc(25), bar(-6.5, -14, 6.5, 60));
      key = union(key, bar(-12, -9, 12, -1));
      key = union(key, bar(4, 25, 31, 55));
      key = less(less(key, bar(16, 38, 22, 58)), disc(13.5));
      p.addPath(turned(key, 47, 53, -.785), Offset.zero);
  }
  return p;
}
