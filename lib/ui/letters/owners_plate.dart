import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../content/rotulos.dart';
import '../bakery.dart';
import '../core_space.dart';
import '../grit.dart';
import '../lettering.dart';
import '../sounds.dart';
import '../surfaces.dart';
import '../theme.dart';
import 'cast.dart';

/// A strip bent along the bottom of a ring, with its corners scooped out. With
/// [ears] it narrows at each end to hold a screw. Lengths are measured along the
/// middle of the strip.
class ArcShape extends Outline {
  final Offset centre;
  final double inner, outer;

  /// From the middle of the strip to its shoulders.
  final double half;

  /// Half the width that is left between the scoops.
  final double neck;
  final bool ears;
  const ArcShape({required this.centre, required this.inner, required this.outer, required this.half, this.neck = 15, this.ears = true});

  /// From the shoulders to the screws.
  static const reach = 17.0;

  double get radius => (inner + outer) / 2;

  /// The point [along] units to the right of the middle and [out] from the strip.
  Offset point(double along, [double out = 0]) => centre + Offset(math.sin(along / radius), math.cos(along / radius)) * (radius + out);

  List<Offset> get screws => [point(-half - reach), point(half + reach)];

  @override
  Rect get rect => at().getBounds();

  @override
  Path at([double inset = 0]) {
    final h = (outer - inner) / 2, scoop = h - neck + inset, w = neck - inset, side = <Offset>[];
    // A quarter of it, laid out straight: along the outer edge, around the corner
    // that was cut away, and to the middle of the end.
    final from = math.asin((inset / scoop).clamp(0.0, 1.0)), turn = half - scoop * math.cos(from);
    for (var u = 0.0; u < turn; u += 6) {
      side.add(Offset(u, h - inset));
    }
    for (var i = 0; i <= 10; i++) {
      final a = from + (math.pi / 2 - from) * i / 10;
      side.add(Offset(half - (ears ? 0 : inset) - scoop * math.cos(a), h - scoop * math.sin(a)));
    }
    if (ears) {
      for (var i = 0; i <= 8; i++) {
        final a = math.pi / 2 - math.pi * i / 16;
        side.add(Offset(half + reach + w * math.cos(a), w * math.sin(a)));
      }
    }
    final right = [...side, for (final p in side.reversed) Offset(p.dx, -p.dy)];
    return Path()..addPolygon([
      for (final p in right) point(p.dx, p.dy),
      for (final p in right.reversed) point(-p.dx, p.dy),
    ], true);
  }
}

/// The bar has owners: a curved plate screwed over the motto of the ring, brass
/// letters standing on black enamel, "CASA DE ANA E BETO". The same one, turned
/// half round the middle of the table, faces the other person.
///
/// It belongs to the table: under the gun, the shells and everybody's things. The
/// painter of the table draws [image] over [box] and again half a turn around
/// [centre] (or calls [paintOn]); this widget does it for a quiet table and for
/// proofs. `OwnersArrival` is how it gets there.
///
/// Against the house the ring cannot go on saying that only one gets up. With
/// `Rotulo.osDoisOuNinguem` the same strip is no trophy of anybody: the dull brass
/// of the ring itself, with the letters cut into it like the ones they cover.
class OwnersPlate extends StatelessWidget {
  /// `Rotulo.casaDe(a, b)`, or `Rotulo.osDoisOuNinguem`; it is set in capitals.
  final String text;
  const OwnersPlate({super.key, required this.text});

  static bool _owned(String text) => text != Rotulo.osDoisOuNinguem;

  static const centre = Offset(500, 1111);

  /// What the picture covers in the 1000 x 2222 of the table, shadow included.
  static const box = Rect.fromLTRB(130, 1330, 870, 1600);

  /// The plate on this side, sharp at [ratio] physical pixels per unit.
  static ui.Image image(String text, double ratio) => _bake(text, ratio, true);
  static ui.Image _bake(String text, double ratio, bool screws) => Bakery.get(('owners', text, screws), box, ratio, (c) => _paint(c, text, screws));

  /// Both plates, in the coordinates of the table.
  static void paintOn(Canvas c, String text, {required double ratio, Color light = const Color(0xFFFFFFFF)}) =>
      _twice(c, () => Bakery.draw(c, image(text, ratio), box, light: light));

  static void _twice(Canvas c, VoidCallback draw) {
    for (final turned in const [false, true]) {
      c.save();
      if (turned) {
        c.translate(centre.dx * 2, centre.dy * 2);
        c.rotate(math.pi);
      }
      draw();
      c.restore();
    }
  }

  static const _inner = 383.0, _outer = 441.0, _mid = (_inner + _outer) / 2, _rim = 6.0;

  /// From the middle to the shoulders, at most: a little further and the ears
  /// would meet the cups of the house, 57 degrees away.
  static const _far = 318.0;

  /// The middle of a capital, in ems, and the smallest letters it takes whole.
  static const _middle = .37, _least = 34.5;

  /// The words on their circle, and half of the arc that their ink takes. Tails and
  /// accents stay off the rim: the line moves aside, then the letters shrink. Long
  /// names close ranks and shrink to [_least]; past that they get narrower.
  static (ArcLabel, double) _words(String text) {
    const room = (_outer - _inner) / 2 - _rim - 2;
    final caps = text.toUpperCase();
    final (:up, :down, past: over) = reach(caps);
    ArcLabel set(double size, double spacing, [double drift = 0]) {
      final out = math.min(room - (down + _middle) * size, math.max(0.0, (up - _middle) * size - room));
      return ArcLabel(caps, Face.title(size, spacing: spacing), centre: centre, radius: _mid + out, drift: drift, most: 2 * (_far - 17) - over * size, squeeze: .86);
    }

    final full = math.min(39.0, 2 * room / (up + down)), free = set(full, 2.4).narrow == 1;
    final size = free ? full : math.max(math.min(full, _least), full * set(full, 0).narrow * set(full, 0).label.scale), gap = free ? 2.4 : 0.0;
    final one = set(size, gap), past = over * one.label.cap * one.narrow;
    return (set(size, gap, -past / 2), (one.width + past) / 2);
  }

  /// The size its letters come out at.
  static double lettering(String text) => _words(text).$1.label.cap;

  static (ArcShape, ArcLabel, double, bool) _plan(String text) {
    final (words, half) = _words(text);
    final marks = half < _far - 60, end = marks ? math.max(172.0, half + 60) : math.min(_far, half + 28);
    return (ArcShape(centre: centre, inner: _inner, outer: _outer, half: end), words, half, marks);
  }

  static Paint _line(double w, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = color;

  static void _paint(Canvas c, String text, bool screws) {
    final (shape, words, half, marks) = _plan(text);
    final owned = _owned(text);
    owned ? _paintNames(c, shape, words) : _paintMotto(c, shape, words);
    if (marks) {
      for (final side in const [-1, 1]) {
        final at = side * (half + 27);
        void bead(Canvas c, Paint p) => c.drawPath(Path()..addPolygon([shape.point(at - 6), shape.point(at, -11), shape.point(at + 6), shape.point(at, 11)], true), p);
        owned ? gild(c, box, bead, size: 30) : work(c, box, bead, Craft.engraved, color: _cut, size: 30);
      }
    }
    if (screws) {
      for (final (i, at) in shape.screws.indexed) {
        _paintScrew(c, at, _turn(i), owned);
      }
    }
  }

  static void _paintScrew(Canvas c, Offset at, double turn, bool owned) => paintScrew(c, at, 8.6, turn: turn, metal: owned ? Metal.brass : Metal.oldBrass);

  /// What fills the letters of the motto: a century of smoke.
  static const _cut = Color(0xFF170A03);

  static void _paintMotto(Canvas c, ArcShape shape, ArcLabel words) {
    final whole = shape.at(), face = shape.at(4), rnd = math.Random(5), r = whole.getBounds();
    paintShadow(c, whole, lift: 7);
    for (var i = 4.0; i > 0; i -= .8) {
      c.drawPath(whole.shift(Offset(0, i)), Paint()..color = Color.lerp(Metal.oldBrass.deep, Metal.oldBrass.tarnish, .35 + .65 * i / 4)!);
    }
    // Nobody polishes it: no fan of light goes round, only a little more of the lamp
    // on one flank.
    Paint dull(List<int> tones) => Paint()..shader = ui.Gradient.sweep(centre, [for (final t in tones) Color(t)], const [.08, .19, .27, .42], TileMode.clamp);
    c.drawPath(whole, dull(const [0xFF8C6A34, 0xFFE0BE7C, 0xFFC9A45E, 0xFF7E5E2C]));
    c.save();
    c.clipPath(whole);
    c.drawPath(face, dull(const [0xFFA98146, 0xFFD2AE6C, 0xFFC19C5A, 0xFF9C763C]));
    for (var q = _inner; q < _outer; q += .9) {
      final a = rnd.nextDouble() * .5, pale = rnd.nextBool();
      c.drawArc(Rect.fromCircle(center: centre, radius: q), math.pi / 2 - 1 + a, 2 - 2 * a * rnd.nextDouble(), false, _line(.9, (pale ? const Color(0xFFFFF0C8) : const Color(0xFF4A2A08)).withValues(alpha: .04 + .1 * rnd.nextDouble())));
    }
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .5, sx: 1.3, at: const Offset(260, 90), tint: const Color(0xFF5A3A10)));
    c.drawRect(r, grit(Grit.speck, BlendMode.multiply, .4, sx: 1.1, at: const Offset(20, 160), tint: Metal.oldBrass.tarnish));
    // As yellow as the ring, which is not as yellow as anybody's polish.
    c.drawRect(r, Paint()..blendMode = BlendMode.color..color = const Color(0xD6C88A1C));
    c.drawPath(face.shift(const Offset(0, -.7)), _line(1.6, const Color(0x8C3A2008)));
    c.drawPath(face.shift(const Offset(0, .9)), _line(1.1, const Color(0x80FFEFC4)));
    c.restore();
    // The two lines that run along the ring.
    for (final q in const [_inner + 8.5, _outer - 8.5]) {
      final to = (shape.half - 16) / _mid, line = Path()..addArc(Rect.fromCircle(center: centre, radius: q), math.pi / 2 - to, 2 * to);
      c.drawPath(line.shift(const Offset(0, 1.3)), _line(1.2, const Color(0x80FFEFC4)));
      c.drawPath(line, _line(1.7, const Color(0xCC2A1503)));
    }
    work(c, box, words.stamp, Craft.engraved, color: _cut, size: words.label.cap);
  }

  static void _paintNames(Canvas c, ArcShape shape, ArcLabel words) {
    final whole = shape.at(), face = shape.at(4), rnd = math.Random(27), r = whole.getBounds();
    paintShadow(c, whole, lift: 9);
    for (var i = 5.0; i > 0; i -= .8) {
      c.drawPath(whole.shift(Offset(0, i)), Paint()..color = Color.lerp(Tone.brassDeep, Metal.brass.tarnish, .35 + .65 * i / 5)!);
    }

    // The lamp in a bent strip of brass: bright and dark fans around the middle.
    Paint sheen(List<(double, int)> tones) => Paint()..shader = ui.Gradient.sweep(centre, [for (final (_, t) in tones) Color(t)], [for (final (at, _) in tones) .25 + at], TileMode.clamp);
    c.drawPath(whole, sheen(const [(-.17, 0xFF8F5F26), (-.1, 0xFFFFF2C9), (-.03, 0xFFCD9A48), (.05, 0xFFFFF6DA), (.12, 0xFFB98338), (.17, 0xFFF0CF86)]));
    c.save();
    c.clipPath(whole);
    c.drawPath(face, sheen(const [(-.17, 0xFF9A682B), (-.125, 0xFFD9A552), (-.085, 0xFFFFE9B0), (-.05, 0xFFE0B062), (0, 0xFFC08B3E), (.035, 0xFFF3D08A), (.06, 0xFFFFF0C2), (.09, 0xFFD9A552), (.14, 0xFFA87334), (.17, 0xFFD9A552)]));
    // Polished along its length.
    for (var q = _inner; q < _outer; q += .9) {
      final a = rnd.nextDouble() * .5, pale = rnd.nextBool();
      c.drawArc(Rect.fromCircle(center: centre, radius: q), math.pi / 2 - 1 + a, 2 - 2 * a * rnd.nextDouble(), false, _line(.9, (pale ? const Color(0xFFFFF7DC) : const Color(0xFF5E3508)).withValues(alpha: .05 + .13 * rnd.nextDouble())));
    }
    c.drawRect(r, grit(Grit.cloud, BlendMode.multiply, .22, sx: 1.4, at: const Offset(120, 40), tint: const Color(0xFF6E4312)));
    c.drawRect(r, grit(Grit.speck, BlendMode.multiply, .25, sx: 1, at: const Offset(60, 90), tint: Metal.brass.tarnish));
    c.drawRect(r, Paint()..blendMode = BlendMode.color..color = const Color(0x8CD08A24));
    c.drawPath(face.shift(const Offset(0, -.7)), _line(1.6, const Color(0x99442508)));
    c.drawPath(face.shift(const Offset(0, .9)), _line(1.2, const Color(0xB3FFF6DA)));
    c.drawPath(whole, _line(1.6, const Color(0xCCFFF2C9)));

    // The ground is bitten away and filled with enamel, a little below the rim.
    final field = ArcShape(centre: centre, inner: _inner + _rim, outer: _outer - _rim, half: shape.half - 9, neck: 11, ears: false).at();
    c.drawPath(field.shift(const Offset(0, 1.4)), _line(2.4, const Color(0xF2FFF2C9)));
    c.drawPath(field, Paint()..shader = ui.Gradient.radial(centre, _outer, const [Color(0xFF0C0503), Color(0xFF0C0503), Color(0xFF2B1610)], const [0, .88, 1]));
    c.clipPath(field);
    c.drawRect(r, grit(Grit.cloud, BlendMode.screen, .1, sx: 1.2, at: const Offset(30, 70), tint: const Color(0xFF8A5A3C)));
    c.drawPath(field, _line(8, const Color(0xF2000000))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.4));
    c.restore();
    gild(c, box, words.stamp, size: words.label.cap);
  }

  static double _turn(int i) => .7 + i * 1.9;

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    child: CustomPaint(size: const Size(1000, 2222), painter: _Plates(text, null, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
  );
}

/// How the plate gets to its place once both thumbs have signed: it falls on the
/// ring, one on each side, the screws go in one after the other and the lamp runs
/// along the new letters. 1000 x 2222, over the whole table, never touchable;
/// about [length] long. From then on the table draws it.
class OwnersArrival extends StatefulWidget {
  final String text;

  /// Metal meets metal, for whatever shakes; and the end.
  final VoidCallback? onLand, onDone;
  const OwnersArrival({super.key, required this.text, this.onLand, this.onDone});

  static const length = Duration(milliseconds: 2300), land = Duration(milliseconds: 400);

  @override
  State<OwnersArrival> createState() => _OwnersArrivalState();
}

class _OwnersArrivalState extends State<OwnersArrival> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: OwnersArrival.length);
  int _heard = 0;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(_hear)
      ..forward();
  }

  void _hear() {
    final ms = _c.value * OwnersArrival.length.inMilliseconds;
    if (_heard == 0 && ms >= OwnersArrival.land.inMilliseconds) {
      _heard = 1;
      UiSounds.play(UiCue.stamp);
      widget.onLand?.call();
    }
    if (_heard == 1 && ms >= _Plates.first) {
      _heard = 2;
      UiSounds.play(UiCue.boltOn, .8);
    }
    if (_heard == 2 && ms >= _Plates.second) {
      _heard = 3;
      UiSounds.play(UiCue.boltOn);
    }
    if (_heard == 3 && _c.isCompleted) {
      _heard = 4;
      widget.onDone?.call();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.text,
    child: RepaintBoundary(
      child: CustomPaint(size: const Size(1000, 2222), painter: _Plates(widget.text, _c, CoreSpace.ratioOf(context), CoreSpace.lightOf(context))),
    ),
  );
}

class _Plates extends CustomPainter {
  final String text;

  /// On its way, or null once it is there.
  final Animation<double>? way;
  final double ratio;
  final Color light;
  _Plates(this.text, this.way, this.ratio, this.light) : super(repaint: Listenable.merge([way, Grit.epoch]));

  /// When each screw starts to turn and how long it takes, in milliseconds.
  static const first = 560.0, second = 840.0, _drive = 420.0, _shine = 1240.0;

  @override
  void paint(Canvas canvas, Size size) {
    final ms = way == null ? double.infinity : way!.value * OwnersArrival.length.inMilliseconds;
    if (ms >= OwnersArrival.length.inMilliseconds) return OwnersPlate.paintOn(canvas, text, ratio: ratio, light: light);
    // While there is nothing to see: the picture that takes over at the end.
    if (ms < 20) OwnersPlate.image(text, ratio);
    OwnersPlate._twice(canvas, () => _arriving(canvas, ms));
  }

  void _arriving(Canvas c, double ms) {
    final (shape, words, _, _) = OwnersPlate._plan(text);
    final owned = OwnersPlate._owned(text), land = OwnersArrival.land.inMilliseconds, middle = shape.point(0, -40);
    final fall = (ms / land).clamp(0.0, 1.0), after = ((ms - land) / 170).clamp(0.0, 1.0);
    final k = 1 + .5 * (1 - Curves.easeInCubic.transform(fall)) - .014 * math.sin(after * math.pi);
    if (fall < 1) {
      const wide = Rect.fromLTRB(90, 1290, 910, 1640);
      final shade = Bakery.get(('owners-shade', text), wide, .5, (c) => c.drawPath(shape.at(), Paint()..color = const Color(0xFF000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13)));
      Bakery.draw(c, shade, wide.shift(const Offset(6, 90) * (k - 1) * 2), opacity: .75 * math.min(1, fall * 2));
    }
    c.save();
    c.translate(middle.dx, middle.dy);
    c.scale(k);
    c.translate(-middle.dx, -middle.dy);
    Bakery.draw(c, OwnersPlate._bake(text, ratio, false), OwnersPlate.box, opacity: math.min(1, fall * 4), light: light);
    c.restore();

    const box = Rect.fromLTRB(-16, -16, 16, 16);
    for (final (i, at) in shape.screws.indexed) {
      final t = ((ms - (i == 0 ? first : second)) / _drive).clamp(0.0, 1.0);
      if (t <= 0) continue;
      // It turns into place: fast at first, and the last quarter by hand.
      final s = 1 + .7 * math.pow(1 - t, 3), turn = OwnersPlate._turn(i) - 9 * math.pow(1 - t, 2);
      c.save();
      c.translate(at.dx, at.dy);
      c.scale(s.toDouble());
      Bakery.draw(c, Bakery.get(('owner-screw', (turn * 24).round(), owned), box, ratio, (c) => OwnersPlate._paintScrew(c, Offset.zero, (turn * 24).round() / 24, owned)), box, opacity: math.min(1, t * 6), light: light);
      c.restore();
    }

    final run = ((ms - _shine) / (OwnersArrival.length.inMilliseconds - _shine)).clamp(0.0, 1.0);
    if (run <= 0 || run >= 1 || !owned) return;
    const glow = Rect.fromLTRB(-62, -62, 62, 62);
    final lamp = Bakery.get('owner-gleam', glow, 1, (c) => c.drawCircle(Offset.zero, 60, Paint()..shader = ui.Gradient.radial(Offset.zero, 60, const [Color(0xF2FFF3D0), Color(0x73FFC96E), Color(0x00FF9A30)], const [0, .32, 1])));
    final at = shape.point((2 * Curves.easeInOut.transform(run) - 1) * (words.half * OwnersPlate._mid + 30));
    c.drawImageRect(
      lamp,
      Offset.zero & Size(lamp.width.toDouble(), lamp.height.toDouble()),
      glow.shift(at),
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, .8 * math.sin(run * math.pi)),
    );
  }

  @override
  bool shouldRepaint(_Plates old) => old.text != text || old.ratio != ratio || old.light != light || old.way != way;

  @override
  bool hitTest(Offset position) => false;
}
