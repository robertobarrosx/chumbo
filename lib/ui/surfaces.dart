import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'grit.dart';
import 'theme.dart';

/// Procedural materials. All of these are slow on purpose and must only be
/// called from inside a bake (see bakery.dart). The light always comes from the
/// top of the owner's view, like the lamp in the room.

/// Corner treatment of metal plates.
enum Cut { round, scoop, chamfer }

/// An outline that can be inset evenly for bevels and grooves.
abstract class Outline {
  const Outline();
  Rect get rect;
  Path at([double inset = 0]);
}

/// Any straight-sided plate, given by its corners in clockwise order.
class PolyShape extends Outline {
  final List<Offset> points;
  const PolyShape(this.points);

  /// A big arrow: a plate whose top (or bottom) edge rises to a point and whose
  /// opposite edge is notched to match.
  factory PolyShape.arrow(Rect r, {required bool up, double rise = 58, double notch = 22, double chip = 16}) {
    final c = r.center.dx, pts = [
      Offset(r.left, r.top + rise + chip),
      Offset(r.left + chip * .8, r.top + rise - chip * .1),
      Offset(c, r.top),
      Offset(r.right - chip * .8, r.top + rise - chip * .1),
      Offset(r.right, r.top + rise + chip),
      Offset(r.right, r.bottom - chip),
      Offset(r.right - chip, r.bottom),
      Offset(c, r.bottom - notch),
      Offset(r.left + chip, r.bottom),
      Offset(r.left, r.bottom - chip),
    ];
    if (up) return PolyShape(pts);
    return PolyShape([for (final p in pts.reversed) Offset(p.dx, r.top + r.bottom - p.dy)]);
  }

  @override
  Rect get rect {
    var r = Rect.fromPoints(points[0], points[1]);
    for (final p in points) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    return r;
  }

  @override
  Path at([double inset = 0]) {
    if (inset == 0) return Path()..addPolygon(points, true);
    final n = points.length, out = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = points[(i + n - 1) % n], b = points[i], c = points[(i + 1) % n];
      final u = (b - a) / (b - a).distance, v = (c - b) / (c - b).distance;
      // Clockwise in a y-down space: the inside is to the right of travel.
      final nu = Offset(-u.dy, u.dx), nv = Offset(-v.dy, v.dx);
      final k = 1 + nu.dx * nv.dx + nu.dy * nv.dy;
      out.add(b + (nu + nv) * (inset / math.max(.2, k)));
    }
    return Path()..addPolygon(out, true);
  }
}

/// A rectangular plate with worked corners.
class PlateShape extends Outline {
  @override
  final Rect rect;
  final double corner;
  final Cut cut;
  const PlateShape(this.rect, {this.corner = 22, this.cut = Cut.scoop});

  @override
  Path at([double inset = 0]) {
    final r = rect.deflate(inset);
    switch (cut) {
      case Cut.round:
        return Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(math.max(1, corner - inset))));
      case Cut.chamfer:
        final c = math.max(.5, corner - inset * .586);
        return Path()..addPolygon([
          Offset(r.left + c, r.top),
          Offset(r.right - c, r.top),
          Offset(r.right, r.top + c),
          Offset(r.right, r.bottom - c),
          Offset(r.right - c, r.bottom),
          Offset(r.left + c, r.bottom),
          Offset(r.left, r.bottom - c),
          Offset(r.left, r.top + c),
        ], true);
      case Cut.scoop:
        final c = math.max(.5, corner - inset * .414), arc = Radius.circular(c);
        return Path()
          ..moveTo(r.left + c, r.top)
          ..lineTo(r.right - c, r.top)
          ..arcToPoint(Offset(r.right, r.top + c), radius: arc, clockwise: false)
          ..lineTo(r.right, r.bottom - c)
          ..arcToPoint(Offset(r.right - c, r.bottom), radius: arc, clockwise: false)
          ..lineTo(r.left + c, r.bottom)
          ..arcToPoint(Offset(r.left, r.bottom - c), radius: arc, clockwise: false)
          ..lineTo(r.left, r.top + c)
          ..arcToPoint(Offset(r.left + c, r.top), radius: arc, clockwise: false)
          ..close();
    }
  }
}

/// A paint that tiles [tex] in core pixels; invisible until textures load.
Paint grit(
  ui.Image? tex,
  BlendMode mode,
  double alpha, {
  double sx = .82,
  double? sy,
  Offset at = Offset.zero,
  double turn = 0,
  Color? tint,
}) {
  if (tex == null) return Paint()..color = const Color(0x00000000);
  final m = Matrix4.translationValues(at.dx, at.dy, 0)
    ..rotateZ(turn)
    ..multiply(Matrix4.diagonal3Values(sx, sy ?? sx, 1));
  final p = Paint()
    ..shader = ui.ImageShader(tex, TileMode.repeated, TileMode.repeated, m.storage, filterQuality: FilterQuality.medium)
    ..blendMode = mode
    ..color = Color.fromRGBO(0, 0, 0, alpha);
  if (tint != null) p.colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
  return p;
}

Paint _down(Rect r, List<Color> colors, List<double> stops, [BlendMode mode = BlendMode.srcOver]) => Paint()
  ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, colors, stops)
  ..blendMode = mode;

Paint _pool(Offset at, double radius, Color color, {BlendMode mode = BlendMode.srcOver, double squash = 1}) => Paint()
  ..shader = ui.Gradient.radial(
    at,
    radius,
    [color, color.withValues(alpha: 0)],
    const [0, 1],
    TileMode.clamp,
    (Matrix4.translationValues(at.dx, at.dy, 0)
          ..multiply(Matrix4.diagonal3Values(1, squash, 1))
          ..multiply(Matrix4.translationValues(-at.dx, -at.dy, 0)))
        .storage,
  )
  ..blendMode = mode;

/// Soft cast shadow plus a tight contact shadow.
void paintShadow(Canvas c, Path shape, {double lift = 14, double strength = 1}) {
  c.drawPath(
    shape.shift(Offset(0, lift)),
    Paint()
      ..color = Color.fromRGBO(4, 1, 0, .55 * strength)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, lift * .95),
  );
  c.drawPath(
    shape.shift(Offset(0, lift * .32)),
    Paint()
      ..color = Color.fromRGBO(4, 1, 0, .6 * strength)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, lift * .26),
  );
}

/// Handling rubs an [edge] pale, here more and there less.
void paintWear(Canvas c, Path edge, Color color, double strength, [Offset at = Offset.zero]) {
  final r = edge.getBounds().inflate(8);
  c.saveLayer(r, Paint()..color = Color.fromRGBO(0, 0, 0, strength));
  c.drawPath(edge, _line(6, color.withValues(alpha: .55), 1.8));
  c.drawPath(edge, _line(2.8, color));
  c.drawRect(r, grit(Grit.cloud, BlendMode.dstOut, 1, sx: .55, at: at));
  c.drawRect(r, grit(Grit.wear, BlendMode.dstOut, 1, sx: 1.1, at: at));
  c.restore();
}

/// Palette of a cast or rolled metal, from hot spot to deepest recess.
class Metal {
  final Color spec, light, mid, deep, dark, tarnish;
  final bool rolled;

  /// Hue everything drifts to in the end, so wear and dirt never turn khaki.
  final Color? wash;
  const Metal(this.spec, this.light, this.mid, this.deep, this.dark, this.tarnish, {this.rolled = true, this.wash});

  static const brass = Metal(Tone.brassSpec, Tone.brassLight, Tone.brass, Tone.brassDeep, Tone.brassDark, Color(0xFF2E1B08), wash: Color(0x9ED08A24));

  /// Bronze gone dark with candle smoke: plates waiting for their turn, with
  /// their letters painted pale.
  static const smoked = Metal(Color(0xFFC9A66A), Color(0xFF6B4F2C), Color(0xFF402C17), Color(0xFF26180B), Color(0xFF120A04), Color(0xFF0E0703), wash: Color(0x66482A10));

  /// The same brass nobody polishes.
  static const oldBrass = Metal(Color(0xFFE8CE98), Color(0xFFC4A167), Color(0xFFA17F4A), Color(0xFF6E522B), Color(0xFF35240F), Color(0xFF2A1B0C), wash: Color(0x8FB0752B));
  static const lead = Metal(Tone.leadSpec, Tone.leadLight, Tone.lead, Tone.leadDeep, Tone.leadDark, Color(0xFF15181A), rolled: false);

  /// Blood-red enamel over iron, for what cannot be undone.
  static const enamel = Metal(Color(0xFFFFC2A4), Color(0xFFC4413A), Color(0xFF931F1D), Color(0xFF5E0F10), Color(0xFF2A0606), Color(0xFF1C0303), rolled: false);

  /// Old cream enamel, the sign of what does no harm.
  static const bone = Metal(Color(0xFFFFFDF3), Color(0xFFF2E8CF), Color(0xFFE0D2B2), Color(0xFFA8977A), Color(0xFF4A3F2E), Color(0xFF3A2C18), rolled: false);

  /// Cast iron, almost black.
  static const iron = Metal(Color(0xFFAEB4B6), Color(0xFF565C60), Color(0xFF373C40), Color(0xFF202427), Color(0xFF0B0D0E), Color(0xFF060708), rolled: false);
}

/// A thick metal plate: extruded side, bevel, brushed face, tarnish, scratches.
void paintMetal(
  Canvas c,
  Outline shape, {
  Metal metal = Metal.brass,
  int seed = 1,
  double depth = 8,
  double bevel = 7,
  bool groove = true,
  double tarnish = 1,
  double shine = 1,
}) {
  final r = shape.rect, rnd = math.Random(seed), outer = shape.at(), face = shape.at(bevel);
  final off = Offset(rnd.nextDouble() * 400, rnd.nextDouble() * 400);

  // The side of the plate, seen because the lamp looks from above.
  for (var i = depth; i > 0; i -= .8) {
    c.drawPath(outer.shift(Offset(0, i)), Paint()..color = Color.lerp(metal.deep, metal.tarnish, .35 + .65 * i / depth)!);
  }

  // Bevel ring: catches the lamp above, falls into shadow below.
  c.drawPath(outer, _down(r, [metal.spec, metal.light, metal.mid, metal.deep, metal.dark], const [0, .07, .4, .82, 1]));

  c.save();
  c.clipPath(face);
  c.drawRect(r, _down(r, [
    Color.lerp(metal.light, metal.mid, .35)!,
    Color.lerp(metal.mid, metal.light, .12)!,
    metal.mid,
    Color.lerp(metal.mid, metal.deep, .62)!,
  ], const [0, .3, .58, 1]));
  c.restore();

  c.save();
  c.clipPath(outer);
  if (metal.rolled) {
    c.drawRect(r, grit(Grit.brushed, BlendMode.overlay, .46, sx: 1.9, sy: .74, at: off));
    c.drawRect(r, grit(Grit.grain, BlendMode.softLight, .4, sx: .7, at: off));
  } else {
    c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .55, sx: 1.05, at: off));
    c.drawRect(r, grit(Grit.cloud, BlendMode.softLight, .42, sx: 1.5, at: off, tint: const Color(0xFFFFFFFF)));
  }

  // Broad reflection of the lamp, off-centre so no two plates match.
  final hot = r.left + r.width * (.24 + rnd.nextDouble() * .3);
  c.drawRect(r, _pool(Offset(hot, r.top - r.height * .1), r.width * .62, metal.spec.withValues(alpha: .62 * shine), mode: BlendMode.softLight, squash: math.min(1, r.height / r.width * 2.2)));
  c.drawRect(r, _pool(Offset(hot, r.top), r.width * .34, metal.spec.withValues(alpha: .3 * shine), mode: BlendMode.screen, squash: math.min(1, r.height / r.width * 1.7)));

  // Tarnish gathers in blotches and along the edges, where no cloth reaches.
  c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .42 * tarnish, sx: 2.1, sy: 1.5, at: off * 1.7, tint: metal.tarnish));
  c.drawPath(
    face,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = metal.tarnish.withValues(alpha: .42 * tarnish)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11)
      ..blendMode = BlendMode.multiply,
  );
  if (metal.rolled) {
    c.saveLayer(r, Paint()..blendMode = BlendMode.softLight);
    c.drawPath(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..color = Tone.verdigris.withValues(alpha: .3 * tarnish)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    c.drawRect(r, grit(Grit.cloud, BlendMode.dstIn, 1, sx: 1.1, at: off * .6));
    c.restore();
  }

  // Pits and dings.
  c.drawRect(r, grit(Grit.speck, BlendMode.multiply, .42 * tarnish, sx: 1.05, at: off * 1.3, tint: metal.tarnish));
  final area = r.width * r.height;
  for (var i = 0; i < area / 5200; i++) {
    final a = Offset(r.left + rnd.nextDouble() * r.width, r.top + rnd.nextDouble() * r.height);
    final ang = (rnd.nextDouble() - .5) * (rnd.nextInt(5) == 0 ? 3 : .7), len = 8 + math.pow(rnd.nextDouble(), 3) * 110;
    final b = a + Offset(math.cos(ang), math.sin(ang)) * len.toDouble(), k = .08 + rnd.nextDouble() * .2;
    c.drawLine(a, b, Paint()..strokeWidth = .9..color = metal.dark.withValues(alpha: k));
    c.drawLine(a.translate(0, 1.1), b.translate(0, 1.1), Paint()..strokeWidth = .8..color = metal.spec.withValues(alpha: k * .9));
  }

  if (metal.wash != null) c.drawRect(r, Paint()..blendMode = BlendMode.color..color = metal.wash!);

  // Bevel inner crease, then the hairline that makes the face look machined.
  c.drawPath(face.shift(const Offset(0, -.8)), _line(1.6, metal.dark.withValues(alpha: .5)));
  c.drawPath(face.shift(const Offset(0, .9)), _line(1.3, metal.spec.withValues(alpha: .55)));
  if (groove) {
    final g = shape.at(bevel + 9);
    c.drawPath(g.shift(const Offset(0, 1.7)), _line(1.6, metal.spec.withValues(alpha: .62)));
    c.drawPath(g, _line(2.4, metal.dark.withValues(alpha: .86)));
  }

  // Handling wears the top edge bright, in broken runs.
  for (final m in outer.computeMetrics()) {
    for (var d = rnd.nextDouble() * 20; d < m.length;) {
      final run = 5 + rnd.nextDouble() * 46;
      final mid = m.getTangentForOffset(math.min(m.length, d + run / 2))?.position ?? r.center;
      final up = 1 - (mid.dy - r.top) / r.height;
      c.drawPath(m.extractPath(d, math.min(m.length, d + run)), _line(2.2 + rnd.nextDouble() * 1.6, metal.spec.withValues(alpha: (.18 + .74 * up) * (.45 + .55 * rnd.nextDouble()))));
      d += run + rnd.nextDouble() * 26;
    }
  }
  c.restore();
}

Paint _line(double w, Color color, [double blur = 0]) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;
  if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
  return p;
}

/// A countersunk slotted screw.
void paintScrew(Canvas c, Offset at, double r, {double turn = .5, Metal metal = Metal.brass}) {
  c.drawCircle(at, r * 1.32, Paint()..color = metal.tarnish.withValues(alpha: .75)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .16));
  c.drawArc(Rect.fromCircle(center: at, radius: r * 1.22), .35, math.pi - .7, false, _line(r * .13, metal.spec.withValues(alpha: .7)));
  final head = Rect.fromCircle(center: at, radius: r);
  c.drawCircle(at, r, Paint()..shader = ui.Gradient.linear(head.topLeft, head.bottomRight, [metal.spec, metal.light, metal.mid, metal.dark], const [0, .22, .55, 1]));
  c.drawCircle(at, r * .8, Paint()..shader = ui.Gradient.radial(at.translate(-r * .25, -r * .35), r * 1.25, [metal.light, metal.mid, metal.deep], const [0, .5, 1]));
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(turn);
  final slot = Rect.fromCenter(center: Offset.zero, width: r * 1.72, height: r * .34);
  c.drawRect(slot.shift(Offset(0, r * .08)), Paint()..color = metal.spec.withValues(alpha: .75));
  c.drawRect(slot, Paint()..color = metal.tarnish);
  c.restore();
}

/// Outline of a sheet. Torn sides wander and fray; the others are only worn.
Path sheetPath(Rect r, int seed, {Set<AxisDirection> torn = const {}, double wear = 1.5, double tear = 6.5}) {
  final rnd = math.Random(seed), pts = <Offset>[];
  List<double> wander(int n, double amp, int every) {
    final knots = List.generate(n ~/ every + 2, (_) => (rnd.nextDouble() - .5) * 2 * amp);
    return List.generate(n, (i) {
      final t = i / every, k = t.floor(), f = t - k, s = f * f * (3 - 2 * f);
      return knots[k] + (knots[k + 1] - knots[k]) * s;
    });
  }

  void side(Offset a, Offset b, Offset normal, AxisDirection dir) {
    final len = (b - a).distance, rough = torn.contains(dir), step = rough ? 3.2 : 9.0, n = math.max(2, (len / step).round());
    final slow = wander(n, rough ? tear : wear, rough ? 14 : 9), fast = wander(n, rough ? tear * .34 : wear * .35, rough ? 2 : 3);
    for (var i = 0; i < n; i++) {
      // Corners stay put so neighbouring sides always meet.
      final t = i / n, ease = math.min(1.0, math.min(t, 1 - t) * len / 16);
      pts.add(Offset.lerp(a, b, t)! + normal * ((slow[i] + fast[i]) * ease));
    }
  }

  const k = 5.0;
  side(r.topLeft + const Offset(k, 0), r.topRight + const Offset(-k, 0), const Offset(0, 1), AxisDirection.up);
  side(r.topRight + const Offset(0, k), r.bottomRight + const Offset(0, -k), const Offset(-1, 0), AxisDirection.right);
  side(r.bottomRight + const Offset(-k, 0), r.bottomLeft + const Offset(k, 0), const Offset(0, -1), AxisDirection.down);
  side(r.bottomLeft + const Offset(0, -k), r.topLeft + const Offset(0, k), const Offset(1, 0), AxisDirection.left);
  return Path()..addPolygon(pts, true);
}

/// Old paper: fibres, foxing, burnt margins, optional creases and glass ring.
void paintPaper(
  Canvas c,
  Rect r, {
  int seed = 1,
  Set<AxisDirection> torn = const {},
  double age = 1,
  double thickness = 3,
  List<double> foldsX = const [],
  List<double> foldsY = const [],
  Offset? ring,
  bool shadow = true,
  Path? outline,
}) {
  final rnd = math.Random(seed), off = Offset(rnd.nextDouble() * 500, rnd.nextDouble() * 500);
  final sheet = outline ?? sheetPath(r, seed, torn: torn);
  if (shadow) paintShadow(c, sheet, lift: 15);
  for (var i = thickness; i > 0; i--) {
    c.drawPath(sheet.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFF9C7A48), const Color(0xFF5A3F20), i / thickness)!);
  }

  // Where it was torn, the pale core of the sheet shows.
  c.drawPath(sheet, Paint()..color = const Color(0xFFF6EBD0));
  final inner = outline ?? sheetPath(r.deflate(torn.isEmpty ? .6 : 1), seed + 77, torn: torn);
  c.save();
  c.clipPath(sheet);
  c.save();
  if (torn.isNotEmpty) {
    c.clipPath(inner.shift(Offset(
      (torn.contains(AxisDirection.left) ? 3.5 : 0) - (torn.contains(AxisDirection.right) ? 3.5 : 0),
      (torn.contains(AxisDirection.up) ? 3.5 : 0) - (torn.contains(AxisDirection.down) ? 3.5 : 0),
    )));
  }
  final long = math.max(r.width, r.height);
  c.drawRect(r, Paint()
    ..shader = ui.Gradient.radial(
      Offset(r.left + r.width * .42, r.top + r.height * .34),
      long * .78,
      [Tone.paperLight, Tone.paper, Color.lerp(Tone.paper, Tone.paperEdge, .72)!],
      const [0, .55, 1],
    ));
  c.restore();

  // Damp blotches at two scales, then tooth.
  c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .3 * age, sx: 3.4, sy: 2.9, at: off, tint: const Color(0xFFB98A50)));
  c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .2 * age, sx: 1.7, at: off * 1.9, turn: .7, tint: const Color(0xFFC79C62)));
  c.drawRect(r, grit(Grit.grain, BlendMode.overlay, .5, sx: .82, at: off));
  c.drawRect(r, grit(Grit.speck, BlendMode.multiply, .4 * age, sx: 1.7, at: off * .7, turn: 1.1, tint: const Color(0xFF7A5026)));

  // Fibres, some pale, some dark, a few long rag threads.
  final n = (r.width * r.height / 900).clamp(80, 1500).toInt();
  for (var i = 0; i < n; i++) {
    final a = Offset(r.left + rnd.nextDouble() * r.width, r.top + rnd.nextDouble() * r.height);
    final ang = rnd.nextDouble() * math.pi * 2, long = i % 23 == 0, len = long ? 34 + rnd.nextDouble() * 40 : 7 + rnd.nextDouble() * 17;
    final b = a + Offset(math.cos(ang), math.sin(ang)) * len, bend = Offset(-math.sin(ang), math.cos(ang)) * ((rnd.nextDouble() - .5) * len * .7);
    final mid = Offset.lerp(a, b, .5)! + bend, dark = rnd.nextBool();
    c.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy),
      _line(long ? 1.1 : .8, dark ? Color.fromRGBO(96, 60, 28, .1 + rnd.nextDouble() * .16) : Color.fromRGBO(255, 248, 226, .16 + rnd.nextDouble() * .24)),
    );
  }

  if (ring != null) {
    // Somebody rested a wet glass here.
    final rad = 92.0;
    c.saveLayer(Rect.fromCircle(center: ring, radius: rad + 20), Paint()..blendMode = BlendMode.multiply);
    c.drawCircle(ring, rad, _line(9, const Color(0xFFA0703A).withValues(alpha: .5), 1.4));
    c.drawCircle(ring, rad + 3.5, _line(1.8, const Color(0xFF74481D).withValues(alpha: .6), .5));
    c.drawCircle(ring, rad - 9, _line(20, const Color(0xFFB98A50).withValues(alpha: .22), 5));
    c.drawRect(Rect.fromCircle(center: ring, radius: rad + 20), grit(Grit.cloud, BlendMode.dstOut, .8, sx: 1.6, at: off));
    c.restore();
  }

  for (final fx in foldsX) {
    _crease(c, Offset(r.left + r.width * fx, r.top), Offset(r.left + r.width * fx + (rnd.nextDouble() - .5) * 6, r.bottom), rnd, vertical: true);
  }
  for (final fy in foldsY) {
    _crease(c, Offset(r.left, r.top + r.height * fy), Offset(r.right, r.top + r.height * fy + (rnd.nextDouble() - .5) * 6), rnd, vertical: false);
  }

  // Margins cooked by smoke and fingers.
  c.drawPath(sheet, _line(74, const Color(0xFF8A5524).withValues(alpha: .34 * age), 30)..blendMode = BlendMode.multiply);
  c.drawPath(sheet, _line(20, const Color(0xFF5E3512).withValues(alpha: .42 * age), 7)..blendMode = BlendMode.multiply);
  c.drawPath(sheet.shift(const Offset(0, 1.4)), _line(1.8, const Color(0xFFFFF6DD).withValues(alpha: .55)));
  c.restore();
}

void _crease(Canvas c, Offset a, Offset b, math.Random rnd, {required bool vertical}) {
  final n = 26, pts = <Offset>[
    for (var i = 0; i <= n; i++) Offset.lerp(a, b, i / n)! + (vertical ? Offset((rnd.nextDouble() - .5) * 2.2, 0) : Offset(0, (rnd.nextDouble() - .5) * 2.2)),
  ];
  final p = Path()..addPolygon(pts, false), side = vertical ? const Offset(2, 0) : const Offset(0, 2);
  c.drawPath(p.shift(side * -6), _line(22, const Color(0xFF7A5026).withValues(alpha: .16), 9)..blendMode = BlendMode.multiply);
  c.drawPath(p.shift(side * -.5), _line(1.7, const Color(0xFF6B4320).withValues(alpha: .38)));
  c.drawPath(p.shift(side * .45), _line(1.6, const Color(0xFFFFF7E0).withValues(alpha: .7)));
}

/// Dark bar-counter planks, chamfered and scorched at the edges.
/// [pale] goes from 0 (bar counter) to 1 (scrubbed board that takes burnt type).
void paintWood(Canvas c, PlateShape shape, {int seed = 1, int planks = 3, double depth = 16, double pale = 0}) {
  final r = shape.rect, rnd = math.Random(seed), outer = shape.at();
  for (var i = depth; i > 0; i--) {
    c.drawPath(outer.shift(Offset(0, i)), Paint()..color = Color.lerp(const Color(0xFF3A2212), const Color(0xFF120905), i / depth)!);
  }
  c.save();
  c.clipPath(outer);
  final h = r.height / planks;
  for (var i = 0; i < planks; i++) {
    final p = Rect.fromLTWH(r.left, r.top + i * h, r.width, h), tone = rnd.nextDouble();
    c.save();
    c.clipRect(p);
    c.drawRect(p, _down(p, [
      Color.lerp(Color.lerp(const Color(0xFF8A5E3A), const Color(0xFF744A2B), tone), const Color(0xFFE2B87D), pale)!,
      Color.lerp(Color.lerp(const Color(0xFF6E472A), const Color(0xFF5B3820), tone), const Color(0xFFCC9C62), pale)!,
    ], const [0, 1]));
    final off = Offset(rnd.nextDouble() * 900, rnd.nextDouble() * 900);
    c.drawRect(p, grit(Grit.figure, BlendMode.overlay, .95 - .5 * pale, sx: 3.2, sy: .62 + rnd.nextDouble() * .3, at: off, turn: (rnd.nextDouble() - .5) * .03));
    c.drawRect(p, grit(Grit.brushed, BlendMode.multiply, .3, sx: 1.9, sy: .9, at: off));
    c.drawRect(p, grit(Grit.cloud, BlendMode.multiply, .5 - .36 * pale, sx: 4, sy: 1.3, at: off, tint: const Color(0xFF2B170B)));
    // Shadowed joint, lit arris.
    c.drawRect(Rect.fromLTWH(p.left, p.bottom - 3.4, p.width, 3.4), Paint()..color = const Color(0xE6090402));
    c.drawRect(Rect.fromLTWH(p.left, p.bottom - 12, p.width, 10), _down(Rect.fromLTWH(p.left, p.bottom - 12, p.width, 10), const [Color(0x00140904), Color(0xA6140904)], const [0, 1]));
    c.drawRect(Rect.fromLTWH(p.left, p.top, p.width, 2.4), Paint()..color = const Color(0x59FFD9A0));
    c.restore();
  }
  c.drawRect(r, _pool(Offset(r.left + r.width * .42, r.top), r.width * .75, const Color(0x73FFD9A0), mode: BlendMode.softLight));
  // Scorched in proportion: a narrow plank would go dark all over, and pale
  // boards stay clean because somebody has to read them.
  final reach = math.min(1.0, r.shortestSide / 420), burn = 1 - .4 * pale;
  c.drawPath(outer, _line(10 + 54 * reach, const Color(0xFF120703).withValues(alpha: .72 * burn), 3 + 21 * reach)..blendMode = BlendMode.multiply);
  c.drawPath(outer, _line(16, const Color(0xFF0A0301).withValues(alpha: .7 * burn), 5)..blendMode = BlendMode.multiply);
  c.drawPath(shape.at(2.4), _line(2, const Color(0x40FFDFB0)));
  c.restore();
}

/// A pressed blob of sealing wax of radius [r]; draw the emblem over it.
void paintWax(Canvas c, Offset at, double r, {int seed = 1, Color wax = Tone.wax}) {
  final rnd = math.Random(seed), n = 72;
  final phase = List.generate(5, (_) => rnd.nextDouble() * math.pi * 2), amp = [.028, .026, .02, .014, .009];
  Path blob(double k, [double calm = 1]) => Path()
    ..addPolygon([
      for (var i = 0; i < n; i++)
        () {
          final a = i / n * math.pi * 2;
          var q = 1.0;
          for (var j = 0; j < 5; j++) {
            q += math.sin(a * (j + 2) + phase[j]) * amp[j] * calm;
          }
          return at + Offset(math.cos(a), math.sin(a)) * (r * k * q);
        }(),
    ], true);

  final edge = blob(1), deep = Color.lerp(wax, const Color(0xFF1A0203), .62)!, hot = Color.lerp(wax, const Color(0xFFFF9E7C), .44)!;
  final box = Rect.fromCircle(center: at, radius: r * 1.25);
  paintShadow(c, edge, lift: r * .1);
  c.drawPath(edge, Paint()..shader = ui.Gradient.radial(at.translate(-r * .2, -r * .5), r * 1.6, [Color.lerp(wax, hot, .1)!, Color.lerp(wax, deep, .12)!, deep], const [0, .45, 1]));
  c.save();
  c.clipPath(edge);
  // Fat rolled rim: lit above, dark below.
  c.drawPath(blob(.95).shift(Offset(0, r * .05)), _line(r * .12, hot.withValues(alpha: .6), r * .045));
  c.drawPath(blob(.97).shift(Offset(0, -r * .05)), _line(r * .13, deep.withValues(alpha: .85), r * .05)..blendMode = BlendMode.multiply);
  // Recess left by the die.
  final die = blob(.74, .18);
  c.drawPath(die.shift(Offset(0, -r * .02)), _line(r * .09, deep.withValues(alpha: .95), r * .03));
  c.drawPath(die, Paint()..shader = ui.Gradient.radial(at.translate(0, r * .3), r * 1.0, [Color.lerp(wax, hot, .06)!, Color.lerp(wax, deep, .5)!], const [0, 1]));
  c.drawPath(die.shift(Offset(0, r * .028)), _line(r * .026, hot.withValues(alpha: .8), r * .008));
  c.drawRect(box, grit(Grit.cloud, BlendMode.softLight, .45, sx: .9, at: at, tint: const Color(0xFFFFFFFF)));
  c.drawRect(box, grit(Grit.speck, BlendMode.multiply, .22, sx: 1.2, at: at, tint: deep));
  c.restore();
  // Wet glints on the rim.
  for (final (a0, sweep, w, k) in [(-2.45, .75, .055, .85), (-1.25, .22, .04, .6), (2.5, .3, .03, .25)]) {
    c.drawArc(Rect.fromCircle(center: at, radius: r * .885), a0, sweep, false, _line(r * w, const Color(0xFFFFE6D8).withValues(alpha: k), r * .012));
  }
}
