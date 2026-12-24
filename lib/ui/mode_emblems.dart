import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../game/rules.dart';
import 'icons.dart';
import 'law_emblems.dart' show LawArt;
import 'ornaments.dart';
import 'shells.dart';

/// Wax and second ink of each mode.
Color modeColor(GameMode m) => switch (m) {
  GameMode.classic => const Color(0xFF8E1814),
  GameMode.quick => const Color(0xFFA2420E),
  GameMode.bluff => const Color(0xFF1D4560),
  GameMode.chaos => const Color(0xFF5E2350),
  GameMode.wager => const Color(0xFF2C5636),
  GameMode.house => const Color(0xFF1B5597),
};

final _cache = <GameMode, LawArt>{};

/// Emblem of a mode on a circle of radius 100 around the origin, in two inks.
LawArt modeArt(GameMode m) => _cache[m] ??= _draw(m);

Path _new() => Path()..fillType = PathFillType.evenOdd;
Offset _polar(double r, double deg) => Offset(r * math.cos(deg * math.pi / 180), r * math.sin(deg * math.pi / 180));
Path _poly(List<double> v) => Path()..addPolygon([for (var i = 0; i < v.length; i += 2) Offset(v[i], v[i + 1])], true);
Path _union(Path a, Path b) => pathOp(PathOperation.union, a, b);
Path _minus(Path a, Path b) => pathOp(PathOperation.difference, a, b);
Path _place(Path p, {double turn = 0, Offset by = Offset.zero, double scale = 1}) => p.transform(
  (Matrix4.translationValues(by.dx, by.dy, 0)
        ..rotateZ(turn)
        ..scaleByDouble(scale, scale, 1, 1))
      .storage,
);
Path _disc(Offset at, double r) => Path()..addOval(Rect.fromCircle(center: at, radius: r));
Path _box(double l, double t, double r, double b, [double round = 0]) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(round)));

LawArt _draw(GameMode m) {
  switch (m) {
    case GameMode.classic:
      return _duel();
    case GameMode.quick:
      return _fuse();
    case GameMode.bluff:
      return _stare();
    case GameMode.chaos:
      return _cards();
    case GameMode.wager:
      return _drum();
    case GameMode.house:
      return _house();
  }
}

/// The house gun across a sun: somebody is going to be pointed at.
LawArt _duel() {
  // Drawn level, muzzle to the right, then tilted.
  var gun = _box(4, -13, 118, -4.5, 1.5); // barrel
  gun = _union(gun, _box(4, -1, 104, 7, 1.5)); // magazine tube
  gun = _union(gun, _poly([112, -17, 116, -17, 116, -12, 112, -12])); // bead
  gun = _union(gun, _box(100, -14, 106, 8.5, 1)); // band
  gun = _union(gun, _poly([-34, -15, 6, -15, 6, 9, -28, 11, -36, 4])); // receiver
  gun = _union(
    gun,
    Path()
      ..moveTo(-32, -14)
      ..quadraticBezierTo(-50, -13, -60, -4)
      ..lineTo(-112, 5)
      ..quadraticBezierTo(-116, 18, -111, 33)
      ..lineTo(-62, 16)
      ..quadraticBezierTo(-44, 13, -30, 11)
      ..close(),
  );
  // Lever guard.
  gun = _union(
    gun,
    _minus(
      Path()
        ..moveTo(-34, 7)
        ..quadraticBezierTo(-36, 30, -14, 30)
        ..quadraticBezierTo(4, 28, 3, 7)
        ..close(),
      Path()
        ..moveTo(-28.5, 9)
        ..quadraticBezierTo(-29, 24.5, -14, 24.5)
        ..quadraticBezierTo(-2, 23, -2.5, 9)
        ..close(),
    ),
  );
  // Forend, with its grooves.
  gun = _minus(gun, _box(40, -3.4, 84, -1.6));
  var pump = _box(42, -2.4, 82, 11.5, 3);
  for (var x = 48.0; x < 80; x += 6.4) {
    pump = _minus(pump, _box(x, 0, x + 2, 9));
  }
  gun = _union(_minus(gun, _box(39, -3.4, 85, 14)), pump);
  // Engraving on the receiver, a brass disc on the stock.
  gun = _minus(gun, _box(-24, -9, -4, -2, 2));
  gun = _minus(gun, _disc(const Offset(-88, 14), 5));
  gun = _union(gun, _disc(const Offset(-88, 14), 2.4));
  gun = _place(gun, turn: -.38, scale: .9);
  final halo = _place(gun, scale: 1);
  final accent = _new()
    ..addPath(_minus(_rays(24, 98, 60, 40, 5.2), _grow(halo, 6)), Offset.zero);
  return LawArt(gun, accent);
}

/// [p] with a margin of [w] all around, for a clean gap between two inks.
Path _grow(Path p, double w) {
  var out = p;
  for (var i = 0; i < 12; i++) {
    out = _union(out, p.shift(_polar(w, i * 30.0)));
  }
  return out;
}

/// Blades around the centre, alternately long and short.
Path _rays(int n, double long, double short, double from, double half) {
  final p = Path();
  for (var i = 0; i < n; i++) {
    final a = i * 360 / n - 90, d = _polar(1, a), e = Offset(-d.dy, d.dx), end = i.isEven ? long : short + (long - short) * .45;
    p.addPolygon([d * from + e * (half * .55), d * (from + (end - from) * .55) + e * half, d * end, d * (from + (end - from) * .55) - e * half, d * from - e * (half * .55)], true);
  }
  return p;
}

/// A coil of fuse, almost gone, with the spark at its end.
LawArt _fuse() {
  const turns = 2.35, n = 150;
  Offset spine(double t) => _polar(17 + 57 * t, -150 + 360 * turns * t);
  final cord = <Offset>[], back = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final t = i / n, a = spine(math.max(0, t - .004)), b = spine(math.min(1, t + .004)), d = (b - a) / (b - a).distance, w = Offset(-d.dy, d.dx) * 7.2 * math.min(1, .55 + 4 * t);
    cord.add(spine(t) + w);
    back.add(spine(t) - w);
  }
  var rope = Path()..addPolygon([...cord, ...back.reversed], true);
  // The twist: slanted cuts all along.
  final cuts = Path();
  for (var i = 4; i < n - 1; i += 4) {
    final t = i / n, a = spine(t - .004), b = spine(t + .004), d = (b - a) / (b - a).distance, e = Offset(-d.dy, d.dx), at = spine(t);
    cuts.addPolygon([at + e * 8 + d * 4.4, at + e * 8 + d * 6.6, at - e * 8 - d * 4.4, at - e * 8 - d * 6.6], true);
  }
  rope = _minus(rope, cuts);
  final end = spine(1), spark = Path()
    ..addPolygon([
      for (var i = 0; i < 24; i++) end + _polar(i.isOdd ? 11 : (i % 4 == 0 ? 40 : 25), i * 15 - 12),
    ], true);
  final sparks = Path();
  for (final (r, a, s) in const [(47.0, 20.0, 4.6), (52.0, -38.0, 3.6), (46.0, 74.0, 3.2), (56.0, 48.0, 2.6), (44.0, -80.0, 2.8)]) {
    sparks.addPath(lozenge(end + _polar(r, a), s * 2, s * 2.8), Offset.zero);
  }
  final accent = _new()
    ..addPath(_minus(spark, _disc(end, 5)), Offset.zero)
    ..addPath(sparks, Offset.zero);
  return LawArt(_minus(rope, _place(_grow(spark, 3.4))), accent);
}

/// Two eyes across the table, each with one kind of shell in the pupil.
LawArt _stare() {
  final ink = _new(), accent = _new();
  Path almond(double k) => Path()
    ..moveTo(-96 * k, 4 * k)
    ..quadraticBezierTo(-50 * k, -40 * k, 0, -40 * k)
    ..quadraticBezierTo(50 * k, -40 * k, 96 * k, 4 * k)
    ..quadraticBezierTo(48 * k, 37 * k, 0, 37 * k)
    ..quadraticBezierTo(-48 * k, 37 * k, -96 * k, 4 * k)
    ..close();
  for (final up in [false, true]) {
    final by = Offset(0, up ? -47 : 47), turn = up ? math.pi : 0.0;
    var lid = _minus(almond(1), _place(almond(.8), by: const Offset(0, 1)));
    // Lashes grow away from the middle, so the two stares meet.
    for (final a in const [-58.0, -29.0, 0.0, 29.0, 58.0]) {
      final x = a * 1.05, y = 34 - x.abs() * .19;
      lid = _union(lid, _poly([x - 4.6, y - 4, x + 4.6, y - 4, x * 1.2, y + 17]));
    }
    final iris = _minus(_disc(const Offset(0, -1), 29), _disc(const Offset(0, -1), 24));
    ink
      ..addPath(_place(lid, turn: turn, by: by), Offset.zero)
      ..addPath(_place(iris, turn: turn, by: by), Offset.zero);
    if (up) {
      accent.addPath(_place(sunPath(const Offset(0, -1), 20), turn: turn, by: by), Offset.zero);
    } else {
      final disc = _disc(const Offset(0, -1), 20);
      accent.addPath(_place(_minus(_minus(disc, _box(-24, -9.5, 24, -3.5)), _box(-24, 1.5, 24, 7.5)), turn: turn, by: by), Offset.zero);
    }
  }
  return LawArt(ink, accent);
}

/// Three cards of the house, fanned; the compass eye is on the top one.
LawArt _cards() {
  Path card([double grow = 0]) => _box(-34 - grow, -56 - grow, 34 + grow, 56 + grow, math.max(1, 7 + grow));
  final at = [(-.42, const Offset(-39, 7)), (.42, const Offset(39, 7)), (0.0, const Offset(0, -8))];
  final front = _place(card(4.6), turn: at[2].$1, by: at[2].$2);
  final ink = _new(), accent = _new();
  for (final (i, (turn, by)) in at.indexed) {
    var edge = _place(_minus(card(), card(-4.5)), turn: turn, by: by);
    var face = _place(card(-9.5), turn: turn, by: by);
    if (i < 2) {
      edge = _minus(edge, front);
      face = _minus(face, front);
      // Lattice, like the backs on the table.
      final cuts = Path();
      for (var x = -120.0; x < 120; x += 13) {
        cuts
          ..addPolygon([Offset(x, -60), Offset(x + 1.9, -60), Offset(x + 61.9, 60), Offset(x + 60, 60)], true)
          ..addPolygon([Offset(x + 60, -60), Offset(x + 61.9, -60), Offset(x + 1.9, 60), Offset(x, 60)], true);
      }
      for (final m in cuts.computeMetrics()) {
        face = _minus(face, _place(m.extractPath(0, m.length)..close(), turn: turn, by: by));
      }
      accent.addPath(face, Offset.zero);
    } else {
      final c = by;
      final star = pathOp(PathOperation.intersect, compassPath(c, 39, ring: false), face);
      ink
        ..addPath(star, Offset.zero)
        ..addPath(_minus(_disc(c, 15.5), _disc(c, 13)), Offset.zero);
      accent.addPath(_place(glyphPath(Glyph.eye), by: c - const Offset(10.5, 10.7), scale: .21), Offset.zero);
      for (final k in [1.0, -1.0]) {
        ink.addPath(lozenge(c + Offset(22 * k, -42 * k), 7, 10), Offset.zero);
      }
    }
    ink.addPath(edge, Offset.zero);
  }
  return LawArt(ink, accent);
}

/// The blue fire of the house in its cup, and the two candles that face it from
/// the same side.
LawArt _house() {
  Path fire(double x, double base, double h, double lean) => Path()
    ..moveTo(x + lean, base - h)
    ..cubicTo(x + h * .08 + lean * .5, base - h * .72, x + h * .40, base - h * .55, x + h * .36, base - h * .22)
    ..cubicTo(x + h * .33, base + h * .03, x - h * .33, base + h * .03, x - h * .36, base - h * .22)
    ..cubicTo(x - h * .39, base - h * .46, x - h * .20, base - h * .52, x - h * .17, base - h * .70)
    ..cubicTo(x - h * .10, base - h * .60, x - h * .06, base - h * .62, x - h * .05, base - h * .58)
    ..cubicTo(x - h * .10, base - h * .78, x + lean * .4, base - h * .88, x + lean, base - h)
    ..close();
  // The heart of the fire stays empty, and something in it looks back.
  final flame = _minus(fire(0, 27, 124, 7), _place(fire(0, 0, 66, 4), by: const Offset(0, 21))), pupil = lozenge(const Offset(0, 2), 9, 26);
  final cup = _minus(
    Path()
      ..moveTo(-46, 32)
      ..lineTo(46, 32)
      ..quadraticBezierTo(43, 59, 12, 66)
      ..lineTo(8, 79)
      ..quadraticBezierTo(10, 87, 31, 90)
      ..lineTo(31, 97)
      ..lineTo(-31, 97)
      ..lineTo(-31, 90)
      ..quadraticBezierTo(-10, 87, -8, 79)
      ..lineTo(-12, 66)
      ..quadraticBezierTo(-43, 59, -46, 32)
      ..close(),
    _box(-60, 39.5, 60, 42.5),
  );
  final ink = _new()..addPath(cup, Offset.zero);
  for (final s in [1.0, -1.0]) {
    var wax = _box(-12, 33, 12, 97, 3);
    wax = _union(wax, _box(-17, 91, 17, 97, 1.5));
    wax = _minus(wax, _poly([-7, 38, -3.4, 38, -4.4, 60, -6.6, 66]));
    // Both lean the same way: towards the fire.
    final candle = _union(_union(wax, _box(-1.4, 26, 1.4, 34)), _minus(fire(0, 27, 44, 6), _place(fire(0, 0, 20, 2), by: const Offset(0, 24))));
    ink.addPath(_place(candle, by: const Offset(-75, 0)).transform(Matrix4.diagonal3Values(s, 1, 1).storage), Offset.zero);
  }
  return LawArt(ink, _new()
    ..addPath(flame, Offset.zero)
    ..addPath(pupil, Offset.zero));
}

/// The drum seen from behind: one live primer among the blanks.
LawArt _drum() {
  final ink = _new(), accent = _new();
  // Fluted rim.
  var rim = _disc(Offset.zero, 97);
  for (var i = 0; i < 7; i++) {
    rim = _minus(rim, _disc(_polar(104, i * 360 / 7 - 90 + 180 / 7), 15));
  }
  for (var i = 0; i < 7; i++) {
    rim = _minus(rim, _disc(_polar(62, i * 360 / 7 - 90), 24.5));
  }
  rim = _minus(rim, _disc(Offset.zero, 21));
  ink.addPath(rim, Offset.zero);
  for (var i = 0; i < 7; i++) {
    final at = _polar(62, i * 360 / 7 - 90), live = i == 1;
    final shell = _new()
      ..addPath(_disc(at, 20.5), Offset.zero)
      ..addPath(live ? sunPath(at, 15) : _disc(at, 15.5), Offset.zero);
    if (!live) shell.addPath(_disc(at, 6), Offset.zero);
    (live ? accent : ink).addPath(live ? (_new()..addPath(_disc(at, 20.5), Offset.zero)..addPath(sunPath(at, 16.5), Offset.zero)) : shell, Offset.zero);
  }
  ink
    ..addPath(_minus(_disc(Offset.zero, 15), _disc(Offset.zero, 11)), Offset.zero)
    ..addPath(lozenge(Offset.zero, 11, 15), Offset.zero);
  return LawArt(ink, accent);
}
