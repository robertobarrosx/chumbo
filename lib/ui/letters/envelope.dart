import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../bakery.dart';
import '../grit.dart';
import '../icons.dart';
import '../lettering.dart';
import '../motion.dart';
import '../ornaments.dart';
import '../surfaces.dart';

/// The envelopes of the drawer. Bake-time only.

/// Pictures of the real things, once the game has loaded them. Whatever is
/// missing gets painted here instead.
abstract final class LetterArt {
  /// The unbroken seal: 800 x 800, with the wax about 480 across.
  static ui.Image? seal;

  /// The closed envelope before it was sealed: 864 x 1080 for 5.76 x 7.2 units,
  /// of which the paper takes the middle 5.2 x 3.4.
  static ui.Image? envelope;

  /// A letter spread out, 9 x 5, with its two folds.
  static ui.Image? paper;

  /// The stub of a pencil, 23 x 6 with some air around it, its tip to the left.
  static ui.Image? pencil;

  /// [envelope] with both of its long flaps open and the lining in sight, in the same frame.
  static ui.Image? inside;
}

/// The red of the seals.
const sealWax = Color(0xFF9A1B1A);

/// An old kraft envelope lying on its face: both long flaps meet in the middle,
/// where the seal goes. Without [flaps] it shows the side of the address. [dim]
/// is how much of a drawer's dark it lies in, 0..1.
void paintEnvelope(Canvas c, Rect r, {int seed = 5, bool shadow = true, bool flaps = true, double dim = 0}) {
  final sheet = sheetPath(r, seed, wear: 1.2);
  if (shadow) paintShadow(c, sheet, lift: 14);
  c.saveLayer(r.inflate(6), Paint());
  paintPaper(c, r, seed: seed, age: .9, thickness: 3, outline: sheet, shadow: false);
  c
    ..save()
    ..clipPath(sheet)
    ..drawRect(r.inflate(6), Paint()..blendMode = BlendMode.multiply..color = const Color(0xFFDCBF97));
  final mid = r.center, reach = r.width * .075, drop = r.height * .27, step = math.min(34.0, r.width * .04);
  for (final s in [if (flaps) ...const [-1.0, 1.0]]) {
    final edge = r.center.dy + s * r.height / 2, near = mid.dy + s * 3;
    // Along the far edge, down a rounded shoulder and off to the seal.
    final flap = Path()
      ..moveTo(r.left - 4, edge + s * 8)
      ..lineTo(r.left + step * .3, edge)
      ..quadraticBezierTo(r.left + step * .7, edge - s * drop, r.left + step * 2, edge - s * drop * 1.12)
      ..lineTo(mid.dx - reach, near)
      ..quadraticBezierTo(mid.dx, near - s * r.height * .012, mid.dx + reach, near)
      ..lineTo(r.right - step * 2, edge - s * drop * 1.12)
      ..quadraticBezierTo(r.right - step * .7, edge - s * drop, r.right - step * .3, edge)
      ..lineTo(r.right + 4, edge + s * 8)
      ..close();
    Paint line(double w, Color color, [double blur = 0]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = color
      ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
    // Its shadow falls on what lies below it, never on itself.
    c
      ..save()
      ..clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(r.inflate(20))
        ..addPath(flap, Offset.zero))
      ..drawPath(flap.shift(const Offset(0, 3)), line(9, const Color(0xB3301A08), 5))
      ..drawPath(flap.shift(const Offset(0, 1)), line(3.4, const Color(0xCC1E0E04), 1))
      ..restore()
      ..save()
      ..clipPath(flap)
      ..drawPath(flap, Paint()..color = const Color(0x1FFFE9C0))
      ..drawPath(flap, line(4, const Color(0x8CFFF0CF), .8))
      ..restore();
  }
  if (dim > 0) c.drawRect(r.inflate(6), Paint()..blendMode = BlendMode.srcATop..color = const Color(0xFF120804).withValues(alpha: dim));
  c
    ..restore()
    ..restore();
}

/// The sun of a live shell, as the die cut it: 100 from the middle to the tip of
/// a ray.
final _die = () {
  Path disc(double r) => Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
  var p = pathOp(PathOperation.union, pathOp(PathOperation.difference, disc(41), disc(28)), disc(16));
  for (var i = 0; i < 16; i++) {
    final long = i.isEven, ray = long ? lozenge(const Offset(0, -74), 17, 52) : lozenge(const Offset(0, -65), 11, 30);
    p = pathOp(PathOperation.union, p, ray.transform(Matrix4.rotationZ(i * math.pi / 8).storage));
  }
  return p;
}();

/// The red seal of the house, unbroken.
void paintLetterSeal(Canvas c, Offset at, double r, {int seed = 8, Color wax = sealWax}) {
  paintWax(c, at, r, seed: seed, wax: wax);
  work(c, Rect.fromCircle(center: at, radius: r * .7), (cv, p) => cv.drawPath(_die.transform((Matrix4.translationValues(at.dx, at.dy, 0)..scaleByDouble(r * .0066, r * .0066, 1, 1)).storage), p), Craft.embossed, color: Color.lerp(wax, const Color(0xFFFF8E78), .1), size: r * .56);
}

/// [picture], or the painted seal without one, [r] from its middle to its rim.
void drawLetterSeal(Canvas c, Offset at, double r, ui.Image? picture) {
  if (picture == null) return paintLetterSeal(c, at, r);
  // The picture has room around the wax, for the ends of its string.
  final half = r * 1.667;
  paintShadow(c, Path()..addOval(Rect.fromCircle(center: at, radius: r * .92)), lift: r * .12);
  c.drawImageRect(picture, Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()), Rect.fromCenter(center: at, width: half * 2, height: half * 2 * picture.height / picture.width), Paint()..filterQuality = FilterQuality.medium);
}

/// The twine of the drawer from [a] to [b], [k] times its eight units thick.
void paintTwine(Canvas c, Offset a, Offset b, {double k = 1}) {
  final d = b - a, u = d / d.distance, e = Offset(-u.dy, u.dx) * k;
  c.drawLine(a + Offset(2 * k, 9 * k), b + Offset(2 * k, 5 * k), Paint()
    ..strokeWidth = 8 * k
    ..color = const Color(0x99050200)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * k));
  c.drawLine(a, b, Paint()..strokeWidth = 8 * k..strokeCap = StrokeCap.round..color = const Color(0xFF6B5232));
  c.drawLine(a - e * 1.2, b - e * 1.2, Paint()..strokeWidth = 4.6 * k..strokeCap = StrokeCap.round..color = const Color(0xFFC9AC78));
  // Its twist.
  for (var x = 3.0 * k; x < d.distance - 2 * k; x += 7 * k) {
    final p = a + u * x;
    c.drawLine(p - e * 3.6 - u * 2 * k, p + e * 3.6 + u * 3 * k, Paint()..strokeWidth = 1.7 * k..color = const Color(0xB34A3318));
  }
}

/// Lighter than on the table, or nobody could read what is written on it.
const kraftLight = ColorFilter.matrix([1.34, 0, 0, 0, 6, 0, 1.32, 0, 0, 5, 0, 0, 1.24, 0, 2, 0, 0, 0, 1, 0]);

/// The picture of the envelope, or the painted one, with its paper on [r]: 780 x
/// 510 or the same shape.
void drawEnvelope(Canvas c, Rect r, {int seed = 17, bool flaps = true, bool shadow = true}) {
  final p = LetterArt.envelope;
  if (p == null) return paintEnvelope(c, r, seed: seed, flaps: flaps, shadow: shadow);
  final k = r.width / 780;
  if (shadow) paintShadow(c, Path()..addRect(r.deflate(3)), lift: 18 * k);
  c.drawImageRect(
    p,
    const Rect.fromLTWH(34, 277, 796, 526),
    Rect.fromLTWH(r.left - 8 * k, r.top - 8 * k, 796 * k, 526 * k),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = kraftLight,
  );
}

/// Embers under the wax of a letter that waits: a slow light, in and out. Goes
/// over the seal, about three times as wide.
class SealGlow extends StatelessWidget {
  const SealGlow({super.key});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Breath(period: const Duration(milliseconds: 3600), builder: (context, v, _) => CustomPaint(painter: _Glow(v), size: Size.infinite)),
  );
}

/// One small picture, stretched and more or less of it.
class _Glow extends CustomPainter {
  final double v;
  _Glow(this.v) : super(repaint: Grit.epoch);

  @override
  void paint(Canvas c, Size s) {
    final box = Offset.zero & s, m = box.center;
    final halo = Bakery.get('letter glow', box, .25, (c) => c.drawRect(box, Paint()..shader = ui.Gradient.radial(m, s.width / 2, const [Color(0xFFD63A0E), Color(0xA6C42C08), Color(0x3B8A1B04), Color(0x00000000)], const [0, .3, .62, 1])));
    c.drawImageRect(
      halo,
      Offset.zero & Size(halo.width.toDouble(), halo.height.toDouble()),
      box.inflate(18 * v),
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, .1 + .42 * math.pow(v, 1.4).toDouble()),
    );
  }

  @override
  bool shouldRepaint(_Glow old) => old.v != v;
}
