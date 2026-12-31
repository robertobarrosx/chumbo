import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter_soloud/flutter_soloud.dart' show SoundHandle;

import '../audio/audio.dart';
import '../audio/haptics.dart';
import '../game/rules.dart';
import '../ui/letters/address.dart';
import 'actors.dart';
import 'layout.dart';
import 'mood.dart';
import 'stage.dart';
import 'sun_cord.dart';
import 'tacks.dart';

part 'scenes_clock.dart';
part 'scenes_duo.dart';
part 'scenes_finale.dart';
part 'scenes_house.dart';
part 'scenes_treat.dart';
part 'scenes_dawn.dart';
part 'scenes_items.dart';
part 'scenes_letter.dart';
part 'scenes_modes.dart';

double _lerp(double a, double b, double v) => a + (b - a) * v;

/// Signed shortest turn from [a] to [b].
double turnDelta(double a, double b) {
  final d = (b - a) % (2 * pi);
  return d > pi ? d - 2 * pi : d;
}

/// Set pieces of the show: motion, light, sound and vibration cut together.
/// Everything here speaks of sides of the table (0 below, 1 above), never of
/// people. Every method completes when the next beat may start.
class Choreography {
  final Stage s;
  final GameAudio audio;
  final Haptics hap;
  Choreography(this.s, this.audio, this.hap);

  int _hulls = 0;

  /// Where the gun goes back to when nobody is aiming.
  double rest = 0;

  /// What the night gives back once there is no lamp in it.
  static const nightFill = .5;
  double get _fill => s.vigil > 0 ? nightFill : 1;

  /// Flames on their way out with the last shot.
  final _torn = <CandleActor>{};

  double _pan(Offset p) => ((p.dx - 500) / 900).clamp(-.6, .6);

  Future<void> _move(Actor a, double t, {Offset? to, double? angle, double? scale, double? lift, double? alpha, Curve curve = Curves.easeInOutCubic, double delay = 0, double arc = 0, Object? tag}) {
    Offset? p0;
    var a0 = 0.0, s0 = 0.0, l0 = 0.0, al0 = 0.0;
    return s.run(t, (v) {
      if (p0 == null) {
        p0 = a.pos;
        (a0, s0, l0, al0) = (a.angle, a.scale, a.lift, a.alpha);
      }
      if (to != null) a.pos = Offset.lerp(p0, to, v)!;
      if (angle != null) a.angle = _lerp(a0, angle, v);
      final up = sin(v * pi) * arc;
      if (scale != null || arc > 0) a.scale = _lerp(s0, scale ?? s0, v) * (1 + up * .35);
      if (lift != null || arc > 0) a.lift = _lerp(l0, lift ?? l0, v) + up;
      if (alpha != null) a.alpha = _lerp(al0, alpha, v);
    }, curve: curve, delay: delay, tag: tag);
  }

  Offset _rot(Offset o, double a) => Offset(o.dx * cos(a) - o.dy * sin(a), o.dx * sin(a) + o.dy * cos(a));

  // ------------------------------------------------------------- light

  static const _lamp = 'lamp';

  /// What a shot does to the clock, and to the eyes.
  static const _hung = 'hung';

  Future<void> lampOff({double t = .06}) {
    s.stop(_lamp);
    final from = s.lamp;
    return s.run(t, (v) => s.lamp = _lerp(from, min(.02, s.lampBase), v), tag: _lamp);
  }

  /// A tired filament catching again.
  Future<void> lampOn({double t = .7}) {
    s.stop(_lamp);
    return s.run(t, (v) {
      final k = v < .12 ? 1.25 * v / .12 : (v < .3 ? .15 : (v < .42 ? .95 : (v < .55 ? .35 : _lerp(.7, 1, (v - .55) / .45))));
      s.lamp = k * s.lampBase;
    }, tag: _lamp);
  }

  /// Eases to the present [Stage.lampBase] without any flicker.
  Future<void> lampTo({double t = .5, double k = 1}) {
    s.stop(_lamp);
    final from = s.lamp;
    return s.run(t, (v) => s.lamp = _lerp(from, s.lampBase * k, v), tag: _lamp);
  }

  /// Nobody plays here yet. The table shows itself whole, in more light than it will
  /// ever have again: there is a place for a thumb on each side of it.
  void waitsForThumbs() {
    s.stop(_lamp);
    _showsItself();
  }

  void _showsItself({double after = 0}) {
    double? l, f;
    s.run(1.2, (v) {
      s
        ..lamp = _lerp(l ??= s.lamp, 1.5 * s.lampBase, v)
        ..fill = _lerp(f ??= s.fill, 1.8, v);
    }, curve: Curves.easeInOutCubic, delay: after, tag: _lamp);
  }

  /// Now it is between two people. Whatever light there was dies down as the first
  /// flames take over from it: a candle has to be lit in the dark.
  Future<void> lightCandles(int count, {double seconds = 1.2}) async {
    final l = s.lamp, f = s.fill;
    s
      ..stop(_lamp)
      ..run(min(.4, seconds * .5), (v) => s.lamp = _lerp(l, min(l, .2 * s.lampBase), v), tag: _lamp)
      ..run(seconds, (v) => s.fill = _lerp(f, _fill, v))
      ..setCandles(count);
    final step = seconds / (count + 1);
    for (var i = 0; i < count; i++) {
      for (var p = 0; p < 2; p++) {
        s.light(s.candles[p][i]);
      }
      audio.play('candle_lit', vol: .55, pan: 0, jitter: .12);
      hap.tap();
      await s.wait(step);
    }
    await s.wait(step);
  }

  Future<void> loseCandles(int p, int n, {bool byBreath = false}) async {
    for (var i = 0; i < n; i++) {
      final c = s.lastLit(p);
      if (c == null) return;
      audio.play('candle_out', vol: byBreath ? .6 : .9, pan: _pan(c.base), jitter: .06);
      hap.snuff();
      s.snuff(c);
      await s.wait(.30);
    }
  }

  Future<void> gainCandles(int p, int n) async {
    for (var i = 0; i < n; i++) {
      final c = s.firstOut(p);
      if (c == null) return;
      audio.play('candle_lit', vol: .9, pan: _pan(c.base));
      hap.tap();
      s.light(c);
      await s.wait(.34);
    }
  }

  /// The light crosses the table to [side].
  void shade(int side, {double depth = .34}) {
    final a0 = s.dark[0], a1 = s.dark[1];
    final t0 = side == 0 ? 0.0 : depth, t1 = side == 1 ? 0.0 : depth;
    s.stop('shade');
    s.run(.3, (v) {
      s.dark[0] = a0 + (t0 - a0) * v;
      s.dark[1] = a1 + (t1 - a1) * v;
    }, tag: 'shade');
  }

  // ------------------------------------------------------------- load

  Future<void> _gunAside() async {
    final side = cos(s.gun.angle) < 0 ? 1 : -1;
    audio.play('gun_lift', vol: .6);
    _move(s.gun, .42, to: Offset(500 + side * 442.0, 1111), angle: s.gun.angle + pi / 2, scale: .84, lift: .25, tag: _aim);
    await s.wait(.24);
  }

  void _land(ShellActor sh, double t, Offset to, double scale) {
    _move(sh, t, to: to, scale: scale, alpha: 1, lift: .001, curve: Curves.easeInCubic).then((_) {
      audio.play('shells_reveal', vol: .8, pan: _pan(sh.pos), jitter: .07);
      hap.tap();
      s.trauma = max(s.trauma, .15);
    });
  }

  /// Lines the shells up for both to count.
  Future<void> showShells(List<Shell> shown) async {
    sweepHulls();
    await _gunAside();
    final n = shown.length;
    for (final (i, k) in shown.indexed) {
      final sh = ShellActor(k, shownShellPos(i, n) - const Offset(0, 40), angle: -pi / 2, scale: 1.9, alpha: 0, lift: 1.4);
      s.shells.add(sh);
      _land(sh, .2, shownShellPos(i, n), 1.12);
      await s.wait(.085);
    }
    await s.wait(.16);
  }

  /// The lamp dies and the shells go in unseen: only the clicks remain.
  Future<void> loadInTheDark(int side, {bool shuffled = true}) async {
    audio.play('click_empty', vol: .25, rate: .6);
    await lampOff();
    final f = s.fill;
    s.fill = .35;
    await s.wait(.14);
    final g = s.gun;
    rest = restAngle(side);
    _move(g, .34, to: tableCenter, angle: g.angle + turnDelta(g.angle, rest), scale: 1.05, lift: .5, tag: _aim);
    await s.wait(.24);
    final order = s.shells.where((e) => !e.spent).toList();
    if (shuffled) order.shuffle(s.rng);
    for (final sh in order) {
      final port = g.pos + _rot(const Offset(-10, 34), g.angle);
      _move(sh, .17, to: port, angle: g.angle, scale: .72, lift: .6, curve: Curves.easeInCubic).then((_) {
        s.shells.remove(sh);
        audio.play('shell_insert', vol: .9, jitter: .06);
        hap.insert();
        g.recoil = -.04;
      });
      await s.wait(.14);
    }
    await s.wait(.16);
    await rack();
    _move(g, .16, scale: 1, lift: 0, to: tableCenter, tag: _aim).then((_) {
      audio.play('gun_down', vol: .7);
      hap.clunk();
    });
    s.fill = f;
    lampOn(t: .6);
    await s.wait(.24);
  }

  void sweepHulls() {
    for (final sh in s.shells.where((e) => e.spent).toList()) {
      final out = sh.pos.dx < 500 ? const Offset(-330, 0) : const Offset(330, 0);
      _move(sh, .4, to: sh.pos + out, angle: sh.angle + 5, curve: Curves.easeInCubic, delay: s.rng.nextDouble() * .12).then((_) => s.shells.remove(sh));
    }
    _hulls = 0;
  }

  /// Hands out items by side: pairs of slot and item.
  Future<void> dealItems(List<List<Dealt>> dealt) async {
    final most = max(dealt[0].length, dealt[1].length);
    if (most == 0) return;
    for (var i = 0; i < most; i++) {
      for (var p = 0; p < 2; p++) {
        if (i >= dealt[p].length) continue;
        final (slot, item) = dealt[p][i];
        final to = slotPos(p, slot);
        final it = ItemActor(item, to + seat(p, const Offset(500, 1000)) - tableCenter, angle: seatAngle(p) + (s.rng.nextDouble() - .5) * .9, scale: 1.7, alpha: 0, lift: 1.3);
        s.items[p][slot] = it;
        _move(it, .26, to: to, angle: seatAngle(p), scale: 1, alpha: 1, lift: 0, curve: Curves.easeInCubic).then((_) {
          audio.play('item_deal', vol: .8, pan: _pan(to), jitter: .1);
          hap.tap();
          s.trauma = max(s.trauma, .12);
          s.puff(to, size: 210, life: .9, density: .20);
        });
        await s.wait(.07);
      }
    }
    await s.wait(.26);
  }

  // ------------------------------------------------------------- the gun

  /// Spins the roulette until the gun lies ready for [side].
  Future<void> spinTo(int side) async {
    final g = s.gun;
    rest = restAngle(side);
    final d = turnDelta(g.angle, rest).abs();
    if (d < .05) return;
    audio.play('spin_ring', vol: .8, jitter: .02);
    hap.ratchet();
    await _move(g, .5, angle: g.angle + d, curve: Curves.easeInOutQuart, tag: _aim);
    g.angle = rest;
    s.trauma = max(s.trauma, .16);
  }

  SoundHandle? _riser;
  static const _aim = 'aim';

  /// Swings the barrel to [target] and closes the ring for [seconds].
  /// Completes only if [releaseAim] is not called first.
  Future<void> holdAim(int target, double seconds, {bool fate = false}) async {
    final g = s.gun, a0 = g.angle, d = turnDelta(a0, _aimAt(target)), l0 = g.lift, sc0 = g.scale, am0 = g.aim;
    s.stop(_aim);
    s.stop(_lamp);
    if (d.abs() > .1) audio.play('aim_swing', vol: .8);
    audio.stop(_riser, fade: .05);
    final low = fate ? _low : 1.0;
    _riser = audio.play('tension_riser', vol: .9 * low, rate: 1.4 / max(seconds, .3), jitter: 0);
    audio.hush(true);
    s.run(.32, (v) {
      g.angle = a0 + d * v;
      g.aim = max(am0, v);
      g.lift = _lerp(l0, 1, v);
      g.scale = _lerp(sc0, 1.12, v);
    }, curve: Curves.easeOutCubic, tag: _aim);
    vestGuards(target);
    s.fuseAngle = _aimAt(target);
    s.zoomTo = 1.05;
    s.panTo = s.dir(s.fuseAngle) * 34;
    final l0lamp = s.lamp;
    var beats = 0;
    await s.run(seconds, (v) {
      s.fuse = v;
      s.focus = v;
      s.lamp = l0lamp * (1 - .55 * v);
      for (final side in s.candles) {
        for (final c in side) {
          c.wind += (sin(s.time * 40 + c.index) * .02 * v);
        }
      }
      if (v > .12 + beats * .34 && beats < 3) {
        // It has to leave room above it: the shot cannot get any louder.
        audio.play('heartbeat', vol: (.42 + .09 * beats) * low, rate: 1 + beats * .08, jitter: 0);
        hap.heartbeat(beats / 2);
        beats++;
      }
      if (v > .02 && s.rng.nextDouble() < .5) {
        final a = s.fuseAngle + (1 - v) * pi * (s.rng.nextBool() ? 1 : -1);
        s.sparks(tableCenter + s.dir(a) * s.cordRadius, a, 1, spread: 2.5, speed: 260);
      }
    }, tag: _aim);
  }

  /// The finger left: back to [rest] at once, at no cost.
  Future<void> releaseAim() async {
    s.stop(_aim);
    audio.stop(_riser, fade: .12);
    audio.hush(false);
    hap.stop();
    final g = s.gun, a0 = g.angle, d = turnDelta(a0, rest), am = g.aim, f0 = s.fuse, fo = s.focus, sc = g.scale, li = g.lift;
    s.zoomTo = 1;
    s.panTo = Offset.zero;
    lampTo(t: .3);
    vestGuards(null);
    await s.run(.25, (v) {
      g.angle = a0 + d * v;
      g.aim = am * (1 - v);
      g.scale = _lerp(sc, 1, v);
      g.lift = _lerp(li, 0, v);
      s.fuse = f0 * (1 - v);
      s.focus = fo * (1 - v);
    }, curve: Curves.easeOutCubic, tag: _aim);
  }

  /// Nobody touched it: the gun turns on [target] by itself, too fast.
  Future<void> whip(int target, {bool fate = false}) async {
    final g = s.gun, a0 = g.angle, l0 = s.lamp;
    var d = turnDelta(a0, aimAngle(target));
    if (d.abs() < .4) d += d < 0 ? -2 * pi : 2 * pi;
    s.stop(_aim);
    s.stop(_lamp);
    audio.play('whip', vol: fate ? _low : 1);
    audio.hush(true);
    hap.alarm();
    vestGuards(target, t: .2);
    s
      ..trauma = .55
      ..zoomTo = 1.08
      ..panTo = s.dir(aimAngle(target)) * 40;
    await s.run(.2, (v) {
      g.angle = a0 + d * v;
      g.aim = max(g.aim, v);
      g.lift = max(g.lift, v);
      g.scale = max(g.scale, 1 + .12 * v);
      s.focus = v;
      s.lamp = l0 * (1 - .6 * v);
    }, curve: Curves.easeOutQuart, tag: _aim);
    s.fuse = 1;
    s.fuseAngle = aimAngle(target);
    // All that weight does not stop where it is told to.
    s.run(.28, (v) => g.angle = aimAngle(target) + d.sign * .075 * sin(v * pi) * (1 - v), tag: _aim);
    await s.wait(.32);
  }

  /// The held breath between the trigger and the answer, long enough for the tail of
  /// the last sound to be gone. When a live shell would end the match, whatever it
  /// is, it is a longer one, with the flames down and nothing at all to be heard.
  Future<void> _breath([bool fate = false]) async {
    audio.stop(_riser, fade: .03);
    audio.brace();
    s.fuse = 1;
    if (!fate) return s.wait(.16 + s.rng.nextDouble() * .34);
    audio.still(true, within: .06);
    s.run(.35, (v) => s.cower = .75 * v, tag: _hush);
    await s.wait(.55 + s.rng.nextDouble() * .5);
  }

  static const _hush = 'hush';

  /// How much of a sound is left on the way to a shot that may end the match. No
  /// gun can be louder than all the others: this one comes out of less.
  static const _low = .55;

  void _breathe() {
    if (s.cower == 0) return;
    s.stop(_hush);
    audio.still(false, within: 1.6);
    final c = s.cower;
    s.run(.4, (v) => s.cower = c * (1 - v), tag: _hush);
  }

  /// [keepCut]: the barrel stays sawn after this shot. [vest]: one of those takes
  /// it in the place of the candles. [fate]: it may end the match, and [last]: it
  /// does.
  Future<void> fireLive(int target, {required bool heavy, required int damage, required bool killed, bool keepCut = false, bool breath = true, bool vest = false, bool fate = false, bool last = false}) async {
    if (breath) await _breath(fate);
    s.stop(_hush);
    if (last) return fireLast(target, damage: damage);
    final g = s.gun, aim = aimAngle(target);
    s.stop(_lamp);
    s.stop('shade');
    audio.play(heavy ? 'shot_sawed' : 'shot', jitter: .015);
    audio.deafen();
    hap.blast(heavy: heavy);
    s
      ..fuse = 0
      ..focus = 0
      ..lamp = 0
      ..fill = .25
      ..zoom = 1.13
      ..zoomTo = 1;
    s.fire(angle: aim, heavy: heavy);
    s.impact(target, heavy: heavy, vest: vest ? s.vests[target]?.pos : null);
    if (vest) _vestStruck(target);
    if (!vest) s.blood[target] = 1;
    // Who wears a vest keeps their eyes open, and there is something to see.
    final dark = s.dark[target] = vest ? .12 : .55;
    s.sway = 1;
    s.timeScale = .16;
    // The world hangs for a moment, then catches up.
    s.run(.075, (_) {}).then((_) => s.run(.5, (v) => s.timeScale = _lerp(.16, 1, v), tag: _hung));
    if (!vest) s.run(killed ? 4.2 : 2.6, (v) => s.blood[target] = 1 - v, curve: Curves.easeInCubic);
    if (!killed) s.run(2.4, (v) => s.dark[target] = dark * (1 - v), delay: .7, tag: 'shade');
    s.run(3, (v) => s.sway = 1 - v);
    s.panTo = Offset.zero;
    await s.wait(.30);
    await (vest ? vestHolds(target) : loseCandles(target, damage));
    if (killed) return;
    s.fill = _fill;
    lampOn(t: 1);
    audio.hush(false);
    _breathe();
    await s.wait(.5);
    if (g.sawed && !keepCut) mend();
  }

  /// [snap]: the short version, for many triggers in a row.
  Future<void> fireBlank(int target, {bool keepCut = false, bool snap = false, double pitch = 1, bool vest = false, bool fate = false}) async {
    await _breath(fate);
    audio.play('click_empty', vol: 1.1, jitter: .02, rate: pitch);
    hap.dryClick();
    final f = s.focus;
    s
      ..fuse = 0
      ..trauma = .22
      ..zoomTo = 1
      ..panTo = Offset.zero;
    s.gun.recoil = .10;
    lampTo(t: .5);
    s.run(.4, (v) => s.focus = f * (1 - v));
    audio.hush(false);
    _breathe();
    // Not in the dark: the corner it stands in gets its light back first.
    if (vest) s.wait(.3).then((_) => vestFalls(target));
    await s.wait(snap ? .3 : .55);
    if (s.gun.sawed && !keepCut) mend();
  }

  /// The barrel is whole again: this table does not let things stay broken.
  void mend() {
    final g = s.gun;
    s.embers(s.muzzlePos, 26, 60);
    g.sawed = false;
    g.heat = 1.4;
  }

  /// Brings the gun back to [rest], works the pump and throws the spent hull.
  Future<void> eject(Shell kind, {Offset? to}) async {
    final g = s.gun, am = g.aim, a0 = g.angle, d = turnDelta(a0, rest), sc = g.scale, li = g.lift;
    if (am > 0) {
      await s.run(.26, (v) {
        g.aim = am * (1 - v);
        g.angle = a0 + d * v;
        g.scale = _lerp(sc, 1.06, v);
        g.lift = _lerp(li, .4, v);
      }, curve: Curves.easeInOutCubic, tag: _aim);
    }
    await rack(throwing: kind, to: to);
    _move(g, .16, scale: 1, lift: 0, curve: Curves.easeInCubic, tag: _aim).then((_) => audio.play('gun_down', vol: .5));
    await s.wait(.12);
  }

  Future<void> rack({Shell? throwing, Offset? to}) async {
    final g = s.gun;
    audio.play('rack_back', jitter: .02);
    hap.rack();
    await s.run(.09, (v) => g.pump = v, curve: Curves.easeOut);
    if (throwing != null) throwHull(throwing, to: to);
    await s.wait(.08);
    audio.play('rack_fwd', jitter: .02);
    await s.run(.08, (v) => g.pump = 1 - v, curve: Curves.easeIn);
    s.trauma = max(s.trauma, .2);
  }

  void throwHull(Shell kind, {Offset? to}) {
    final g = s.gun, from = g.pos + _rot(const Offset(-25, -26), g.angle), at = to ?? hullRest(_hulls++, s.rng);
    final sh = ShellActor(kind, from, spent: true, lift: .8, scale: .9, tumble: 0);
    s.shells.add(sh);
    final turns = 2.0 + s.rng.nextInt(2), end = to == null ? s.rng.nextDouble() * 2 * pi : 2 * pi;
    s.run(.48, (v) {
      sh.pos = Offset.lerp(from, at, Curves.easeOut.transform(v))!;
      sh.scale = .9 + sin(v * pi) * .75 - .08 * v;
      sh.lift = .05 + sin(v * pi) * 1.2;
      sh.tumble = v * turns;
      sh.angle = end * v;
    }).then((_) {
      audio.play('shell_drop', vol: .8, pan: _pan(at), jitter: .08);
      hap.tap();
      sh
        ..tumble = null
        ..scale = .82;
      _move(sh, .26, to: at + Offset(s.rng.nextDouble() * 18 - 9, s.rng.nextDouble() * 14 - 7), angle: end + (to == null ? 1.1 : 0), lift: 0, curve: Curves.easeOut);
    });
  }

  // ------------------------------------------------------------- the capsule

  /// Puts the trophy where it already was when people sat down.
  void setCapsule(int? side, int notches) {
    s.notches = notches;
    s.capsule = side == null ? null : ShellActor(Shell.live, capsulePos(side), angle: seatAngle(side) - pi / 2, scale: .74, spent: true);
  }

  /// The last shell of the match goes to the winner. If it was the rival's, it
  /// crosses the table and its notches are gone; if not, it gets one more.
  Future<void> award(int side, int notches) async {
    final to = capsulePos(side), turn = seatAngle(side) - pi / 2;
    var k = s.capsule;
    final kept = k != null && (k.pos - to).distance < 60;
    if (kept) {
      await _move(k, .22, scale: 1.05, lift: .7, curve: Curves.easeOut);
      audio.play('use_saw', vol: .35, rate: 1.9);
      s.sparks(k.pos, turn, 14, spread: 2, speed: 260);
      hap.tick();
      s.notches = notches;
      await s.wait(.18);
      await _move(k, .2, scale: .74, lift: 0, curve: Curves.easeInCubic);
    } else {
      if (k == null) {
        k = s.capsule = ShellActor(Shell.live, tableCenter, spent: true, scale: .4, alpha: 0, lift: 1);
        await _move(k, .2, scale: 1.7, alpha: 1);
      }
      s.notches = notches;
      audio.play('capsule', pan: _pan(to));
      final spin = turn + (side == 0 ? 2 : -2) * pi;
      await _move(k, .62, to: to, angle: spin, scale: .74, lift: 0, arc: .8, curve: Curves.easeInOutCubic);
      k.angle = turn;
    }
    hap.clunk();
    s.trauma = max(s.trauma, .18);
  }

  // ------------------------------------------------------------- endings

  Future<void> roundOver(int winner, {bool last = false}) async {
    final loser = 1 - winner, l = s.lamp, f = s.fill, alone = s.vigil > 0;
    s.stop('shade');
    s.stop(_lamp);
    s.cordOn = 0;
    s.run(1.3, (v) {
      s.lamp = _lerp(l, alone ? .03 : .30, v);
      s.dark[loser] = max(s.dark[loser], (last ? .86 : .8) * v);
      s.dark[winner] = 0;
      s.fill = _lerp(f, .5, v);
    }, tag: 'shade');
    for (final c in s.candles[winner].where((c) => c.power > 0)) {
      s.run(1.4, (v) => c.power = 1 + sin(v * pi) * .55);
    }
    await s.wait(last ? .5 : .9);
    audio.play(alone ? 'match_last' : (last ? 'match_win' : 'round_win'), vol: .8, jitter: 0);
    hap.win();
  }

  /// Whoever waits raps on the leather at [at]: everything loose on the table
  /// jumps, and the flames of [felt], who is deciding, cower.
  void rap(Offset at, int felt) {
    audio.play('knock', vol: 1.15, pan: _pan(at), jitter: .06);
    // A bottle of tablets has something to say as well.
    if (s.items.any((side) => side.any((it) => it?.item == Item.aspirin))) audio.play('pill_rattle', vol: .5);
    hap.clunk();
    s.trauma = max(s.trauma, .36);
    s.knock(at, 1);
    s.gust(at, 1.2);
    for (final c in s.candles[felt]) {
      c.flinch = 1;
    }
    s.kickLamp((at - tableCenter) * 1.6);
    s.puff(at, size: 210, life: .8, density: .22);
    s.embers(at, 6, 40);
  }

  /// Everything that was played is taken away before the bill comes, and the
  /// side of [winner] is made whole: no cracks, all of its candles.
  Future<void> sweep(int winner) async {
    final gone = <Actor>[
      for (final side in s.items) ...side.nonNulls,
      for (final side in s.slips) ...side,
      for (final side in s.files) ...side,
      ...s.shells,
      ...s.vests.nonNulls,
    ];
    for (final (i, a) in gone.indexed) {
      _move(a, .34, to: a.pos + Offset(a.pos.dx < 500 ? -520 : 520, 0), alpha: 0, curve: Curves.easeInCubic, delay: i * .014);
    }
    if (gone.isNotEmpty) audio.play('cloth', vol: .6, rate: 1.2);
    final scars = [for (final d in s.decals) if (!d.sprite.startsWith('decal_hole') && (d.pos.dy > tableCenter.dy) == (winner == 0)) (d, d.alpha)];
    for (final (d, _) in scars) {
      s.stop(d);
    }
    s.run(.7, (v) {
      for (final (d, a) in scars) {
        d.alpha = a * (1 - v);
      }
    });
    final c0 = s.cuffs.toList();
    s.run(.3, (v) => [for (final p in [0, 1]) s.cuffs[p] = c0[p] * (1 - v)]);
    for (final c in s.candles[winner].where((c) => c.power <= .5)) {
      audio.play('candle_lit', vol: .55, pan: _pan(c.base), jitter: .12);
      s.light(c);
      await s.wait(.12);
    }
    await s.wait(.5);
    for (final side in s.items) {
      side.fillRange(0, side.length, null);
    }
    for (final list in [s.slips[0], s.slips[1], s.files[0], s.files[1], s.shells]) {
      list.clear();
    }
    s
      ..props.removeWhere(s.vests.contains)
      ..vests.fillRange(0, 2, null);
  }

  /// The lamp leans over whoever won. The other side keeps enough light to read
  /// by, once the eyes get used to it. When the house has paid there is no [loser], and
  /// it hangs over both.
  void afterglow(int? loser) {
    final d = s.dark.toList(), l = s.lamp, f = s.fill, tall = s.vigil, to = loser == null ? 1.0 : .8;
    s
      ..stop('shade')
      ..stop(_lamp);
    s.run(1.2, (v) {
      for (final side in const [0, 1]) {
        s.dark[side] = _lerp(d[side], side == loser ? .58 : 0, v);
      }
      s.lamp = _lerp(l, to, v);
      s.fill = _lerp(f, to, v);
      s.vigil = tall * (1 - v);
    }, tag: 'shade');
    for (final side in const [0, 1]) {
      if (side != loser) s.embers(seat(side, const Offset(500, 1900)), 60, 420);
    }
  }

  /// Clears the table behind a short darkness. While there is sun on it, somebody has to
  /// shut the blind for that.
  Future<void> resetTable({bool keepScars = true}) async {
    if (s.dawn > 0) {
      s.stop(Stage.daybreak);
      final open = s.slats;
      audio.play('dawn_shut', jitter: 0);
      hap.tick();
      await s.run(.5, (v) => s.slats = open * (1 - v), curve: Curves.easeInQuad);
    }
    await s.run(.35, (v) => s.black = v);
    s.stop('shade');
    s.stop(_lamp);
    s.stop(_aim);
    s.clearTable();
    s.decals.removeWhere((d) => !keepScars || !d.sprite.startsWith('decal_hole'));
    s.dark[0] = s.dark[1] = s.blood[0] = s.blood[1] = 0;
    s
      ..lamp = .02
      ..fill = .5
      ..timeScale = 1
      ..gun.angle = 0;
    _hulls = 0;
    s.run(.5, (v) => s.black = 1 - v, tag: Stage.curtain);
  }
}
