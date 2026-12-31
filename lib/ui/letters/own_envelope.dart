import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../grit.dart';
import '../surfaces.dart';
import 'cast.dart';
import 'envelope.dart';
import 'own_things.dart';

/// The envelope that two people put their sheets in, 780 x 510 as in the drawer. Until its
/// long flaps come down they stand out over and under that, with the lining up.
///
/// What goes into it lies between two layers of it: the lining is under that, and over it are
/// the side flaps and whatever has closed already, which is the one in [front].
///
/// Without a picture of its inside it is there closed, and they go under it.
class EnvelopePainter extends CustomPainter {
  final bool front;

  /// How far each flap has come round, from 0 to 1.
  final double lower, upper;
  final double ratio;
  final Color light;
  EnvelopePainter({required this.front, required this.lower, required this.upper, required this.ratio, required this.light}) : super(repaint: Grit.epoch);

  static bool get opens => LetterArt.inside != null && LetterArt.envelope != null;

  /// Its paper in the pictures, and where they fold.
  static const _paper = Rect.fromLTWH(42, 285, 780, 510), _hinges = (3.0, 508.0);
  static const _box = Rect.fromLTRB(-14, -14, 794, 524), _over = Rect.fromLTRB(-14, -240, 794, 3), _under = Rect.fromLTRB(-14, 508, 794, 750);

  /// The edges of the two short flaps, that are glued down for good, and of the long ones once
  /// they are closed.
  static final _sides = Path()
    ..addPolygon(const [Offset(-8, -2), Offset(9, 8), Offset(389, 246), Offset(392, 255), Offset(389, 262), Offset(8, 502), Offset(-8, 512)], true)
    ..addPolygon(const [Offset(788, -2), Offset(771, 8), Offset(391, 246), Offset(388, 255), Offset(391, 262), Offset(772, 502), Offset(788, 512)], true);
  static const _first = [Offset(-2, -4), Offset(0, 0), Offset(10, 5), Offset(23, 110), Offset(33, 132), Offset(53, 143), Offset(158, 183), Offset(258, 217), Offset(338, 243), Offset(390, 254), Offset(448, 245), Offset(558, 202), Offset(658, 165), Offset(733, 142), Offset(751, 120), Offset(758, 105), Offset(773, 5), Offset(780, 0), Offset(782, -4)];
  static const _second = [Offset(-2, 514), Offset(3, 500), Offset(18, 405), Offset(33, 375), Offset(58, 362), Offset(158, 327), Offset(258, 290), Offset(328, 268), Offset(390, 256), Offset(458, 270), Offset(558, 303), Offset(658, 340), Offset(718, 360), Offset(743, 380), Offset(758, 415), Offset(773, 490), Offset(782, 514)];
  static final _long = [Path()..addPolygon(_first, true), Path()..addPolygon(_second, true)];

  ui.Image _piece(String name, Rect on, void Function(Canvas c) paint) => Bakery.get(('own envelope', name, LetterArt.inside, LetterArt.envelope), on, ratio, paint);

  static void _draw(Canvas c, ui.Image p, Rect on) => c.drawImageRect(p, on.shift(_paper.topLeft), on, Paint()..filterQuality = FilterQuality.medium..colorFilter = kraftLight);

  ui.Image get _closed => _piece('closed', _box, (c) => paintTheirEnvelope(c, shadow: false));
  ui.Image get _shade => Bakery.get('own envelope shade', _box.inflate(60), ratio / 3, (c) => paintShadow(c, Path()..addRect(const Rect.fromLTWH(3, 3, 774, 504)), lift: 20));
  ui.Image get _lining => _piece('lining', _box, (c) => _draw(c, LetterArt.inside!, const Rect.fromLTRB(-14, 2, 794, 509)));
  ui.Image get _glued => _piece('sides', _box, (c) {
    c.drawPath(_sides.shift(const Offset(0, 5)), Paint()..color = const Color(0x99120702)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    c.clipPath(_sides);
    _draw(c, LetterArt.inside!, _box);
  });

  /// The inside of a long flap as it stands open, and its outside as it lies closed.
  ui.Image _open(int i) => _piece('open $i', i == 0 ? _over : _under, (c) => _draw(c, LetterArt.inside!, i == 0 ? _over : _under));
  ui.Image _shut(int i) => _piece('shut $i', _box, (c) {
    c.drawPath(_long[i], Paint()..color = const Color(0x8C120702)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.clipPath(_long[i]);
    _draw(c, LetterArt.envelope!, _box);
  });

  /// All of it, for whoever wants it painted by the time it comes.
  static void prepare(double ratio) {
    final it = EnvelopePainter(front: true, lower: 0, upper: 0, ratio: ratio, light: const Color(0xFFFFFFFF));
    (it._shade, it._closed);
    if (opens) (it._lining, it._glued, it._open(0), it._open(1), it._shut(0), it._shut(1));
  }

  @override
  void paint(Canvas c, Size size) {
    if (!front) Bakery.draw(c, _shade, _box.inflate(60));
    if (!opens || front && lower >= 1 && upper >= 1) {
      if (front) Bakery.draw(c, _closed, _box, light: light);
      return;
    }
    c
      ..save()
      // It lies the other way round, like the one in the drawer: what comes down from the top
      // is the lower flap of the picture.
      ..translate(780, 510)
      ..rotate(math.pi);
    Bakery.draw(c, front ? _glued : _lining, _box, light: light);
    for (final (i, way) in [(0, lower), (1, upper)]) {
      final turn = way * math.pi, over = turn > math.pi / 2;
      if (over != front) continue;
      final hinge = i == 0 ? _hinges.$1 : _hinges.$2, angle = over ? turn - math.pi : turn, g = .5 + .5 * math.cos(turn).abs();
      c
        ..save()
        ..transform((Matrix4.translationValues(390, hinge, 0)
              ..multiply(Matrix4.identity()..setEntry(3, 2, .0008))
              ..rotateX(i == 0 ? angle : -angle)
              ..translateByDouble(-390, -hinge, 0, 1))
            .storage);
      final shade = Color.from(alpha: 1, red: light.r * g, green: light.g * g, blue: light.b * g);
      over ? Bakery.draw(c, _shut(i), _box, light: shade) : Bakery.draw(c, _open(i), i == 0 ? _over : _under, light: shade);
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(EnvelopePainter old) => old.front != front || old.lower != lower || old.upper != upper || old.ratio != ratio || old.light != light;
}

/// What gets on it once it is closed: both names in pencil, a pool of wax in the middle of it,
/// and the sun of the house in the wax. Same box.
class SealingPainter extends CustomPainter {
  /// How large the names are.
  final List<String> names;
  final double size;

  /// How much of the names is there, how far the wax has spread, and whether it is sealed.
  final double written, wax;
  final bool sealed;

  /// What the wax still has of the fire.
  final double heat;
  final double ratio;
  final Color light;
  SealingPainter({required this.names, required this.size, required this.written, required this.wax, required this.sealed, required this.heat, required this.ratio, required this.light}) : super(repaint: Grit.epoch);

  static const middle = Offset(390, 255);
  static const _box = Rect.fromLTWH(0, 0, 780, 510);
  static final _pool = Rect.fromCircle(center: middle, radius: ownWax * 1.9), _halo = Rect.fromCircle(center: middle, radius: ownWax * 2.6);

  ui.Image get _names => Bakery.get(('own names', names[0], names[1], size.round()), _box, ratio, (c) => writeNames(c, names, size));
  ui.Image get _wax => Bakery.get('own wax', _pool, ratio, (c) => paintWax(c, middle, ownWax * .97, seed: 3, wax: sealWax));
  ui.Image get _sun => Bakery.get(('own seal', LetterArt.seal), _pool, ratio, (c) => drawLetterSeal(c, middle, ownWax, LetterArt.seal));
  ui.Image get _glow => Bakery.get('own glow', _halo, .3, (c) => c.drawRect(_halo, Paint()..shader = ui.Gradient.radial(middle, _halo.width / 2, const [Color(0xFFFF8A3A), Color(0xB3E0500F), Color(0x408A1B04), Color(0x00000000)], const [0, .26, .56, 1])));

  static void prepare(double ratio, List<String> names, double size) {
    final it = SealingPainter(names: names, size: size, written: 1, wax: 1, sealed: true, heat: 1, ratio: ratio, light: const Color(0xFFFFFFFF));
    (it._names, it._wax, it._sun, it._glow);
  }

  @override
  void paint(Canvas c, Size s) {
    if (written > 0) {
      c.save();
      if (written < 1) c.clipPath(_writtenBy(names, size, written).$1);
      Bakery.draw(c, _names, _box, light: light);
      c.restore();
    }
    if (sealed) {
      Bakery.draw(c, _sun, _pool, light: light);
    } else if (wax > 0) {
      // It lands as a drop and runs out from there.
      final k = Curves.easeOutCubic.transform(wax);
      c
        ..save()
        ..translate(middle.dx, middle.dy)
        ..scale(.3 + .7 * k, .3 + .7 * Curves.easeOutQuad.transform(wax))
        ..translate(-middle.dx, -middle.dy);
      Bakery.draw(c, _wax, _pool, light: light, opacity: math.min(1, wax * 5));
      c.restore();
    }
    if (heat > 0) {
      final p = _glow;
      c.drawImageRect(p, Offset.zero & Size(p.width.toDouble(), p.height.toDouble()), _halo, Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, heat));
    }
  }

  /// What is there of the names after a [part] of the time they take, and where the pencil
  /// is by then.
  static (Path, Offset) _writtenBy(List<String> names, double size, double part) {
    final words = namesOn(names, size), all = words.fold(0.0, (a, w) => a + w.width), out = Path();
    var left = all * part, at = words.first.foot;
    for (final w in words) {
      if (left <= 0) break;
      final x = math.min(left, w.width);
      at = w.at(x);
      out.addRect(Rect.fromLTRB(0, w.foot.dy - w.size * 1.3, x >= w.width ? 780 : at.dx, w.foot.dy + w.size * 1.1));
      left -= w.width;
    }
    return (out, at);
  }

  static Offset pencil(List<String> names, double size, double part) => _writtenBy(names, size, part).$2;

  @override
  bool shouldRepaint(SealingPainter old) => old.written != written || old.wax != wax || old.sealed != sealed || old.heat != heat || old.size != size || old.ratio != ratio || old.light != light || old.names[0] != names[0] || old.names[1] != names[1];
}

/// The brass seal of the house seen from above, over the middle of the wax: [near] is how far
/// it is from the hand that holds it to the paper, 1 when it is in the wax, and [away] how much
/// of the way off the table is behind it.
class SealStampPainter extends CustomPainter {
  final double near, away, opacity, ratio;
  final Color light;
  SealStampPainter({required this.near, this.away = 0, required this.opacity, required this.ratio, required this.light}) : super(repaint: Grit.epoch);

  static const _off = Offset(860, -420);

  static final _on = Rect.fromCircle(center: Offset.zero, radius: 124);

  static ui.Image _brass(double ratio) => Bakery.get('own stamp', _on, ratio, (c) {
    Path disc(double r, [double dy = 0]) => Path()..addOval(Rect.fromCircle(center: Offset(0, dy), radius: r));
    paintCast(c, disc(84), metal: Metal.oldBrass, depth: 5, bevel: 6, lift: 0, seed: 12);
    for (final r in const [72.0, 66.0]) {
      c.drawPath(disc(r), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = const Color(0x99301804));
      c.drawPath(disc(r - 2), Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = const Color(0x59FFE6B0));
    }
    // The handle, turned out of one piece with it.
    paintCast(c, disc(52, -3), depth: 9, bevel: 9, lift: 12, seed: 3, shine: 1.3);
    c.drawPath(disc(35, -6), Paint()..shader = ui.Gradient.radial(const Offset(-11, -25), 52, const [Color(0xCCFFF6D8), Color(0x59E9BE6C), Color(0x00805020)], const [0, .45, 1]));
  });

  static ui.Image _dark(double ratio) => Bakery.get('own stamp shade', _on, ratio / 3, (c) => c.drawCircle(Offset.zero, 78, Paint()..color = const Color(0xD9100502)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16)));

  static void prepare(double ratio) => (_brass(ratio), _dark(ratio));

  @override
  void paint(Canvas c, Size s) {
    if (opacity <= 0) return;
    final far = 1 - near, k = 1 + .7 * far, at = SealingPainter.middle + _off * away;
    c.translate(at.dx, at.dy);
    Bakery.draw(c, _dark(ratio), _on.shift(Offset(26 * far, 8 + 90 * far)).inflate(50 * far), opacity: opacity * (1 - .55 * far));
    c
      ..translate(0, -46 * far)
      ..scale(k);
    Bakery.draw(c, _brass(ratio), _on, light: light, opacity: opacity);
  }

  @override
  bool shouldRepaint(SealStampPainter old) => old.near != near || old.away != away || old.opacity != opacity || old.ratio != ratio || old.light != light;
}
