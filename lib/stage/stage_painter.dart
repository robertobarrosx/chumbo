import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../game/rules.dart';
import '../ui/bakery.dart';
import '../ui/letters/address.dart';
import '../ui/letters/owners_plate.dart' show OwnersPlate;
import 'actors.dart';
import 'assets.dart';
import 'layout.dart';
import 'mood.dart';
import 'stage.dart';
import 'tacks.dart';

Rgb _mul(Rgb c, double k) => (c.$1 * k, c.$2 * k, c.$3 * k);
Rgb _add(Rgb a, Rgb b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
Rgb _mix(Rgb a, Rgb b, double t) => t <= 0 ? a : _add(_mul(a, 1 - t), _mul(b, t));

/// Tints and gains of the rig, shared by the table and by every sprite on it.
abstract final class Rig {
  static const Rgb candle = (1.0, .47, .14);
  static const Rgb red = (1.0, .045, .03), blast = (1.0, .70, .40), cold = (.13, .38, 1.0), day = (.78, .80, .82);
  static const lampGain = .50, fillGain = .34, candleGain = .62, redGain = 1.25, blastGain = .50;

  /// Same light on sprites, whose bake is already normalised.
  static const spriteLamp = .92, spriteFill = .30, spriteCandle = .85;

  /// The fire that ends the night of the house, the bulb and the room while it burns, and
  /// then the sun and the sky in a window.
  static const Rgb gold = (1.0, .50, .15), amber = (1.12, .70, .34), dusk = (.44, .27, .14), sun = (1.0, .81, .57), sky = (.55, .74, 1.0);
  static const sunGain = 4.7, skyGain = 1.9, spriteSun = 1.5, spriteSky = .62;
}

/// Flips between screen space and the scene.
Matrix4 sceneMatrix(Size size, Stage s) {
  final k = min(size.width / coreSize.width, size.height / coreSize.height);
  final shake = s.shake;
  final m = Matrix4.identity()
    ..translateByDouble(size.width / 2 + shake.offset.dx * k, size.height / 2 + shake.offset.dy * k, 0, 1)
    ..rotateZ(shake.angle)
    ..scaleByDouble(k * s.zoom, k * s.zoom, 1, 1)
    ..translateByDouble(-tableCenter.dx - s.pan.dx, -tableCenter.dy - s.pan.dy, 0, 1);
  return m;
}

class StagePainter extends CustomPainter {
  final Stage s;

  /// Physical pixels in one of the canvas, for what has to be baked sharp.
  final double pixels;

  /// Something that lies on the table with the gun on top of it: [Postcard].
  final void Function(Canvas c, StagePainter by)? under;
  StagePainter(this.s, {this.pixels = 1, this.under}) : super(repaint: s);
  GameAssets get a => s.assets;

  final _paint = Paint();
  late Canvas c;

  /// Physical pixels in a unit of the table.
  late double _ratio;

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    _ratio = min(size.width / coreSize.width, size.height / coreSize.height) * pixels;
    c.save();
    c.clipRect(Offset.zero & size);
    c.transform(Float64List.fromList(sceneMatrix(size, s).storage));
    _vigil();
    _well();
    _day ? _morning() : _table();
    _knock();
    if (s.plate case final text?) _plate(text, _ratio);
    _ring();
    for (final d in s.decals) {
      _decal(d);
    }
    if (s.castFrom case final from? when s.muzzle > .02) _cast(from);
    if (_day) _shades();
    for (final side in s.files) {
      side.forEach(_shell);
    }
    for (final side in s.slips) {
      side.forEach(_slip);
    }
    for (final sh in s.shells.where((e) => e.lift <= 0)) {
      _shell(sh);
    }
    if (s.capsule case final k? when k.lift <= .02) _capsule(k);
    for (var p = 0; p < 2; p++) {
      for (final it in s.items[p]) {
        if (it != null && it.lift <= .02) _item(it);
      }
    }
    for (var p = 0; p < 2; p++) {
      if (s.cuffs[p] > 0) _cuffs(p);
    }
    _candles();
    _cups();
    for (final p in s.props) {
      if (!p.above) _prop(p);
    }
    if (s.seal case final k?) _seal(k);
    if (s.watch case final w?) _watch(w);
    under?.call(c, this);
    _gun();
    for (final sh in s.shells.where((e) => e.lift > 0)) {
      _shell(sh);
    }
    if (s.capsule case final k? when k.lift > .02) _capsule(k);
    for (var p = 0; p < 2; p++) {
      for (final it in s.items[p]) {
        if (it != null && it.lift > .02) _item(it);
      }
    }
    if (s.barrel case final b?) _barrel(b);
    if (s.held case final h?) _item(h);
    for (final p in s.props) {
      if (p.above) _prop(p);
    }
    _specks();
    for (final p in s.puffs) {
      _puff(p);
    }
    for (final b in s.blasts) {
      _blast(b);
    }
    c.restore();
    _overlay(size);
  }

  // ------------------------------------------------------------- lights

  double _cone(Offset d) {
    final q = 1 + d.distanceSquared / 1.21e6;
    return 1 / (q * q);
  }

  double _dark(Offset p) {
    final v = ((p.dy - 811) / 1300 + .27).clamp(0.0, 1.0);
    return 1 - (s.dark[1] * (1 - v) + s.dark[0] * v);
  }

  double _burning(CandleActor k) => k.power * (1 - .62 * k.flinch);
  double _flicker(CandleActor k) => _burning(k) * (.84 + .22 * noise1(s.time * 7.5 + k.index * 13, 31 + k.player)) * _stature[k.player];

  /// How much of the work of the dead lamp falls on each flame of a side: all of
  /// it on one that is alone. That flame stands up and burns brighter, and beats
  /// like the person it belongs to. The two sides are never in step.
  final _share = [0.0, 0.0], _stature = [1.0, 1.0];
  void _vigil() {
    for (var p = 0; p < 2; p++) {
      final t = (s.time * .95 + p * .5) % 1, beat = exp(-t * 11) + .55 * exp(-pow((t - .24) * 10, 2).toDouble());
      _share[p] = s.vigil / max(1, s.candles[p].fold(0.0, (v, k) => v + k.power));
      _stature[p] = 1 + pow(_share[p], .7) * (1.5 + .5 * beat);
    }
  }

  double _side(int p) => s.candles[p].fold(0.0, (v, k) => v + _flicker(k)) * (1 + 1.9 * _share[p]) / 6;

  /// What comes from everywhere: the night of each table, the day for whoever plays
  /// in it and, with nothing but two flames to see by, what the walls give back of
  /// them. The day is light like any other: where the scene has none, neither has it.
  Rgb get _night {
    final night = _mul(_add(_mul(_mix(s.mood.fill, Rig.dusk, s.gold), 1 + .8 * s.daylight), _mul(Rig.day, s.daylight)), s.fill);
    if (s.dawn > 0 && !a.hasDay) return _add(night, _mul(Rig.day, 2.4 * s.dawn));
    return s.vigil <= 0 ? night : _add(night, _mul(Rig.candle, .2 * s.vigil * (_stature[0] + _stature[1])));
  }

  /// The colour of the bulb.
  Rgb get _filament => _mix(s.mood.lamp, Rig.amber, s.gold);

  /// That of the fire in the stairs.
  Rgb get _below => _mix(Rig.cold, Rig.gold, s.gold);

  /// It is morning, and there is what to draw it with. Without it the room only gets
  /// lighter, as for people who play by day.
  bool get _day => s.dawn > 0 && s.well <= 0 && a.hasDay;
  double get _rising => tan(s.sun * pi / 180);
  static const _toSun = Offset(-.92718, -.37461);

  /// The sun on what no shader asks about it.
  Rgb _sunned(Offset p) => _day ? _mul(Rig.sun, Rig.spriteSun * s.sunAt(p)) : const (0, 0, 0);

  /// The lamp is turned up to keep its place in it.
  double get _bulb => s.lampNow * (1 + .5 * s.daylight);

  /// The light on whatever is at [p]. By day the things that people read and touch
  /// take more of it than the wood they lie on: a reflection would eat both alike.
  Rgb _ambient(Offset p) => _mul(_ground(p), 1 + .7 * s.daylight);

  /// The light on the table itself.
  Rgb _ground(Offset p) {
    final d = p - tableCenter;
    var l = _mul(_filament, _bulb * _cone(d - s.lampSwing) * Rig.spriteLamp);
    l = _add(l, _mul(_night, Rig.spriteFill));
    if (_day) l = _add(l, _mul(Rig.sky, s.sunlight * s.dawn * Rig.spriteSky));
    l = _add(l, _mul(Rig.red, s.red * .8));
    l = _add(l, _mul(Rig.blast, s.muzzle * 1.1 / (1 + d.distanceSquared / 3.2e5)));
    return _mul(l, _dark(p));
  }

  /// Strongest candle light at [p]: direction in screen space and colour.
  (Offset, Rgb) _candleAt(Offset p) {
    var dir = Offset.zero, w = 0.0;
    for (final (i, side) in s.candles.indexed) {
      final reach = 5.2e4 * (1 + 5 * _share[i]);
      for (final k in side) {
        if (k.power <= 0) continue;
        final d = k.base - p, f = _flicker(k) / (1 + d.distanceSquared / reach);
        dir += d / (d.distance + 60) * f;
        w += f;
      }
    }
    return (dir, _mul(Rig.candle, w * Rig.spriteCandle * _dark(p)));
  }

  /// The light on what lies flat on the ring in front of [side], for pictures
  /// that already have their brass painted in.
  Color ringLight(int side) {
    final at = seat(side, const Offset(500, 1520)), d = at - tableCenter;
    final around = _bulb * _cone(d - s.lampSwing) * Rig.spriteLamp + s.fill * (1 + 1.4 * s.daylight) * Rig.spriteFill + s.red * .5 + s.muzzle * 1.1 / (1 + d.distanceSquared / 3.2e5) + (_day ? .5 * s.dawn + .6 * s.sunAt(at) : 0);
    final up = s.wellGlow, cold = up * (1 - s.gold), k = pow((around * _dark(at) + _candleAt(at).$2.$1 * .8 + up * .22).clamp(0, 1), 1 / 2.2).toDouble(), warm = (1 - k) * (1 - cold), tint = s.mood.hud;
    // Brass under blue light goes brown before it goes green.
    return Color.from(alpha: 1, red: k * tint.r * (1 - .42 * cold), green: k * (1 - warm * .16) * tint.g * (1 - .44 * cold), blue: k * (1 - warm * .34) * tint.b);
  }

  /// The one other moving light: blast, spot, alarm or the flames of the house.
  (Offset, Rgb) _hotAt(Offset p) {
    if (s.wellGlow > .01) {
      final up = tableCenter - p;
      return (up, _mul(_below, s.wellGlow * 1.5 / (1 + up.distanceSquared / 1.6e5) * _dark(p)));
    }
    final d = s.spot - p;
    final k = s.spotPower / (1 + d.distanceSquared / 1.6e5);
    if (k < .2 && s.cups.isNotEmpty) return _coldAt(p);
    final sc = s.spotColor;
    final spot = _mul((sc.r * sc.r, sc.g * sc.g, sc.b * sc.b), k * 1.6);
    if (s.red > .02 && k < .2) return (Offset(p.dx < 500 ? -400 : 400, 0), _mul(Rig.red, s.red * 1.4));
    return (d, spot);
  }

  // ------------------------------------------------------------- drawing helpers

  int _i = 0;
  late ui.FragmentShader _sh;
  void _begin(ui.FragmentShader sh, Size size) {
    _sh = sh;
    _i = 0;
    _f(size.width);
    _f(size.height);
  }

  void _f(double v) => _sh.setFloat(_i++, v);
  void _rgb(Rgb v) {
    _f(v.$1);
    _f(v.$2);
    _f(v.$3);
  }

  /// The edges are off the glass, or there is nothing on them: only a picture that
  /// is cut wants them [smooth]. On the web that is another program to compile, and
  /// the first shot would wait for it.
  void _quad(Size size, {bool smooth = false}) => _box(Offset.zero & size, smooth: smooth);
  void _box(Rect box, {bool smooth = false}) => c.drawRect(
    box,
    _paint
      ..shader = _sh
      ..isAntiAlias = smooth,
  );

  void _at(Offset pos, double angle, double scale, Size size, Offset pivot, void Function() draw, {double sx = 1, double sy = 1}) {
    c.save();
    c.translate(pos.dx, pos.dy);
    if (angle != 0) c.rotate(angle);
    c.scale(scale * sx, scale * sy);
    c.translate(-size.width * pivot.dx, -size.height * pivot.dy);
    draw();
    c.restore();
  }

  Offset _turn(Offset o, double a) => Offset(o.dx * cos(a) - o.dy * sin(a), o.dx * sin(a) + o.dy * cos(a));

  void _shadow(String name, Offset pos, double angle, double scale, Size size, double lift, double alpha, {Offset pivot = const Offset(.5, .5), int cols = 1, int rows = 1, int frame = 0}) {
    final img = a.image('${name}_sh'), cell = Size(img.width / cols, img.height / rows);
    // The lamp hangs over the centre: shadows fall outwards and grow with height.
    final out = pos - tableCenter + const Offset(0, .001) - s.lampSwing * .4;
    var off = out * (.012 + lift * .10) + out / out.distance * (4 + lift * 46);
    // By day that lamp is out, and all it leaves is the dark right under things.
    if (_day) {
      off = -_toSun * 5;
      alpha *= .55;
    }
    _at(pos + off, angle, scale * (1 + lift * .10), size, pivot, () {
      c.drawImageRect(
        img,
        Offset(frame % cols * cell.width, frame ~/ cols * cell.height) & cell,
        Offset.zero & size,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, (alpha * (.92 - lift * .42)).clamp(0, 1)),
      );
    });
  }

  /// The long shadows of the last shot, one for everything that stands on the
  /// table.
  void _cast(Offset from) {
    void item(ItemActor? it) => it == null || it.lift > .02 ? null : _throw(from, itemSprite(it.item), it.pos, it.angle, it.scale * .92, _itemSize, 1.1);
    s.items.expand((side) => side).forEach(item);
    for (final sh in [...s.shells, ...s.files[0], ...s.files[1]].where((e) => e.tumble == null)) {
      _throw(from, shellSprite(sh.kind, spent: sh.spent), sh.pos, sh.angle, sh.scale, const Size(180, 80), .8);
    }
    for (final k in s.candles.expand((side) => side)) {
      final name = 'candle_${'abc'[k.variant]}';
      _throw(from, name, k.base, seatAngle(k.player), 1, candleSize, 2.6, pivot: a.candle(name).base);
    }
    for (final p in s.vests.nonNulls) {
      _throw(from, p.sprite, p.pos, p.angle, p.scale, p.size, 2.2);
    }
  }

  void _throw(Offset from, String name, Offset pos, double angle, double scale, Size size, double tall, {Offset pivot = const Offset(.5, .5)}) {
    if (!a.has('${name}_sh')) return;
    final img = a.image('${name}_sh'), out = pos - from, way = atan2(out.dy, out.dx), dark = min(1.0, s.muzzle * .8);
    // The muzzle is low: what stands further away throws a longer one.
    final long = 1 + tall * (.35 + out.distance / 520), half = size.shortestSide * scale * .42;
    for (final (k, alpha) in [(long, .40), (1 + (long - 1) * .6, .34), (1 + (long - 1) * .3, .34)]) {
      c.save();
      c.translate(pos.dx, pos.dy);
      c.rotate(way);
      c.translate(half * (k - 1), 0);
      c.scale(k, 1 + .05 * k);
      c.rotate(angle - way);
      c.scale(scale);
      c.translate(-size.width * pivot.dx, -size.height * pivot.dy);
      c.drawImageRect(
        img,
        Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
        Offset.zero & size,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha * dark),
      );
      c.restore();
    }
  }

  void _lit(
    String name,
    Offset pos,
    double angle,
    double scale,
    Size size, {
    Offset pivot = const Offset(.5, .5),
    double alpha = 1,
    double glow = 0,
    double sx = 1,
    (double, double, double) heat = (0, 1, 0),
    double boost = 1,
    (double, double) crop = (0, 1),
    double tall = .25,
    (double, double) stand = (0, 0),
  }) {
    _at(pos, angle, scale, size, pivot, sx: sx, () {
      _begin(_day ? a.sunlit(name) : a.lit(name), size);
      _f(crop.$1);
      _f(0);
      _f(crop.$2 - crop.$1);
      _f(1);
      _lights(pos, angle, boost, sx.sign);
      _f(heat.$1);
      _f(heat.$2);
      _f(heat.$3);
      _f(alpha.clamp(0, 1));
      _f(glow);
      if (_day) {
        _place(pos, angle, scale, size, pivot);
        _f(_rising);
        _f(s.slats);
        _f(tall);
        _f(stand.$1);
        _f(stand.$2);
        _bird();
      }
      _quad(size, smooth: crop != (0.0, 1.0));
    });
  }

  /// Where a sprite lies, for a shader that has to know what of the blind it sees.
  void _place(Offset pos, double angle, double scale, Size size, Offset pivot) {
    final x = cos(angle) * scale / 100, y = sin(angle) * scale / 100, foot = Offset(size.width * pivot.dx, size.height * pivot.dy), at = (pos - tableCenter) / 100;
    _f(x);
    _f(y);
    _f(at.dx - foot.dx * x + foot.dy * y);
    _f(at.dy - foot.dx * y - foot.dy * x);
  }

  /// What the lit shaders ask first: the light around [pos] and the two that
  /// come from somewhere, as seen by a sprite turned by [angle].
  void _lights(Offset pos, double angle, double boost, [double mirror = 1]) {
    final (cd, cc) = _candleAt(pos);
    final (hd, hc) = _day ? (_toSun, _mul(Rig.sun, s.sunlight * Rig.spriteSun / sin(s.sun * pi / 180))) : _hotAt(pos);
    void dir(Offset d, double z) {
      // Into sprite space, with y up.
      final x = d.dx * cos(-angle) - d.dy * sin(-angle), y = d.dx * sin(-angle) + d.dy * cos(-angle);
      final n = sqrt(x * x + y * y) + 1e-6, k = 1 / sqrt(1 + z * z);
      _f(x / n * k * mirror);
      _f(-y / n * k);
      _f(z * k);
    }

    _rgb(_mul(_ambient(pos), boost));
    dir(cd, .75);
    _rgb(cc);
    dir(hd, _day ? _rising : .55);
    _rgb(hc);
  }

  void _plain(
    String name,
    Offset pos,
    double angle,
    double scale,
    Size size, {
    Offset pivot = const Offset(.5, .5),
    double alpha = 1,
    int cols = 1,
    int rows = 1,
    int frame = 0,
    Rgb? light,
    bool add = false,
    double sx = 1,
    double sy = 1,
  }) {
    if (alpha <= 0) return;
    _at(pos, angle, scale, size, pivot, sx: sx, sy: sy, () {
      _begin(a.plain(name), size);
      _f(frame % cols / cols);
      _f(frame ~/ cols / rows);
      _f(1 / cols);
      _f(1 / rows);
      _rgb(light ?? _ambient(pos));
      _f(alpha.clamp(0, 1));
      _f(add ? 1 : 0);
      _quad(size);
    });
  }

  // ------------------------------------------------------------- layers

  void _table() {
    c.save();
    c.translate(tableRect.left, tableRect.top);
    _begin(a.fx('table'), tableRect.size);
    _rgb(_mul(_filament, _bulb * a.pass('lamp') * Rig.lampGain));
    _rgb(_mul(_night, a.pass('fill') * Rig.fillGain));
    _rgb(_mul(Rig.blast, s.muzzle * a.pass('muzzle') * Rig.blastGain));
    _rgb(_mul(Rig.candle, _side(0) * a.pass('can1') * Rig.candleGain));
    _rgb(_mul(Rig.candle, _side(1) * a.pass('can2') * Rig.candleGain));
    _rgb(_mul(Rig.red, s.red * a.pass('red') * Rig.redGain));
    _f(s.lampSwing.dx);
    _f(s.lampSwing.dy);
    _f(s.spot.dx - tableRect.left);
    _f(s.spot.dy - tableRect.top);
    _f(330);
    _f(s.spotPower);
    final sc = s.spotColor;
    _rgb((sc.r * sc.r, sc.g * sc.g, sc.b * sc.b));
    _f(s.dark[1]);
    _f(s.dark[0]);
    _rgb(linear(s.mood.hide));
    _rgb(linear(s.mood.felt));
    _f(Curves.easeInOut.transform((s.well / .12).clamp(0, 1)));
    _f(((s.well - .1) / .9).clamp(0, 1) * pi / 3);
    _f(s.wellGlow * _shiver(9));
    _f((s.well / .1).clamp(0, 1));
    _rise();
    _f(s.gold);
    _quad(tableRect.size);
    c.restore();
  }

  /// The same table by day: `table_day.frag`. Flames give as much light as ever, and next
  /// to that of the sun it is nothing.
  void _morning() {
    // There are two pictures of what the sun does in the trays, low and high, and half of each
    // is two suns: it goes from one to the other late, and fast.
    final low = tan(Stage.sunrise * pi / 180), up = const Interval(.36, .66).transform(((_rising - low) / (tan(Stage.noon * pi / 180) - low)).clamp(0, 1)), pale = 1 - .8 * s.dawn;
    c.save();
    c.translate(tableRect.left, tableRect.top);
    _begin(a.fx('table_day'), tableRect.size);
    _rgb(_mul(_filament, _bulb * a.pass('lamp') * Rig.lampGain));
    _rgb(_mul(_night, a.pass('fill') * Rig.fillGain));
    _rgb(_mul(Rig.candle, pale * _side(0) * a.pass('can1') * Rig.candleGain));
    _rgb(_mul(Rig.candle, pale * _side(1) * a.pass('can2') * Rig.candleGain));
    // It gets its own colours back from the light, and not before it.
    for (final it in [s.mood, Mood.classic]) {
      _rgb(linear(it.hide));
      _rgb(linear(it.felt));
    }
    _f(_rising);
    _f(low);
    _f(s.slats);
    _f(Curves.easeInOut.transform(((s.dawn - .6) / .38).clamp(0, 1)));
    _f(a.pass('sun_low') * (1 - up));
    _f(a.pass('sun_high') * up);
    _rgb(_mul(Rig.sun, s.sunlight * Rig.sunGain));
    _rgb(_mul(Rig.sky, s.sunlight * s.dawn * a.pass('sky') * Rig.skyGain));
    _f(s.lite ? 0 : s.dawn);
    _f(s.time);
    _bird();
    _quad(tableRect.size);
    c.restore();
  }

  /// It goes along the gap between two slats, and its shadow up the stripe over the gun, with
  /// three beats of its wings.
  void _bird() {
    final t = s.bird, high = 6.35 + .22 * sin(t * pi * 3 - 1);
    _f(-8.6 + 17.2 * t - high * .83867 / _rising * .64941);
    _f(high);
    _f(.34 + .86 * pow(sin(t * pi * 3), 2));
    _f(t > 0 && t < 1 ? .92 : 0);
  }

  /// Everything the sun finds on the table throws a shadow, as long as it is low.
  void _shades() {
    void lies(String name, Offset pos, double angle, double scale, Size size, double tall, double alpha, [Offset pivot = const Offset(.5, .5)]) {
      final reach = _turn(-_toSun * (tall * 100 / _rising), -angle) / scale;
      _at(pos, angle, scale, size, pivot, () {
        _begin(a.shade(name), size);
        _f(reach.dx);
        _f(reach.dy);
        _f(0);
        _f(0);
        _place(pos, angle, scale, size, pivot);
        _f(_rising);
        _f(s.slats);
        _f(alpha * _shade);
        final box = Offset.zero & size;
        _box(box.expandToInclude(box.shift(reach)));
      });
    }

    for (final sh in [...s.shells, ?s.capsule].where((e) => e.tumble == null)) {
      lies(shellSprite(sh.kind, spent: sh.spent), sh.pos, sh.angle, sh.scale, const Size(180, 80), .42 * sh.scale + sh.lift, sh.alpha);
    }
    for (final k in s.candles.expand((side) => side)) {
      final m = _wax(k), far = m.tall * 100 / _rising, way = (-_toSun).direction;
      _at(k.base, way, 1, Size.zero, Offset.zero, () {
        _begin(a.shade('candle_a'), candleSize);
        _f(0);
        _f(0);
        _f(m.wide);
        _f(far);
        _place(k.base, way, 1, Size.zero, Offset.zero);
        _f(_rising);
        _f(s.slats);
        _f(k.alpha * _shade);
        _box(Rect.fromLTRB(-m.wide - 4, -m.wide - 8, far + m.wide + 24, m.wide + 8));
      });
    }
    final g = s.gun;
    if (g.alpha > 0 && g.aim <= .02) lies(g.sawed ? 'gun_sawed' : 'gun', g.pos, g.angle, g.scale, gunFrame, .33 + g.lift, g.alpha, _grip);
  }

  /// How much darker it is without the sun than with it.
  static const _shade = .72;

  /// How tall a candle is and how thick, in units and pixels of the table.
  ({double tall, double wide}) _wax(CandleActor k) => const [(tall: 1.04, wide: 23.0), (tall: .69, wide: 25.0), (tall: .35, wide: 27.5)][k.variant];

  /// Fire is never still: what flame [i] of the stairs makes of its strength now.
  double _shiver(int i) => .86 + .2 * noise1(s.time * 6 + i * 40, 37);

  /// The light of the stairs in the air over them, and where it comes from: the
  /// strongest of the flames.
  void _rise() {
    var from = Offset.zero, all = .0001;
    void add(Offset at, double k) {
      from += at * (k * k * k);
      all += k * k * k;
    }

    if (s.wellGlow > 0) {
      add(_walker, s.wellFire);
      for (var i = 0; i < 8; i++) {
        add(_wick(i), s.wellFlames[i]);
      }
    }
    _f(from.dx / all);
    _f(from.dy / all);
    _f(s.wellGlow * _shiver(9) * .11);
    _f(s.time);
  }

  /// Where the flame that goes down is: along the spiral, between two wicks.
  Offset get _walker {
    final i = s.wellAt.floor().clamp(0, 7), from = _wick(i), to = _wick(min(i + 1, 7)), t = s.wellAt - i;
    final turn = (to.direction - from.direction + pi) % (2 * pi) - pi;
    return Offset.fromDirection(from.direction + turn * t, from.distance + (to.distance - from.distance) * t);
  }

  /// The wick of step [i], off the centre of the table.
  Offset _wick(int i) => (a.well.wicks[i] - const Offset(.5, .5)) * _wellRim / .48;

  /// How wide the leather has opened: the corners of what eight arcs leave.
  double get _mouth {
    final d = 2 * 391 * sin((1 - ((s.well - .1) / .9).clamp(0, 1)) * pi / 6);
    return max(sqrt(391 * 391 - .14645 * d * d) - .92388 * d, 35 * (s.well / .1).clamp(0, 1));
  }

  /// Where the walls of the stairs start, under the lip of the brass.
  static const _wellRim = 394.0;

  /// The stairs to the cellar, under the leather that opens over them: the light of
  /// the bar that falls in, that of every flame, and the flames.
  void _well() {
    if (s.well <= 0) return;
    c.drawCircle(tableCenter, _wellRim, _paint..shader = null);
    if (!a.hasWell) return;
    final size = Size.square(_wellRim / .96 * 2), of = a.well;
    _at(tableCenter, 0, 1, size, const Offset(.5, .5), () {
      _begin(a.fx('well'), size);
      _f(of.room * (s.lampNow + s.gold * s.spotPower));
      for (var i = 0; i < 8; i++) {
        _f(of.flame * (s.wellLight(i) * _shiver(i) * 2.4 + glimmer(i)));
      }
      _rise();
      _f(_mouth);
      _f(s.gold);
      _quad(size);
    });
    void burn(Offset wick, double far, double seed, double power) {
      if (power <= .01) return;
      // From above a flame points at whoever looks, and away from the middle. It is
      // larger than its candle would have it, and a weak one more than a strong one:
      // across a table it has to tell a step that is open from one that is not.
      _flame(tableCenter + wick, wick.direction + pi / 2, far * 1.15, seed, pow(power, .6).toDouble(), cold: 1 - s.gold, wide: 2.1);
    }

    for (var i = 7; i >= 0; i--) {
      // One wick, one flame: that of the step waits for the other to go on.
      final alone = 1 - max(0.0, 1 - (i - s.wellAt).abs()) * min(1, s.wellFire);
      burn(_wick(i), of.scale[i], i * .23 + .1, s.wellFlames[i] * _shiver(i) * alone);
    }
    final i = s.wellAt.floor().clamp(0, 6);
    burn(_walker, of.scale[i] + (of.scale[i + 1] - of.scale[i]) * (s.wellAt - i), .77, s.wellFire * _shiver(8));
  }

  /// What is seen of step [i] by no flame at all.
  double glimmer(int i) => 0;

  /// The wave of a knock lifts the leather: a ridge with its light and its
  /// shadow, gone before it gets to the brass.
  void _knock() {
    final t = s.knockAge / .55;
    if (t >= 1 || s.lite) return;
    final r = 30 + 430 * Curves.easeOutCubic.transform(t), fade = pow(1 - t, 1.6) * s.knockForce;
    final ridge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 34 * (1 - t * .6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: tableCenter, radius: 401)));
    c.drawCircle(s.knockAt, r + 20, ridge..color = Color.fromRGBO(0, 0, 0, .55 * fade));
    c.drawCircle(
      s.knockAt,
      r - 10,
      ridge
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(255, 190, 130, .34 * fade * s.lampNow.clamp(0, 1)),
    );
    c.restore();
  }

  /// The bar has owners: their names, screwed to the ring in front of each
  /// person.
  void _plate(String text, double ratio) {
    final names = OwnersPlate.image(text, ratio);
    for (final side in const [0, 1]) {
      c.save();
      if (side == 1) {
        c.translate(tableCenter.dx * 2, tableCenter.dy * 2);
        c.rotate(pi);
      }
      final light = ringLight(side), cold = s.wellGlow * .75 * (1 - s.gold), risen = _day ? min(1.0, s.dawn * 5) : 0.0;
      if (cold > .01) {
        // Like the rest of the ring, it gives the blue light back as blue.
        List<double> row(double k, double way, int own) => [for (final (i, w) in const [.40, .50, .10].indexed) (i == own ? k * (1 - cold) : 0) + way * w * cold, 0, 0];
        final (r, g, b) = (row(light.r, .50, 0), row(light.g, .80, 1), row(light.b, 1.16, 2));
        c.drawImageRect(names, Offset.zero & Size(names.width.toDouble(), names.height.toDouble()), OwnersPlate.box, Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.matrix([...r, ...g, ...b, 0, 0, 0, 1, 0]));
      } else if (risen < 1) {
        Bakery.draw(c, names, OwnersPlate.box, light: light);
      }
      if (risen > 0) {
        // It stands on the ring, and the stripes go over both. Its brass was painted with a
        // light of its own, and takes less of the colour of the sun.
        const box = OwnersPlate.box;
        final to = side == 0 ? 0.0 : pi, up = s.sun * pi / 180;
        c.translate(box.left, box.top);
        _begin(a.sunlitPicture(names), box.size);
        for (final v in const [0.0, 0.0, 1.0, 1.0]) {
          _f(v);
        }
        _rgb(_mul(const (.30, .37, .58), s.dawn));
        for (final v in [0.0, 0.0, 1.0, 0.0, 0.0, 0.0, cos(up), 0.0, sin(up)]) {
          _f(v);
        }
        _rgb(_mul(const (.90, .92, 1.06), 1.2 / sin(up)));
        for (final v in [0.0, 1.0, 0.0, risen, 0.0]) {
          _f(v);
        }
        _place(tableCenter + _turn(box.topLeft - tableCenter, to), to, 1, box.size, Offset.zero);
        _f(_rising);
        _f(s.slats);
        _f(.1);
        _f(0);
        _f(0);
        _bird();
        _quad(box.size);
      }
      c.restore();
    }
  }

  void _ring() {
    if (s.fuse <= 0 && s.ringIdle <= .01 && s.cordOn <= .01) return;
    const size = Size(1040, 1040);
    c.save();
    c.translate(tableCenter.dx - 520, tableCenter.dy - 520);
    _begin(a.fx('ring'), size);
    _f(s.time);
    _f(s.fuse);
    _f(s.fuseAngle);
    _f(s.ringIdle);
    final t = s.ringTint;
    _rgb((t.r, t.g, t.b));
    _f(s.cordRadius);
    _f(s.cord);
    _f(s.cordOn);
    _f(s.cordAngle);
    _f(s.alarm);
    _quad(size);
    c.restore();
  }

  void _decal(Decal d) {
    if (d is Crack) return; // Glass lies above everything: see _glass.
    // What is burnt into the leather goes with it.
    final there = (d.pos - tableCenter).distance > 391 ? 1.0 : (1 - s.well / .12).clamp(0.0, 1.0);
    _plain(d.sprite, d.pos, d.angle, 1, Size.square(d.size), alpha: d.alpha * there, light: _add(_add(_ground(d.pos), _sunned(d.pos)), _mul(_candleAt(d.pos).$2, .8)));
  }

  static const _itemSize = Size(230, 230);

  void _item(ItemActor i) {
    final name = itemSprite(i.item);
    if (i.item == Item.coin && i.flip != 0) return _coin(i);
    final hop = s.hop(i.pos), scale = i.scale * (1 + hop * .10), angle = i.angle + hop * .07 * (i.pos.dx < 500 ? -1 : 1);
    _shadow(name, i.pos, angle, scale, _itemSize, i.lift + hop * .55, i.alpha);
    // Iron and black silk are as dark as the cloth they lie on.
    final dark = switch (i.item) { Item.cuffs => 1.9, Item.blindfold => 1.6, Item.pliers => 1.4, _ => 1.0 };
    _lit(name, i.pos, angle, scale, _itemSize, alpha: i.alpha, glow: i.glow, boost: dark * (1 + i.lift * .25));
  }

  void _coin(ItemActor i) {
    final half = i.flip.floor(), f = i.flip - half;
    final frame = (f * 16).floor().clamp(0, 15);
    // Same coin as the one on the tray, whose frame is wider.
    const size = Size(188, 188);
    _shadow('coin_lead', i.pos, i.angle, i.scale, size, i.lift, i.alpha);
    // One sheet for each half turn.
    if (f < .02) {
      _lit(half.isEven ? 'coin_lead' : 'coin_skull', i.pos, i.angle, i.scale, size, alpha: i.alpha, boost: 1.2);
    } else {
      _plain(half.isEven ? 'coin_spin' : 'coin_spin_back', i.pos, i.angle, i.scale, size, cols: 8, rows: 2, frame: frame, alpha: i.alpha, light: _mul(_ambient(i.pos), 1.35));
    }
  }

  void _prop(PropActor p) {
    if (p.alpha <= 0 || !a.has(p.sprite)) return;
    final hop = s.hop(p.pos), scale = p.scale * (1 + hop * .05), sheet = p.cols * p.rows > 1;
    if (a.has('${p.sprite}_sh')) _shadow(p.sprite, p.pos, p.angle, scale, p.size, p.lift + hop * .4, p.alpha, cols: p.cols, rows: p.rows, frame: p.frame);
    if (sheet) {
      // As bright as `_lit` would have it: a sheet takes the place of a sprite.
      final light = _add(_mul(_ambient(p.pos), 1.1 + p.lift * .25), _mul(_candleAt(p.pos).$2, .7));
      _plain(p.sprite, p.pos, p.angle, scale, p.size, cols: p.cols, rows: p.rows, frame: p.frame, alpha: p.alpha, light: light);
    } else {
      // A vest under the barrel is what both people look at, in a room that goes dark
      // around it and with maybe a single flame to see it by.
      final seen = p.above && s.vests.contains(p) ? 1 + (1.3 + .8 * s.daylight) * s.focus : 1;
      _lit(p.sprite, p.pos, p.angle, scale, p.size, sx: p.squash, alpha: p.alpha, glow: p.glow * seen, boost: 1.1 + p.lift * .25);
      final hot = p.embers, burns = '${p.sprite}_glow';
      if (hot > 0 && a.has(burns)) _plain(burns, p.pos, p.angle, scale, p.size, sx: p.squash, alpha: p.alpha, add: true, light: (hot, hot, hot));
    }
    if (p.address case final to? when p.frame < _lifts.length) _address(to, p, scale);
  }

  /// How high the long flaps of an envelope still look in each of the pictures in which it
  /// opens, from where they fold. In the next one their other side is up.
  static const _lifts = [1.0, .96, .85, .52];

  void _address(Address to, PropActor p, double scale) {
    final ink = to.image(_ratio), up = _lifts[p.frame];
    for (final side in const [0, 1]) {
      _at(p.pos, p.angle + pi * side, scale, Address.onTable, const Offset(.5, .5), () {
        // However dark it gets there, ink is darker than the paper under it.
        c.drawImageRect(ink, Offset.zero & Size(ink.width.toDouble(), ink.height.toDouble()), Rect.fromLTRB(0, Address.onTable.height * (1 - up), Address.onTable.width, Address.onTable.height), Paint()
          ..blendMode = BlendMode.multiply
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, p.alpha.clamp(0, 1)));
      });
    }
  }

  void _seal(SealActor k) {
    final size = a.frame('seal', SealActor.frame);
    _shadow('seal', k.pos, k.angle, k.scale, size, k.lift, k.alpha);
    _at(k.pos, k.angle, k.scale, size, const Offset(.5, .5), () {
      _begin(a.seal(), size);
      _lights(k.pos, k.angle, 1.15);
      _f(k.warm[0]);
      _f(k.warm[1]);
      _f(k.crack);
      _f(k.alpha.clamp(0, 1));
      _quad(size);
    });
  }

  /// The open watch. In the end each hand runs from the rival of its owner to
  /// them, and what it is off by burns on the rim, from seven to its tip.
  void _watch(WatchActor w) {
    if (w.alpha <= 0 || !a.has('watch_dial')) return;
    _shadow('watch_dial', w.pos, w.angle, w.scale, WatchActor.size, w.lift, w.alpha);
    _lit('watch_dial', w.pos, w.angle, w.scale, WatchActor.size, alpha: w.alpha, glow: w.glow * .5, boost: 1.1 + w.lift * .25);
    for (final side in const [1, 0]) {
      if (w.miss[side] > 0) _missed(w, side, w.miss[side] * w.alpha);
    }
    for (final side in const [1, 0]) {
      final k = w.shown[side] * w.alpha;
      if (k <= 0) continue;
      _shadow('watch_hand', w.pos, w.angleOf(side), w.scale, WatchActor.hand, .1, k, pivot: WatchActor.hub);
      _lit('watch_hand', w.pos, w.angleOf(side), w.scale, WatchActor.hand, pivot: WatchActor.hub, alpha: k, boost: 1.4);
    }
  }

  /// Glowing iron laid on pale enamel: the scorch around it is what shows there.
  void _missed(WatchActor w, int side, double k) {
    final box = Rect.fromCircle(center: w.pos, radius: 240 * w.scale), from = w.goalOf(side), sweep = w.missOf(side) * w.miss[side], pays = w.loser == side;
    final p = Paint()..style = PaintingStyle.stroke;
    void stroke(double wide, Color color, {double blur = 0, BlendMode mode = BlendMode.srcOver}) {
      p
        ..strokeWidth = wide * w.scale
        ..color = color.withValues(alpha: color.a * k)
        ..blendMode = mode
        ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
      c.drawArc(box, from, sweep, false, p);
      // Seven itself: a notch across the ring of minutes.
      c.drawLine(w.pos + s.dir(from) * (box.width / 2 - 20), w.pos + s.dir(from) * (box.width / 2 + 20), p..strokeWidth = p.strokeWidth * .7);
    }

    stroke(30, const Color(0xB3240803), blur: 9);
    stroke(17, pays ? const Color(0xFFA8140A) : const Color(0xFFB2590E));
    stroke(8, pays ? const Color(0xFFFF5A33) : const Color(0xFFFFCB6B));
    stroke(26, pays ? const Color(0x80FF2A10) : const Color(0x59FF9A30), blur: 12, mode: BlendMode.plus);
  }

  void _slip(SlipActor i) {
    final front = cos(i.flip * pi) < 0;
    final name = !front ? 'card_back' : (i.face == Shell.live ? 'card_live' : 'card_blank');
    _plain(name, i.pos, i.angle, i.scale, const Size(170, 272), alpha: i.alpha, sx: max(.02, cos(i.flip * pi).abs()), light: _mul(_ambient(i.pos), 1.25));
  }

  void _shell(ShellActor sh) {
    if (sh is StandingShell && sh.up) return _upright(sh);
    if (sh.tumble case final t?) {
      _plain(
        '${shellSprite(sh.kind, spent: sh.spent)}_tumble', sh.pos, sh.angle, sh.scale, const Size(200, 200), //
        cols: 8, rows: 2, frame: ((t % 1) * 16).floor() % 16, alpha: sh.alpha, light: _mul(_ambient(sh.pos), 1.2),
      );
      return;
    }
    const size = Size(180, 80);
    final name = shellSprite(sh.kind, spent: sh.spent), hop = s.hop(sh.pos), scale = sh.scale * (1 + hop * .14);
    _shadow(name, sh.pos, sh.angle, scale, size, sh.lift + hop * .6, sh.alpha);
    _lit(name, sh.pos, sh.angle + hop * .12, scale, size, alpha: sh.alpha, boost: 1.1);
  }

  /// All there is to be seen of a shell on its end is its brass, the same
  /// whichever it is. It is as tall as it is long, so its shadow starts further
  /// away.
  void _upright(StandingShell sh) {
    const size = Size(80, 80);
    final hop = s.hop(sh.pos), scale = sh.scale * (1 + hop * .14);
    _shadow('shell_stand', sh.pos, sh.angle, scale, size, sh.lift + hop * .5 + .22, sh.alpha);
    _lit('shell_stand', sh.pos, sh.angle, scale, size, alpha: sh.alpha, boost: 1.5);
  }

  /// The trophy: a spent shell with one cut for every win in a row.
  void _capsule(ShellActor k) {
    _shell(k);
    if (s.notches == 0 || k.alpha < .1) return;
    final amb = _add(_ambient(k.pos), _mul(_candleAt(k.pos).$2, .8));
    c.save();
    c.translate(k.pos.dx, k.pos.dy);
    c.rotate(k.angle);
    c.scale(k.scale);
    final n = min(s.notches, 9), cut = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      // Across the hull, from the brass towards the mouth.
      final x = 34 - i * 11.0;
      cut
        ..strokeWidth = 3.6
        ..color = Color.fromRGBO(12, 5, 3, k.alpha * .9);
      c.drawLine(Offset(x - 2, -24), Offset(x + 3, -2), cut);
      cut
        ..strokeWidth = 1.3
        ..color = Color.fromRGBO((255 * amb.$1).round().clamp(0, 255), (214 * amb.$2).round().clamp(0, 255), (160 * amb.$3).round().clamp(0, 255), k.alpha * .8);
      c.drawLine(Offset(x + .6, -24), Offset(x + 5.6, -2), cut);
    }
    c.restore();
  }

  /// Irons over the tray: they fall open in the first half and snap shut in the
  /// second. Breaking them plays it backwards.
  void _cuffs(int p) {
    const size = Size(900, 352);
    final v = s.cuffs[p], at = seat(p, const Offset(500, 1745)), turn = seatAngle(p);
    if (v >= 1) {
      _shadow('cuffs_shut', at, turn, 1, size, 0, 1);
      _lit('cuffs_shut', at, turn, 1, size, boost: 1.25);
      return;
    }
    final fall = Curves.easeInQuad.transform(min(1, v * 2)), snap = v < .5 ? 0 : 1 + ((v - .5) * 10).floor();
    _plain('cuffs_snap', at, turn, 1.45 - .45 * fall, size, rows: 6, frame: min(snap, 5), alpha: min(1, v * 5), light: _mul(_ambient(at), 1.15));
  }

  void _candles() {
    const size = candleSize;
    for (final side in s.candles) {
      for (final k in side) {
        final name = 'candle_${'abc'[k.variant]}', m = a.candle(name), rot = seatAngle(k.player);
        _shadow(name, k.base, rot, 1, size, 0, k.alpha, pivot: m.base);
        // By day it is as tall as it looks, and the stripes climb it.
        _lit(name, k.base, rot, 1, size, pivot: m.base, alpha: k.alpha, tall: 0, stand: (m.base.dy * size.height, _wax(k).tall / ((m.base.dy - m.wick.dy) * size.height)));
        if (k.power > 0) {
          _plain('${name}_glow', k.base, rot, 1, size, pivot: m.base, alpha: k.alpha * min(1, _flicker(k)), add: true, light: _mul(Rig.candle, 1.5 * (1 - .7 * s.dawn)));
        }
      }
    }
    for (final side in s.candles) {
      for (final k in side) {
        final rot = seatAngle(k.player), wick = s.wickOf(k);
        final tall = 1 + .1 * s.vigil * _stature[k.player];
        if (k.power > .01) _flame(wick, rot, .86 * tall, k.index * .37 + k.player * .5 + .1, _burning(k) * (.93 + .12 * noise1(s.time * 5 + k.index * 9, 33)), wind: k.wind, gain: 1 - .55 * s.dawn);
        if (k.smoke > 0) _wisp(wick, rot, 1 - k.smoke, k.index * .23 + k.player * .4);
      }
    }
  }

  double _blaze(CupActor k) => k.power * (1 - .5 * s.cower) * (.88 + .2 * noise1(s.time * 6 + k.seed * 40, 35));

  /// What the flames of the house throw on [p].
  (Offset, Rgb) _coldAt(Offset p) {
    var dir = Offset.zero, w = 0.0;
    for (final k in s.cups) {
      if (k.power <= 0) continue;
      final d = k.pos - p, f = k.power / (1 + d.distanceSquared / 4.2e4);
      dir += d / (d.distance + 60) * f;
      w += f;
    }
    return (dir, _mul(_below, w * .9 * _dark(p)));
  }

  /// The house has cups for candles, and the bare fires that run round the ring.
  void _cups() {
    if (s.cups.isEmpty || !a.has('cup')) return;
    const size = CupActor.size;
    for (final k in s.cups) {
      if (k.bare || k.alpha <= 0) continue;
      final name = k.torn && a.has('cup_broken') ? 'cup_broken' : 'cup', hop = s.hop(k.pos), scale = k.scale * (1 + hop * .06);
      _shadow(name, k.pos, k.angle, scale, size, k.lift + hop * .5, k.alpha);
      _lit(name, k.pos, k.angle, scale, size, alpha: k.alpha, boost: 1.1 + k.lift * .25);
      if (k.power > 0) _plain('cup_glow', k.pos, k.angle, scale, size, alpha: k.alpha * min(1, _blaze(k)), add: true, light: const (1.25, 1.25, 1.25));
    }
    for (final k in s.cups) {
      if (k.power > .01) _flame(k.pos, k.lean, .9 * max(1, k.scale), k.seed, _blaze(k), wind: k.wind, cold: 1 - 2 * s.gold, wide: 1.35);
      if (k.smoke > 0) _wisp(k.pos, k.lean, 1 - k.smoke, k.seed);
    }
  }

  /// Fire on a wick at [at]. [cold] is the blue one of the house; below zero there is no
  /// blue left at the foot of it either, where more of them meet and it would add up.
  void _flame(Offset at, double angle, double scale, double seed, double power, {double wind = 0, double gain = 1, double cold = 0, double wide = 1}) {
    const size = Size(250, 330);
    _at(at, angle, scale, size, const Offset(.5, .72), sx: wide, () {
      _begin(a.fx('flame'), size);
      _f(s.time);
      _f(seed);
      _f(power);
      _f(wind);
      _f(gain);
      _f(cold);
      _quad(size);
    });
  }

  /// The thread of smoke of a fire that has just gone out, [age] from 0 to 1.
  void _wisp(Offset at, double angle, double age, double seed) {
    const size = Size(150, 230);
    // The sun goes through all of it, whatever stripe its candle stands in.
    final day = _day ? s.dawn : 0.0, sun = _mul(Rig.sun, day * (.5 + .9 * s.sunAt(at, 150)));
    _at(at, angle, 1 + .3 * day, size, const Offset(.5, .86), () {
      _begin(a.fx('smoke'), size);
      _f(age);
      _f(seed);
      _f(.75 + .9 * day);
      _rgb(_add(_add(_mul(_ground(at), .5), sun), (.03, .035, .04)));
      _f(0);
      _f(-1.6);
      _quad(size);
    });
  }

  static const gunFrame = Size(840, 240);

  /// The frame is centred on (0, -0.2) units, so the pivot sits a little above its middle.
  static const _grip = Offset(.5, .5 - 20 / 240);

  /// [sawCut] as a fraction of the gun frame.
  static final barrelCut = .5 + sawCut.dx / gunFrame.width;

  void _gun() {
    final g = s.gun;
    if (g.alpha <= 0) return;
    const pivot = _grip;
    final pos = g.pos - s.dir(g.angle) * g.recoil * 62, hop = s.hop(g.pos), scale = g.scale * (1 + hop * .035);
    final name = g.sawed ? 'gun_sawed' : 'gun';
    final frames = '${name}_aim';
    if (g.aim > .02 && a.has(frames)) {
      _shadow(name, pos, g.angle, g.scale * .97, gunFrame, g.lift + g.aim * .5, g.alpha, pivot: pivot);
      const size = Size(400, 900);
      final f = (g.aim * 15).round().clamp(0, 15);
      final light = _add(_ambient(pos), _mul(_candleAt(pos).$2, .7));
      _plain(frames, pos, g.angle - pi / 2, g.scale * (1 + g.recoil * .05), size, cols: 8, rows: 2, frame: f, light: _mul(light, 1.12), alpha: g.alpha);
      _tacks(pos, g.scale, f);
      if (g.flash > 0) {
        _plain('${name}_aim_flash', pos, g.angle - pi / 2, g.scale * (1 + g.recoil * .05), size, light: _mul(Rig.blast, g.flash * 2.4), alpha: g.alpha, add: true);
      }
      return;
    }
    _shadow(name, pos, g.angle, scale, gunFrame, g.lift + hop * .4, g.alpha, pivot: pivot);
    _lit(name, pos, g.angle, scale, gunFrame, pivot: pivot, alpha: g.alpha, glow: g.glow, heat: (barrelCut, .028, g.heat), boost: 1.12);
    _lit('pump', pos - s.dir(g.angle) * 52 * g.pump * scale, g.angle, scale, gunFrame, pivot: pivot, alpha: g.alpha, glow: g.glow, boost: 1.12);
    _tacks(pos, scale);
  }

  /// The tacks on the stock, which turns them out of sight as the gun goes up.
  void _tacks(Offset pos, double scale, [int frame = 0]) {
    if (s.tacks == 0 || frame >= stockRoll.length) return;
    final g = s.gun, size = stockPart.size / 1.8;
    Offset at(Offset px) => pos + _turn(onGun(px), g.angle) * scale;
    c.save();
    if (frame > 0) {
      c
        ..translate(pos.dx, pos.dy)
        ..rotate(g.angle)
        ..scale(scale)
        ..transform(stockRoll[frame].storage)
        ..scale(1 / scale)
        ..rotate(-g.angle)
        ..translate(-pos.dx, -pos.dy);
    }
    // Those that are not in the picture yet go one by one.
    final baked = a.tacks <= s.tacks ? a.tacks : 0;
    if (baked > 0) _lit('tacks', at(stockPart.center), g.angle, scale, size, alpha: g.alpha, glow: g.glow, boost: 1.12);
    for (var i = baked; i < s.tacks; i++) {
      final last = i == s.tacks - 1, up = last ? s.tackUp : 0.0;
      _lit('tack', at(tackPlaces[i]) - Offset(0, 90 * up), g.angle, scale * (1 + 1.4 * up), const Size.square(tackSize / 1.8), alpha: g.alpha * (1 - up), glow: g.glow + (last ? s.tackHot * 1.4 : 0), boost: 1.12);
    }
    c.restore();
  }

  void _barrel(Actor b) => _lit(
    'gun', b.pos, b.angle, b.scale, Size(gunFrame.width * (1 - barrelCut), gunFrame.height), //
    pivot: const Offset(.5, .29), alpha: b.alpha, crop: (barrelCut, 1), heat: (0, .09, .8 * b.alpha),
  );

  void _specks() {
    final add = Paint()..blendMode = BlendMode.plus;
    final wood = Paint();
    const src = Rect.fromLTWH(0, 0, 64, 64);
    final tf = <RSTransform>[], rects = <Rect>[], cols = <Color>[];
    for (final p in s.particles) {
      switch (p.kind) {
        case Speck.mote:
          final d = p.pos - tableCenter;
          final fade = sin((p.life / p.maxLife).clamp(0, 1) * pi);
          final glow = _risen(p.pos), l = s.lampNow * _cone((d - s.lampSwing) * 1.7) * fade * .42 + (_day ? s.sunAt(p.pos, p.z) * fade : 0), cold = glow.$3 * fade, warm = max(0.0, glow.$1 - glow.$3) * fade;
          if (l + cold + warm < .02) continue;
          tf.add(RSTransform.fromComponents(rotation: 0, scale: p.size / 12, anchorX: 32, anchorY: 32, translateX: p.pos.dx, translateY: p.pos.dy));
          rects.add(src);
          cols.add(Color.lerp(const Color(0xFFFFD6A0), const Color(0xFF8CC0FF), cold / (l + cold + warm))!.withValues(alpha: (l + cold + warm).clamp(0, 1)));
        case Speck.ember:
          final l = (p.life / p.maxLife).clamp(0.0, 1.0);
          tf.add(RSTransform.fromComponents(rotation: 0, scale: p.size / 9, anchorX: 32, anchorY: 32, translateX: p.pos.dx, translateY: p.pos.dy));
          rects.add(src);
          // Never as far as yellow: in a dark corner that comes out green.
          cols.add(Color.fromRGBO(255, (64 + 96 * l).round(), 22, l * (.6 + .4 * noise1(s.time * 9 + p.spin, 41))));
        case Speck.spark:
          final l = (p.life / p.maxLife).clamp(0.0, 1.0), mid = (120 + 120 * l).round(), low = (40 + 150 * l * l).round();
          add
            ..strokeWidth = p.size * (.5 + l)
            ..strokeCap = StrokeCap.round
            ..color = p is ColdSpark ? Color.fromRGBO(low, mid, 255, l) : Color.fromRGBO(255, mid, low, l);
          c.drawLine(p.pos, p.pos - p.vel * .022, add);
        case Speck.splinter || Speck.wax || Speck.fibre:
          final l = min(1.0, p.life * 2), amb = _ground(p.pos).$1;
          // Straw is pale, and shines in any light there is.
          final k = p.kind == Speck.fibre ? pow((amb + _candleAt(p.pos).$2.$1).clamp(.03, 1.0), .7) : (amb * .8).clamp(.05, 1.0);
          final (r, g, b, thick) = switch (p.kind) {
            Speck.wax => (176, 26, 18, .7),
            Speck.fibre => (228, 190, 130, .1),
            _ => (150, 92, 52, .22),
          };
          wood.color = Color.fromRGBO((r * k).round(), (g * k).round(), (b * k).round(), l);
          c.save();
          c.translate(p.pos.dx, p.pos.dy);
          c.rotate(p.angle);
          c.scale(1 + p.z / 300);
          c.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * thick), wood);
          c.restore();
      }
    }
    if (tf.isNotEmpty) {
      c.drawAtlas(a.dot, tf, rects, cols, BlendMode.modulate, null, Paint()..blendMode = BlendMode.plus);
    }
  }

  /// What the light of the stairs gives to the smoke and the dust at [p].
  Rgb _risen(Offset p) => s.wellGlow <= 0 ? const (0, 0, 0) : _mul(_below, s.wellGlow * 1.5 / (1 + (p - tableCenter).distanceSquared / 1.6e5));

  void _puff(Puff p) {
    final size = Size.square(p.size);
    // Over the stairs it is no smoke but cold air: it has their light, and hardly
    // any of the bar's.
    final cold = min(1.0, s.well * 3), hot = pow(1 - p.age, 14) * 3 * (1 - cold);
    _at(p.pos + p.velocity * p.age, 0, 1, size, const Offset(.5, .5), () {
      _begin(a.fx('smoke'), size);
      _f(p.age);
      _f(p.seed);
      _f(p.density);
      _rgb(_add(_add(_mul(_add(_ground(p.pos), _sunned(p.pos)), .42 * (1 - .85 * cold)), _mul(_candleAt(p.pos).$2, .5)), _add(_mul(Rig.blast, hot), _risen(p.pos))));
      _f(p.drift.dx);
      _f(p.drift.dy);
      _quad(size);
    });
  }

  void _blast(Blast b) {
    final size = Size(b.size, b.size * .8);
    _at(b.pos, b.angle, 1, size, const Offset(.30, .5), () {
      _begin(a.fx('flash'), size);
      _f(b.age);
      _f(b.seed);
      _f(s.calmFlashes ? .5 : 1);
      _quad(size);
    });
  }

  void _overlay(Size size) {
    _begin(a.fx('overlay'), size);
    _f(s.time);
    _f((.86 + .12 * s.vigil) * (1 - .5 * s.daylight) * (1 - .55 * s.dawn));
    _f(s.lite ? 0 : .055);
    _f(s.blood[1]);
    _f(s.blood[0]);
    _f(s.white);
    _f(s.black);
    _f(s.focus * (1 - .3 * s.daylight));
    _f(s.heart);
    _quad(size);
    _glass(size);
  }

  /// The broken glass belongs to the phone, not to the table: whatever the camera
  /// does, it stays where it is. [fresh]: what of it lies above the words too.
  void _glass(Size size, {bool fresh = false}) {
    final cracks = s.decals.whereType<Crack>().where((d) => d.alpha > 0 && (!fresh || d.fresh > 0));
    if (cracks.isEmpty) return;
    final k = min(size.width / coreSize.width, size.height / coreSize.height), seen = (1 - s.black) * (1 - min(1, s.white));
    c.save();
    c.translate(size.width / 2, size.height / 2);
    c.scale(k);
    c.translate(-tableCenter.dx, -tableCenter.dy);
    for (final d in cracks) {
      final side = d.pos.dy > tableCenter.dy ? 0 : 1, box = Size.square(d.size);
      Offset inside(Offset o) => _turn(o, -d.angle) / d.size;
      final flames = [
        for (final f in s.candles[side])
          if (f.power > 0) (inside(f.base + seat(side, tableCenter + const Offset(0, -74)) - tableCenter - d.pos) + const Offset(.5, .5), _flicker(f)),
      ]..sort((a, b) => (a.$1 - const Offset(.5, .5)).distance.compareTo((b.$1 - const Offset(.5, .5)).distance));
      _at(d.pos, d.angle, 1, box, const Offset(.5, .5), () {
        _begin(a.glass(d.sprite), box);
        for (var i = 0; i < 4; i++) {
          final (at, power) = i < flames.length ? flames[i] : (Offset.zero, 0.0);
          _f(at.dx);
          _f(at.dy);
          _f(power * .62);
        }
        _rgb(_add(_mul(_ground(d.pos), .16), _mul(const (1.0, .93, .84), .05 + s.muzzle * .5 + (fresh ? .30 : 0))));
        final shade = inside(const Offset(1.6, 2.8));
        _f(shade.dx);
        _f(shade.dy);
        _f(.02 + 1.12 * d.grown);
        _f(d.alpha * seen * (fresh ? d.fresh : 1));
        _quad(box);
      });
    }
    c.restore();
  }

  @override
  bool shouldRepaint(StagePainter old) => old.s != s;
}

/// The ring of the table on its own, with the stairs under it, as large as the
/// square it is given.
class WellPainter extends StagePainter {
  /// How much a touch lights each step, whether anything burns on it or not.
  final List<double> touched;
  WellPainter(super.s, this.touched, {super.pixels});

  /// What of the table fits, from its middle; the brass ends a little before.
  static const reach = 456.0, _brass = 443.5;

  /// The well itself in a square of [size]: from its middle to its walls.
  static double radius(Size size) => size.shortestSide / 2 * StagePainter._wellRim / reach;

  @override
  double glimmer(int i) => .012 + .3 * touched[i];

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 2 / reach;
    c = canvas;
    c.save();
    c.translate(size.width / 2, size.height / 2);
    c.scale(k);
    c.translate(-tableCenter.dx, -tableCenter.dy);
    c.drawCircle(tableCenter + const Offset(0, 5), _brass, Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
    c.clipPath(Path()..addOval(Rect.fromCircle(center: tableCenter, radius: _brass)));
    _vigil();
    _well();
    _table();
    if (s.plate case final text?) _plate(text, k * pixels);
    c.restore();
  }
}

/// For a moment nothing lies above glass that has just broken: neither a plate
/// nor a card. It is the phone that was hit.
class GlassPainter extends StagePainter {
  GlassPainter(super.s);

  static bool busy(Stage s) => !s.assets.bare && s.decals.any((d) => d is Crack && d.fresh > 0);

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    c.save();
    c.clipRect(Offset.zero & size);
    _vigil();
    _glass(size, fresh: true);
    c.restore();
  }
}

/// What a contest of two leaves above the plates of the interface: the matches
/// that jump from under each finger, and the rope that reaches each hand. Drawn
/// in table coordinates, inside whatever already follows the camera.
class ContestPainter extends StagePainter {
  ContestPainter(super.s);

  static bool busy(Stage s) => (s.rope != null || s.sticks.isNotEmpty) && s.assets.has('rope_strand');

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    if (s.rope case final r?) _rope(r);
    s.sticks.forEach(_stick);
  }

  // ------------------------------------------------------------- matches

  static const _stickSize = Size(210, 32);

  void _stick(StickActor k) {
    if (k.alpha <= 0) return;
    _shadow('stick', k.pos, k.angle, k.scale, _stickSize, k.lift, k.alpha);
    if (k.burnt < 1) _lit('stick', k.pos, k.angle, k.scale, _stickSize, alpha: k.alpha, boost: 1.15);
    if (k.burnt > 0) _lit('stick_burnt', k.pos, k.angle, k.scale, _stickSize, alpha: k.alpha * k.burnt, boost: 1.15);
    if (k.flame <= .01) return;
    // The flame walks from the head towards the fingers.
    final at = k.pos + s.dir(k.angle) * (92 - 150 * k.burnt) * k.scale;
    _flame(at, seatAngle(k.side), .42 * k.scale, (k.pos.dx * .013 + k.side * .4) % 1, k.flame);
  }

  // ------------------------------------------------------------- the rope

  /// Table pixels across the frame of the strand, whose rope fills five eighths; and across
  /// that of the cord of a blind.
  static const _band = 40.0, _thin = 23.0;
  static const _cuts = 28;

  void _rope(RopeActor r) {
    final knot = r.cord ? cordRing : s.gun.pos + _turn(ropeKnot + Offset(r.slide, 0), s.gun.angle) * s.gun.scale;
    for (final side in const [1, 0]) {
      _half(r, side, knot);
    }
    if (r.cord) {
      return _hangs(r, knot);
    }
    // What is left of each strand that gave way sticks out of the knot.
    for (var i = 0; i < r.frayed; i++) {
      _lit('rope_end_a', knot, s.gun.angle + const [1.0, 4.0, 2.3][i], 1.3, const Size(100, 46), pivot: const Offset(.02, .5), alpha: r.alpha * r.knot, boost: 1.15);
    }
    if (r.knot > 0) {
      final t = r.knot;
      _shadow('rope_knot', knot, pi / 2, 1.35, const Size(100, 100), .05, t * r.alpha);
      _lit('rope_knot', knot, pi / 2 + (1 - t) * .8, 1.35 * (1.6 - .6 * t), const Size(100, 100), alpha: t * r.alpha, boost: 1.15);
    }
    for (final m in r.marks) {
      _pulled(m);
    }
  }

  /// The two halves of the cord come together in a ring that hangs a little over the table,
  /// and from it one goes up to the blind: it swells and blurs on its way to the lens. When
  /// they are done with it, it is drawn up after the slats.
  void _hangs(RopeActor r, Offset ring) {
    final up = Curves.easeInCubic.transform(max(r.loose[0], r.loose[1])), at = ring + windowWay * (420 * up), scale = 1 + .5 * up, seen = r.alpha * (1 - up);
    if (seen <= 0) return;
    _shadow('cord_ring', at, 0, scale, const Size(100, 100), .5 + up, seen);
    if (a.has('cord_rise')) {
      final img = a.image('cord_rise'), box = riseSize * scale;
      c.drawImageRect(
        img,
        Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
        (at - Offset(box.width * riseFoot.dx, box.height * riseFoot.dy)) & box,
        Paint()
          ..filterQuality = FilterQuality.medium
          // All of it in one light: the stripes would make it blink as they run under it.
          ..colorFilter = ColorFilter.mode(_daylight(at + windowWay * 300, seen * min(1, r.out * 1.2), _day ? _mul(Rig.sun, Rig.spriteSun * .5 * s.slats) : null), BlendMode.modulate),
      );
    }
    _lit('cord_ring', at, 0, scale, const Size(100, 100), alpha: seen, boost: 1.15);
  }

  /// One half of the rope, from the knot to the hand of [side]: slack makes it
  /// sag, a pull tightens it and runs along it as a shiver.
  void _half(RopeActor r, int side, Offset knot) {
    final gone = r.loose[side], reach = r.out * (1 - gone), band = r.cord ? _thin : _band, grain = band / 64;
    if (r.out <= .01 || gone >= 1 || r.alpha <= 0) return;
    final hand = r.ends[side] + seat(side, tableCenter + Offset(0, 34 * r.jerk[side] + 620 * gone)) - tableCenter;
    // Loose, it is the end at the knot that comes back to the hand.
    final from = gone > 0 ? Offset.lerp(knot, hand, Curves.easeOutCubic.transform(gone) * .8)! : knot, to = gone > 0 ? hand : Offset.lerp(knot, hand, reach)!;
    final span = to - from, len = span.distance;
    if (len < 8) return;
    final n = Offset(-span.dy, span.dx) / len, sag = (26 + 90 * r.slack[side]) * min(1, len / 420) * (gone > 0 ? 1.8 : 1);
    // The one they contend for hangs to one side of the table; what they share is the same S
    // for whoever looks at it.
    final way = side == 0 || r.cord ? 1 : -1, shake = r.jerk[side] * 15;
    final pts = [
      for (var i = 0; i <= _cuts; i++)
        () {
          final t = i / _cuts, w = sin(t * pi);
          return from + span * t + n * (w * sag * way * (1 - .35 * sin(t * 2 * pi)) + w * shake * sin(t * 19 - s.time * 60));
        }(),
    ];

    final shadow = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (final p in pts.skip(1)) {
      shadow.lineTo(p.dx, p.dy);
    }
    c.drawPath(
      shadow.shift(const Offset(5, 11)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band * .56
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(0, 0, 0, .5 * r.alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // The strand is a strip of quads bent along the curve. The far end of its
    // texture meets the frayed tip, so the twist runs through.
    final pos = <Offset>[], uv = <Offset>[], col = <Color>[];
    var run = 0.0;
    final runs = [0.0, for (var i = 1; i < pts.length; i++) run += (pts[i] - pts[i - 1]).distance];
    for (final (i, p) in pts.indexed) {
      final d = pts[min(i + 1, _cuts)] - pts[max(i - 1, 0)], u = Offset(-d.dy, d.dx) / max(d.distance, .001) * band / 2;
      final light = _daylight(p, r.alpha);
      final x = (run - runs[i]) / grain;
      pos
        ..add(p - u)
        ..add(p + u);
      uv
        ..add(Offset(-x, 0))
        ..add(Offset(-x, 64));
      col
        ..add(light)
        ..add(light);
    }
    c.drawVertices(
      ui.Vertices(ui.VertexMode.triangleStrip, pos, textureCoordinates: uv, colors: col),
      BlendMode.modulate,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..shader = ui.ImageShader(a.image('rope_strand'), TileMode.repeated, TileMode.clamp, Matrix4.identity().storage),
    );

    // The hand holds a knot of its own; the other end shows once it has torn.
    const tip = Size(100, 60);
    void frayed(String name, Offset at, Offset inwards) =>
        _lit(name, at, atan2(-inwards.dy, -inwards.dx), 1, tip, pivot: const Offset(.02, .5), alpha: r.alpha, boost: 1.1);
    if (r.cord) {
      final way = (pts[_cuts] - pts[_cuts - 1]).direction - pi / 2 + r.swing[side];
      _shadow('cord_pull', pts.last, way, 1, pullSize, .12, r.alpha, pivot: pullTop);
      return _lit('cord_pull', pts.last, way, 1, pullSize, pivot: pullTop, alpha: r.alpha, boost: 1.1);
    }
    if (gone > 0) frayed('rope_end_a', pts.first, pts[1] - pts[0]);
    frayed('rope_end_b', pts.last, pts[_cuts - 1] - pts[_cuts]);
  }

  /// The light at [p] as a tint for something drawn without a shader, with the [sun] that
  /// falls there.
  Color _daylight(Offset p, double alpha, [Rgb? sun]) {
    final l = _add(_add(_ambient(p), sun ?? _sunned(p)), _mul(_candleAt(p).$2, .8)), hot = _hotAt(p).$2;
    int k(double v) => (255 * pow(v.clamp(0, 1), .45)).round();
    return Color.fromARGB((255 * alpha).round().clamp(0, 255), k(l.$1 + hot.$1 * .5), k(l.$2 + hot.$2 * .5), k(l.$3 + hot.$3 * .5));
  }

  /// A ring where a finger has just landed: bright if it pulled.
  void _pulled(PullMark m) {
    final t = Curves.easeOutCubic.transform(m.age.clamp(0, 1)), fade = 1 - m.age.clamp(0.0, 1.0);
    final color = m.strong ? const Color(0xFFFFC56A) : const Color(0xFF8E8A84);
    c.drawCircle(
      m.pos,
      34 + (m.strong ? 92 : 40) * t,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (m.strong ? 13 : 5) * fade + 1
        ..color = color.withValues(alpha: (m.strong ? .95 : .5) * fade)
        ..blendMode = BlendMode.plus,
    );
  }
}
