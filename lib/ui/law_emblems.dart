import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'icons.dart';
import 'ornaments.dart';
import 'shells.dart';

/// Emblem of a house law on a circle of radius 100 around the origin, in two
/// inks. Each one survives being turned upside down, so both people read it.
class LawArt {
  final Path ink, accent;
  const LawArt(this.ink, this.accent);

  Path get whole => Path()
    ..fillType = PathFillType.evenOdd
    ..addPath(ink, Offset.zero)
    ..addPath(accent, Offset.zero);
}

final _cache = <int, LawArt>{};

/// In the order of the laws: dobro, fartura, garrafa, apagao, decor,
/// indenizacao, trocada, saque, firme, vira, troco, silencio.
LawArt lawArt(int i) => _cache[i % 12] ??= _draw(i % 12);

Path _new() => Path()..fillType = PathFillType.evenOdd;
Path _turn(Path p, double a, [Offset by = Offset.zero]) => p.transform((Matrix4.translationValues(by.dx, by.dy, 0)..rotateZ(a)).storage);
Path _twice(Path p) => _new()
  ..addPath(p, Offset.zero)
  ..addPath(_turn(p, math.pi), Offset.zero);
Offset _polar(double r, double deg) => Offset(r * math.cos(deg * math.pi / 180), r * math.sin(deg * math.pi / 180));
Path _poly(List<double> v) => Path()..addPolygon([for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], true);
Path _burst(int n, double out, double inner, [double from = -90]) => Path()..addPolygon([for (var i = 0; i < n * 2; i++) _polar(i.isEven ? out : inner, from + i * 180 / n)], true);

/// Curved arrow around the origin, from [a] to [b] degrees, head at [b].
Path _sweep(double r, double a, double b, double w) {
  const n = 26;
  final head = (b > a ? 1 : -1) * 24.0;
  Offset edge(int i, double s) => _polar(r + s * w / 2 * math.min(1, .25 + i / n), a + (b - a) * i / n);
  return Path()
    ..addPolygon([
      for (var i = 0; i <= n; i++) edge(i, 1),
      _polar(r + w * 1.5, b - head * .12),
      _polar(r, b + head),
      _polar(r - w * 1.5, b - head * .12),
      for (var i = n; i >= 0; i--) edge(i, -1),
    ], true);
}

/// Standing cartridge around the origin: (hull with its sun, brass).
(Path, Path) _shell(double w, double h) {
  final hull = _new()
    ..addRRect(RRect.fromRectAndCorners(Rect.fromLTRB(-w / 2, -h / 2, w / 2, h * .1), topLeft: Radius.circular(w * .16), topRight: Radius.circular(w * .16)))
    ..addPath(sunPath(Offset(0, -h * .19), w * .4), Offset.zero);
  final brass = _new()
    ..addRect(Rect.fromLTRB(-w * .52, h * .13, w * .52, h * .24))
    ..addRect(Rect.fromLTRB(-w * .52, h * .265, w * .52, h * .4))
    ..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-w * .6, h * .425, w * .6, h * .5), Radius.circular(w * .06)));
  return (hull, brass);
}

Path _flame(Offset at, double h) {
  final w = h * .34, x = at.dx, y = at.dy;
  return Path()
    ..moveTo(x, y - h)
    ..cubicTo(x + w * .3, y - h * .7, x + w * 1.15, y - h * .5, x + w, y - h * .24)
    ..cubicTo(x + w * .8, y + h * .06, x - w * .8, y + h * .06, x - w, y - h * .24)
    ..cubicTo(x - w * 1.12, y - h * .5, x - w * .1, y - h * .62, x, y - h)
    ..close();
}

LawArt _draw(int i) {
  switch (i) {
    case 0:
      // Two live shells, head to tail.
      final (hull, brass) = _shell(48, 158);
      Path pair(Path p) => _twice(_turn(p, .3, const Offset(-31, -3)));
      return LawArt(pair(brass), pair(hull));
    case 1:
      // One candle and two gifts for each side.
      final candle = _new()
        ..addRRect(RRect.fromRectAndCorners(const Rect.fromLTRB(-15, -26, 15, 50), topLeft: const Radius.circular(7), topRight: const Radius.circular(9)))
        ..addPath(_poly([-6, -20, 1, -20, -1, 6, -4, 10]), Offset.zero)
        ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-27, 55, 27, 65), const Radius.circular(4)));
      final gifts = _new();
      for (final y in const [-64.0, -21.5]) {
        gifts
          ..addOval(Rect.fromCircle(center: Offset(0, y), radius: 18.5))
          ..addPath(lozenge(Offset(0, y), 14, 20), Offset.zero);
      }
      return LawArt(_twice(_turn(candle, 0, const Offset(-54, 14))..addPath(gifts, Offset.zero)), _twice(_flame(const Offset(-54, -17), 52)));
    case 2:
      // The bottle lies flat, so nobody sees it upside down; it is turning.
      final bottle = _new()
        ..moveTo(-66, -14)
        ..quadraticBezierTo(-66, -23, -56, -23)
        ..lineTo(2, -23)
        ..quadraticBezierTo(18, -22, 27, -11)
        ..lineTo(58, -9)
        ..lineTo(58, -12)
        ..lineTo(68, -12)
        ..lineTo(68, 12)
        ..lineTo(58, 12)
        ..lineTo(58, 9)
        ..lineTo(27, 11)
        ..quadraticBezierTo(18, 22, 2, 23)
        ..lineTo(-56, 23)
        ..quadraticBezierTo(-66, 23, -66, 14)
        ..quadraticBezierTo(-58, 0, -66, -14)
        ..close()
        ..addRect(const Rect.fromLTRB(-42, -15, -4, 15))
        ..addPath(_poly([-36, 0, -23, -10, -10, 0, -23, 10]), Offset.zero);
      return LawArt(bottle, _twice(_sweep(80, 205, 318, 13)));
    case 3:
      // The sun of the cartridges, eclipsed.
      final corona = _new()
        ..addPath(_burst(16, 98, 62), Offset.zero)
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 57));
      final moon = _new()
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 51))
        ..addPath(_twice(Path()
          ..moveTo(-33, -4)
          ..quadraticBezierTo(0, -30, 33, -4)
          ..quadraticBezierTo(0, -19, -33, -4)
          ..close()), Offset.zero);
      return LawArt(moon, corona);
    case 4:
      // The order, once: full, empty, full, empty, full.
      final full = _new(), empty = _new();
      for (var k = -2; k <= 2; k++) {
        final box = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(k * 36.0, 0), width: 28, height: k == 0 ? 116 : (k.abs() == 1 ? 98 : 76)), const Radius.circular(9));
        if (k.isEven) {
          full
            ..addRRect(box)
            ..addPath(lozenge(box.center, 12, 20), Offset.zero);
        } else {
          empty
            ..addRRect(box)
            ..addRRect(box.deflate(6))
            ..addRect(Rect.fromCenter(center: box.center.translate(0, -11), width: 16, height: 9))
            ..addRect(Rect.fromCenter(center: box.center.translate(0, 11), width: 16, height: 9));
        }
      }
      return LawArt(empty, full);
    case 5:
      // Two plasters over the wound.
      Path plaster(double a) {
        final p = _new()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 172, height: 46), const Radius.circular(23)));
        for (final s in const [-1.0, 1.0]) {
          for (var k = 0; k < 3; k++) {
            for (final y in const [-10.0, 0.0, 10.0]) {
              p.addOval(Rect.fromCircle(center: Offset(s * (42 + k * 12), y), radius: 2.7));
            }
          }
          p.addRect(Rect.fromLTRB(math.min(s * 27, s * 30), -23, math.max(s * 27, s * 30), 23));
        }
        return _turn(p, a);
      }

      final top = plaster(-math.pi / 4), below = plaster(math.pi / 4);
      final band = _turn(Path()..addRect(Rect.fromCenter(center: Offset.zero, width: 190, height: 54)), -math.pi / 4);
      final drops = _new();
      for (final a in const [0.0, 90.0, 180.0, 270.0]) {
        drops.addPath(_turn(_flame(const Offset(0, -52), 34), a * math.pi / 180), Offset.zero);
      }
      return LawArt(_new()..addPath(top, Offset.zero)..addPath(pathOp(PathOperation.difference, below, band), Offset.zero), drops);
    case 6:
      // Hands reaching past each other for what is not theirs.
      final arm = _new()
        ..addPath(_turn(glyphPath(Glyph.hand), 0, const Offset(-50, -100)).transform(Matrix4.diagonal3Values(.92, .92, 1).storage), Offset.zero)
        ..addPath(_poly([-22, 1, 22, 1, 25, 11, -25, 11]), Offset.zero)
        ..addPath(_poly([-27, 15, 27, 15, 31, 38, -31, 38]), Offset.zero)
        ..addOval(Rect.fromCircle(center: const Offset(-12, 26), radius: 4))
        ..addOval(Rect.fromCircle(center: const Offset(12, 26), radius: 4));
      final right = _turn(arm, math.pi / 2, const Offset(-44, -43));
      return LawArt(right, _turn(right, math.pi));
    case 7:
      // Whoever lets go first: a bolt out of the flash.
      final bolt = _poly([17, -78, -31, 9, -4, 9, -17, 78, 31, -9, 4, -9]);
      final halo = _poly([25, -100, -48, 18, -15, 18, -25, 100, 48, -18, 15, -18]);
      return LawArt(bolt, pathOp(PathOperation.difference, _burst(14, 98, 56), halo));
    case 8:
      // A target that is also a thumb print.
      final p = _new()
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 76))
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 66));
      for (var a = 0; a < 4; a++) {
        p.addPath(_turn(_poly([0, -98, 7, -82, 0, -56, -7, -82]), a * math.pi / 2), Offset.zero);
      }
      final loops = _new();
      for (var k = 0; k < 4; k++) {
        final w = 9.0 + k * 10.5, h = 13.0 + k * 11.5, t = 2.9;
        final gap = k.isEven ? 26.0 : -30.0;
        for (final s in const [0.0, 180.0]) {
          const n = 30;
          final outer = <Offset>[], inner = <Offset>[];
          for (var j = 0; j <= n; j++) {
            final a = (gap + s + 14 + (152) * j / n) * math.pi / 180, taper = t * math.sin(math.pi * (j / n)).clamp(.25, 1);
            outer.add(Offset(math.cos(a) * (w + taper), math.sin(a) * (h + taper)));
            inner.add(Offset(math.cos(a) * (w - taper), math.sin(a) * (h - taper)));
          }
          loops.addPolygon([...outer, ...inner.reversed], true);
        }
      }
      return LawArt(p, loops);
    case 10:
      // One slug comes and another goes back, each into its own flash.
      final slug = _new()
        ..moveTo(-26, -19)
        ..lineTo(14, -19)
        ..quadraticBezierTo(46, -17, 56, 0)
        ..quadraticBezierTo(46, 17, 14, 19)
        ..lineTo(-26, 19)
        ..close()
        ..addRect(const Rect.fromLTRB(-18, -19, -13, 19))
        ..addRect(const Rect.fromLTRB(-8, -19, -3, 19));
      for (final (y, x) in const [(-13.0, -78.0), (0.0, -96.0), (13.0, -70.0)]) {
        slug.addPath(_poly([x, y, -52, y - 3.6, -31, y, -52, y + 3.6]), Offset.zero);
      }
      final flash = pathOp(PathOperation.difference, _turn(_burst(9, 30, 15), 0, const Offset(70, -30)), _turn(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 98, height: 54)), 0, const Offset(6, -30)));
      return LawArt(_twice(_turn(slug, 0, const Offset(0, -30))), _twice(flash));
    case 11:
      // A mouth sewn shut.
      final lip = Path()
        ..moveTo(-92, -2)
        ..cubicTo(-62, -20, -38, -47, -17, -44)
        ..quadraticBezierTo(-6, -42, 0, -35)
        ..quadraticBezierTo(6, -42, 17, -44)
        ..cubicTo(38, -47, 62, -20, 92, -2)
        ..quadraticBezierTo(46, -9, 0, -3)
        ..quadraticBezierTo(-46, -9, -92, -2)
        ..close();
      final thread = _new(), room = Path();
      for (var k = -2; k <= 2; k++) {
        final x = k * 27.0, h = 36.0 - k.abs() * 6;
        thread
          ..addPath(_poly([x - 9.5, -h, x - 3.5, -h - 3, x + 9.5, h, x + 3.5, h + 3]), Offset.zero)
          ..addOval(Rect.fromCircle(center: Offset(x - 6.5, -h - 1), radius: 5.4))
          ..addOval(Rect.fromCircle(center: Offset(x + 6.5, h + 1), radius: 5.4));
        room
          ..addPolygon([Offset(x - 14, -h), Offset(x - 1, -h - 5), Offset(x + 14, h), Offset(x + 1, h + 5)], true)
          ..addOval(Rect.fromCircle(center: Offset(x - 6.5, -h - 1), radius: 9.4))
          ..addOval(Rect.fromCircle(center: Offset(x + 6.5, h + 1), radius: 9.4));
      }
      var clear = Path();
      for (final m in room.computeMetrics()) {
        clear = pathOp(PathOperation.union, clear, m.extractPath(0, m.length)..close());
      }
      var sewn = _new();
      for (final m in thread.computeMetrics()) {
        sewn = pathOp(PathOperation.union, sewn, m.extractPath(0, m.length)..close());
      }
      return LawArt(pathOp(PathOperation.difference, _twice(lip), clear), sewn);
    default:
      // The phone, being turned around.
      final phone = _new()
        ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 66, height: 118), const Radius.circular(12)))
        ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 52, height: 102), const Radius.circular(5)))
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 18))
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 12))
        ..addRect(const Rect.fromLTRB(-18, -42, 18, -28))
        ..addRect(const Rect.fromLTRB(-18, 28, 18, 42));
      return LawArt(phone, _twice(_sweep(83, -38, 44, 14)));
  }
}
