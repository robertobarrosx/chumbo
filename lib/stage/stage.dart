import 'dart:async';
import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import '../game/rules.dart';
import 'actors.dart';
import 'assets.dart';
import 'cups.dart';
import 'layout.dart';
import 'mood.dart';

export 'cups.dart';

class _Tween {
  final double seconds, delay;
  void Function(double) apply;
  final Curve curve;
  Object? tag;
  final done = Completer<void>();
  double t = 0;
  _Tween(this.seconds, this.delay, this.apply, this.curve, this.tag);
}

/// Visual state of the table and everything that moves on it. Knows nothing
/// about turns or rules: the director tells it what to show.
class Stage extends ChangeNotifier {
  final GameAssets assets;
  final Random rng;
  Stage(this.assets, {Random? rng}) : rng = rng ?? Random() {
    for (var i = 0; i < 34; i++) {
      particles.add(_mote(anywhere: true));
    }
  }

  double time = 0;

  /// Slow motion factor for tweens, particles and effects.
  double timeScale = 1;
  bool paused = false;
  bool calmFlashes = false;

  /// Colour of the lamp and of the night around it.
  Mood mood = Mood.classic;

  /// On a phone that cannot keep up: no film grain, no lens effects.
  bool lite = false;

  /// How much of the day comes in through the blinds, 0..1: for who plays where
  /// there is more light than in a bar at night.
  double daylight = 0;

  /// Camera shake wanted by the players, 0 or 1.
  double shakeGain = 1;

  final gun = GunActor(tableCenter);
  final items = [List<ItemActor?>.filled(Match.slots, null), List<ItemActor?>.filled(Match.slots, null)];
  final candles = [<CandleActor>[], <CandleActor>[]];
  final shells = <ShellActor>[];

  /// The spent shell kept by whoever won the last match of this pair, and the
  /// notches of their streak. Null while nobody has one.
  ShellActor? capsule;
  int notches = 0;

  /// `bluff`: shells of past exchanges on the tray of whoever loaded them.
  final files = [<ShellActor>[], <ShellActor>[]];

  /// `wager`: one slip per shell of the load, face down until its turn comes.
  final slips = [<SlipActor>[], <SlipActor>[]];
  ItemActor? held;

  /// The contests of the items for two: matches being counted, the rope of a
  /// tug, and how far the black cloth has fallen over each side.
  final sticks = <StickActor>[];
  RopeActor? rope;
  WatchActor? watch;
  final cloth = [0.0, 0.0];

  /// What does not belong to a turn: letters, vests, cups.
  final props = <PropActor>[];
  SealActor? seal;

  /// `house`: the row of flames that burns against both people.
  final cups = <CupActor>[];

  /// The one of the [props] that stands before the candles of each side.
  final vests = <PropActor?>[null, null];

  /// The sawn-off end of the barrel, falling away.
  Actor? barrel;

  /// How far the manacles have closed over each tray.
  final cuffs = [0.0, 0.0];
  final decals = <Decal>[];
  final puffs = <Puff>[];
  final blasts = <Blast>[];
  final particles = <Particle>[];

  // Lights, 1 = normal.
  double lamp = 1, fill = 1, muzzle = 0, red = 0;

  /// How much of the day has come in through the blinds, 0..1. It is still night
  /// everywhere but at the end of a cellar: `DawnScenes`.
  double dawn = 0;

  /// [dawn] for as long as the morning is only drawn to have been drawn, in the dark before
  /// it. There is nothing to be seen of it yet, and the sun gives no light.
  static const unseen = .0001;

  /// What gets through every gap of the blind: all there is, from the moment people see it.
  double get sunlight => dawn > unseen ? 1 : 0;

  /// The blind it comes through: how far its slats have turned, 0..1, and how high over
  /// the roofs the sun behind it stands, in degrees. That one waits for nobody.
  double slats = 0, sun = sunrise;

  /// Somebody else is up already: how far across that window a bird is, 0..1. Mostly there
  /// is none.
  double bird = 0;
  static const sunrise = 19.0, noon = 26.0;

  /// The tag of everything that brings the day in.
  static const daybreak = 'dawn';

  /// What brings the table out of the [black]: one at a time, or it blinks.
  static const curtain = 'curtain';

  /// How much of the sun gets to [p], [z] pixels over the table: `sun.glsl`, for what has
  /// no shader to ask it.
  double sunAt(Offset p, [double z = 0]) {
    if (sunlight <= 0) return 0;
    double edge(double at, double soft, double d) {
      final k = ((d - at + soft) / (2 * soft)).clamp(0.0, 1.0);
      return k * k * (3 - 2 * k);
    }

    final x = (p.dx - tableCenter.dx) / 100, y = (p.dy - tableCenter.dy) / 100, v = 15.4 + x * .57358 + y * .81915, u = x * .81915 - y * .57358 - v * .64941;
    final rise = tan(sun * pi / 180) / .83867, h = (z / 100 + v * rise - .35) / .8, thin = .56 + (.5 * (.74 * rise + .05) / .8 - .56) * slats;
    return edge(thin, .0082 * v, (h - h.roundToDouble()).abs()) * edge(.15, .0055 * v, (((u + 34.75) % 6.5 - 3.25).abs() - .26).abs());
  }

  /// What the lamp comes back to: lower in the small hours, out in a blackout.
  double lampBase = 1;
  double _buzz = 1;
  Offset lampSwing = Offset.zero, _lampVel = Offset.zero;
  final dark = [0.0, 0.0];
  Offset spot = tableCenter;
  double spotPower = 0;
  Color spotColor = const Color(0xFFFFB060);

  /// The side whose things are up for grabs: they stir under a light of their own.
  int? offered;

  /// The first thing anybody ever got: it breathes until a finger has been on it, or for
  /// a while.
  ItemActor? get fresh => _fresh;
  set fresh(ItemActor? it) {
    _fresh?.glow = 0;
    _fresh = it;
    _freshAt = time;
  }

  static const _freshFor = 16.0;
  ItemActor? _fresh;
  double _freshAt = 0;

  // Ring: the hot edge of a hold, and the cord that times a decision.
  double fuse = 0, fuseAngle = 0, ringIdle = 0;
  double cord = 0, cordOn = 0, cordAngle = 0, alarm = 0;

  /// How low every flame crouches, 0..1: the room is as good as dark.
  double cower = 0;

  /// How far the last flame of each side has stood up to do the work of the
  /// lamp, 0..1.
  double vigil = 0;

  /// Where the light of the last shot comes from: for as long as it lasts,
  /// everything that stands on the table throws its shadow away from there.
  Offset? castFrom;

  /// What the plate screwed to the ring says, once the bar has owners.
  String? plate;

  /// The stairs to the cellar in the middle of the ring: how far the leather over
  /// them has opened, 0..1, how strong the flame that stays on each step burns, and
  /// the one that goes down, [wellFire], with the place where it is, [wellAt], in
  /// steps. Between two of them it is in the air. Nothing is there while [well] is 0.
  double well = 0, wellAt = 0, wellFire = 0;
  final wellFlames = List.filled(8, 0.0);

  /// What colour all that fire is, and the bar with it: 0 the blue of the house, 1 gold.
  double gold = 0;

  /// All the light there is on step [i]: the flame that goes down takes its own
  /// along from one step to the next.
  double wellLight(int i) => wellFlames[i] + wellFire * max(0, 1 - (i - wellAt).abs());

  /// What of it comes up over the edge and licks the brass from below, 0..1: the
  /// deeper the flame, the less.
  double get wellGlow {
    if (well <= 0) return 0;
    var up = wellFire * (1 - .085 * wellAt);
    for (final (i, k) in wellFlames.indexed) {
      up += .35 * k * (1 - .085 * i);
    }
    return min(1, well * 1.5) * min(1, up);
  }

  /// Tacks in the stock of the gun. The last one may still be on its way there,
  /// [tackUp], or hot from the hammer, [tackHot].
  int tacks = 0;
  double tackUp = 0, tackHot = 0;

  /// Where the cord burns and the hot edge closes: along the middle of the ring,
  /// or round the outside of it once there are names to read there.
  double get cordRadius => plate == null ? ringRadius : 449;

  /// How much a hand makes the candles of each side shiver, 0..1.
  final shiver = [0.0, 0.0];
  Color ringTint = const Color(0xFFFFA04A);

  // Lens.
  final blood = [0.0, 0.0];
  double white = 0, black = 0, focus = 0, shock = 0, sway = 0, grey = 0;

  /// How much longer the middle of the table stays [white] than its edges, 0..1. A shot is
  /// over everywhere at once; what bursts over the table goes back to where it came from.
  double heart = 0;

  /// How much of the brass and the paper is gone in a flash: for that moment there is nothing
  /// but light.
  double get burnt => max((gun.flash - .3) / .45, heart > 0 ? (white - .35) / .75 : 0).clamp(0, 1).toDouble();
  Offset shockCenter = const Offset(.5, .5);

  // Camera.
  double trauma = 0, zoom = 1, zoomTo = 1;
  Offset pan = Offset.zero, panTo = Offset.zero;

  // A knock on the table: a wave that runs out from where the knuckles fell.
  Offset knockAt = tableCenter;
  double _knockedAt = -9, knockForce = 0;
  double get knockAge => time - _knockedAt;

  void knock(Offset at, double force) {
    knockAt = at;
    knockForce = force;
    _knockedAt = time;
  }

  /// How high something loose at [p] jumps as the wave goes by, 0..1.
  double hop(Offset p) {
    final d = (p - knockAt).distance, t = (knockAge - d / 2600) / .19;
    return t <= 0 || t >= 1 ? 0 : sin(t * pi) * knockForce / (1 + d / 900);
  }

  double get lampNow => lamp * _buzz;

  /// How well lit the edge of the table is on [side], 0..1: the brass and the
  /// paper of the interface follow it.
  double edgeLight(int side) {
    final candles = min(1.0, litCount(side) * (1 + 1.8 * vigil) / 3.2);
    // When the night of the house ends there is not even a night to see by.
    final night = 1 - gold * (1 - max(fill, dawn)).clamp(0, 1);
    final l = (.30 * night + .34 * min(1, lamp) + .36 * candles * (1 - focus * .35) + muzzle * .5 + red * .2) * (1 - dark[side] * .62);
    return ((l + (1 - l) * max(dayShare * daylight, dawn)) * (1 - black)).clamp(.16 * night, 1.0);
  }

  /// How much of what the night takes from an edge the day gives back, at most: the
  /// table around it goes by the same number.
  static const dayShare = .55;
  int litCount(int p) => candles[p].where((c) => c.power > .5).length;

  // ------------------------------------------------------------- time

  final _tweens = <_Tween>[];

  /// Animates [apply] from 0 to 1. Completes on the stage clock, so everything
  /// waiting on it freezes with the pause menu and dies with the stage.
  Future<void> run(double seconds, void Function(double v) apply, {Curve curve = Curves.linear, double delay = 0, Object? tag}) {
    final tw = _Tween(max(seconds, .0001), delay, apply, curve, tag);
    _tweens.add(tw);
    if (delay == 0) apply(curve.transform(0));
    return tw.done.future;
  }

  Future<void> wait(double seconds) => run(seconds, (_) {});

  @override
  void dispose() {
    assets
      ..dropWell(this)
      ..dropDay(this);
    super.dispose();
  }

  /// From here on the tweens with [tag] change nothing. Whoever waits for one
  /// goes on when it would have ended: a scene cut short by another must never
  /// leave a match waiting forever.
  void stop(Object tag) {
    for (final t in _tweens.where((t) => t.tag == tag)) {
      t
        ..tag = null
        ..apply = _nothing;
    }
  }

  static void _nothing(double _) {}

  /// Advances the simulation by [real] seconds.
  void tick(double real) {
    if (paused) return;
    final dt = min(real, .05) * timeScale;
    time += dt;
    for (final t in _tweens.toList()) {
      if (!_tweens.contains(t)) continue;
      t.t += dt;
      if (t.t < t.delay) continue;
      final v = min(1.0, (t.t - t.delay) / t.seconds);
      t.apply(t.curve.transform(v));
      if (v >= 1) {
        _tweens.remove(t);
        t.done.complete();
      }
    }
    _lights(dt);
    _camera(min(real, .05));
    _motion(dt);
    notifyListeners();
  }

  void _lights(double dt) {
    // An old bulb: mostly steady, with rare electrical hiccups.
    final hiccup = noise1(time * .55, 3) > .87 ? noise1(time * 23, 4) * .45 : 0.0;
    _buzz = 1 - hiccup - noise1(time * 9, 5) * .035;
    if (dawn > 0) sun = min(noon, sun + dt * .012);
    muzzle = max(0, muzzle - dt * (3.2 + muzzle * 6));
    gun.flash = max(0, gun.flash - dt * 7);
    spotPower = max(0, spotPower - dt * 4.5 * max(.3, spotPower));
    if (offered case final side?) {
      spot = seat(side, const Offset(500, 1745));
      spotColor = const Color(0xFFFFC27A);
      spotPower = .95 + .12 * sin(time * 3.4);
      for (final (i, it) in items[side].indexed) {
        it?.glow = .9 + .7 * sin(time * 5.2 - (i % 4) * .8);
      }
    }
    if (_fresh case final it?) {
      final t = time - _freshAt;
      it.glow = (.62 - .55 * cos(t * 3.6)) * min(1, _freshFor - t);
      if (t >= _freshFor) fresh = null;
    }
    if (watch case final w?) {
      w.glow = max(0, w.glow - dt * 4);
      if (w.light > 0) {
        spot = w.pos + dir(w.shine) * 330;
        spotColor = const Color(0xFFFFC98A);
        spotPower = w.light;
      }
    }
    // What people have to see go is slower than what they only have to feel.
    white = max(0, white - dt * (heart > 0 ? 6 : 9));
    if (white <= 0) heart = 0;
    // The lamp hangs from a wire: a damped pendulum with a slow idle sway.
    final idle = Offset(sin(time * .43) * 34, cos(time * .31) * 26);
    final pull = (idle - lampSwing) * 5.2;
    _lampVel += (pull - _lampVel * .42) * dt;
    lampSwing += _lampVel * dt;
  }

  void kickLamp(Offset impulse) => _lampVel += impulse;

  void _camera(double dt) {
    trauma = max(0, trauma - dt * 1.25);
    final k = 1 - exp(-dt * 7);
    zoom += (zoomTo - zoom) * k;
    pan += (panTo - pan) * k;
    shock = max(0, shock - dt * 1.5);
  }

  ({Offset offset, double angle}) get shake {
    final s = trauma * trauma * shakeGain, t = time * 31;
    return (
      offset: Offset(noise1(t, 11) - .5, noise1(t, 12) - .5) * 74 * s,
      angle: (noise1(t * .8, 13) - .5) * .055 * s,
    );
  }

  void _motion(double dt) {
    for (final side in candles) {
      for (final c in side) {
        c.wind += -c.wind * min(1, dt * 2.6);
        c.flinch = max(cower, c.flinch - dt * 2.8);
        if (shiver[c.player] > 0) c.wind += (noise1(time * 13 + c.index * 7, 51) - .5) * shiver[c.player] * dt * 26;
        if (c.smoke > 0) c.smoke = max(0, c.smoke - dt / 3.4);
      }
    }
    for (final c in cups) {
      c.wind += -c.wind * min(1, dt * 2.6);
      if (c.smoke > 0) c.smoke = max(0, c.smoke - dt / 3.4);
    }
    if (rope case final r?) {
      for (final p in [0, 1]) {
        r.jerk[p] = max(0, r.jerk[p] - dt * 6);
      }
      for (final m in r.marks) {
        m.age += dt / .45;
      }
      r.marks.removeWhere((m) => m.age >= 1);
    }
    for (final c in decals.whereType<Crack>()) {
      c.age += dt;
    }
    gun.recoil += -gun.recoil * min(1, dt * 9);
    gun.heat = max(0, gun.heat - dt * .10);
    for (final p in puffs) {
      p.age += dt / p.life;
    }
    puffs.removeWhere((p) => p.age >= 1);
    for (final b in blasts) {
      b.age += dt / b.life;
    }
    blasts.removeWhere((b) => b.age >= 1);
    for (final p in particles) {
      p.life -= dt;
      if (p.kind == Speck.mote) {
        p.pos += Offset(
          p.vel.dx + (noise1(time * .3 + p.spin, 21) - .5) * 26,
          p.vel.dy + (noise1(time * .3 + p.spin, 22) - .5) * 26,
        ) * dt;
        continue;
      }
      final drag = p.kind == Speck.ember ? .9 : (p.kind == Speck.spark ? 2.6 : 3.2);
      p.vel -= p.vel * min(1, dt * drag);
      if (p.kind == Speck.ember) p.vel += Offset((noise1(time * 2 + p.spin, 23) - .5) * 160 * dt, 0);
      p.pos += p.vel * dt;
      p.z += p.vz * dt;
      p.vz -= 900 * dt;
      if (p.z < 0) {
        p.z = 0;
        p.vz = -p.vz * .38;
        p.vel *= .55;
        p.spin *= .5;
      }
      p.angle += p.spin * dt;
    }
    for (var i = 0; i < particles.length; i++) {
      final p = particles[i];
      if (p.kind == Speck.mote && p.life <= 0 && (p.z == 0 || dawn > 0)) particles[i] = p.z == 0 ? _mote() : (_mote()..z = p.z..size *= .7);
    }
    particles.removeWhere((p) => p.life <= 0);
  }

  /// The dust that only the sun shows, at any height over the table: [Particle.z] tells it
  /// from what a lamp does. It goes with the day.
  void sunDust(int n) {
    for (var i = 0; i < n; i++) {
      final p = _mote(anywhere: true);
      particles.add(
        p
          ..z = 10 + 190 * rng.nextDouble()
          ..size *= .7,
      );
    }
  }

  Particle _mote({bool anywhere = false}) {
    final life = 5 + rng.nextDouble() * 9;
    return Particle(
      Speck.mote,
      Offset(rng.nextDouble() * 1000, 250 + rng.nextDouble() * 1722),
      Offset(rng.nextDouble() * 12 - 6, rng.nextDouble() * 12 - 6),
      life,
      1.4 + rng.nextDouble() * 2.6,
      spin: rng.nextDouble() * 100,
    )..life = anywhere ? rng.nextDouble() * life : life;
  }

  // ------------------------------------------------------------- candles

  void setCandles(int count) {
    for (var p = 0; p < 2; p++) {
      candles[p]
        ..clear()
        ..addAll([for (var i = 0; i < count; i++) CandleActor(p, i, (i * 2 + p) % 3, candlePos(p, i, count))]);
    }
  }

  Future<void> light(CandleActor c) async {
    c.smoke = 0;
    await run(.5, (v) => c.power = v < .35 ? v / .35 * 1.7 : 1.7 - .7 * (v - .35) / .65);
  }

  Future<void> snuff(CandleActor c) async {
    c.wind = (rng.nextBool() ? 1 : -1) * .9;
    await run(.22, (v) => c.power = (1 - v) * .8);
    c.power = 0;
    c.smoke = 1;
  }

  /// The candle that dies next, or the one to relight.
  CandleActor? lastLit(int p) => candles[p].where((c) => c.power > .5).lastOrNull;
  CandleActor? firstOut(int p) => candles[p].where((c) => c.power <= .5).firstOrNull;

  Offset wickOf(CandleActor k) {
    final m = assets.candle('candle_${'abc'[k.variant]}');
    final up = Offset((m.wick.dx - m.base.dx) * candleSize.width, (m.wick.dy - m.base.dy) * candleSize.height);
    return k.base + (k.player == 0 ? up : -up);
  }

  /// Flames lean away from [from]; positive [force] blows, negative pulls.
  void gust(Offset from, double force) {
    for (final side in candles) {
      for (final c in side) {
        final d = c.base - from;
        final local = c.player == 0 ? d.dx : -d.dx;
        c.wind += (local / 420).clamp(-1, 1) * force * 520 / (d.distance + 260) + (rng.nextDouble() - .5) * .3 * force.abs();
        c.wind = c.wind.clamp(-1.6, 1.6);
      }
    }
  }

  // ------------------------------------------------------------- effects

  Offset dir(double a) => Offset(cos(a), sin(a));

  /// Muzzle position for the current gun pose: raised, the barrel runs through
  /// the middle; lying down, its mouth is off to the side of the rib.
  Offset get muzzlePos {
    final up = gun.aim > .5, far = up ? assets.muzzleReach[gun.sawed ? 'gun_sawed' : 'gun']! : (gun.sawed ? 295.0 : 390.0);
    return gun.pos + (dir(gun.angle) * far + dir(gun.angle + pi / 2) * (up ? 0 : sawCut.dy)) * gun.scale;
  }

  void fire({required double angle, required bool heavy}) {
    final m = muzzlePos, d = dir(angle);
    final soft = calmFlashes ? .35 : 1.0;
    blasts.add(Blast(m, angle, heavy ? 1500 : 1180, heavy ? .24 : .20, rng.nextDouble()));
    muzzle = (heavy ? 1.5 : 1.15) * soft;
    gun.flash = 1 * soft;
    white = (heavy ? .95 : .8) * (calmFlashes ? 0 : 1);
    spot = m + d * 160;
    spotColor = const Color(0xFFFFB46A);
    spotPower = 3.2 * soft;
    gun.recoil = heavy ? 1.5 : 1;
    trauma = heavy ? 1 : .88;
    shock = calmFlashes ? .2 : 1;
    shockCenter = Offset(.5, angle > 0 ? .8 : .2);
    kickLamp(d * (heavy ? 1500 : 1100) + Offset(rng.nextDouble() * 500 - 250, 0));
    gust(m, heavy ? 2.6 : 2);
    for (var i = 0; i < (heavy ? 5 : 4); i++) {
      puffs.add(
        Puff(
          m + d * (40.0 + i * 95) + Offset(rng.nextDouble() * 120 - 60, rng.nextDouble() * 60 - 30),
          520 + rng.nextDouble() * 320,
          2.6 + rng.nextDouble() * 2.4,
          rng.nextDouble(),
          drift: d,
          density: .95,
        ),
      );
    }
    for (var i = 0; i < (heavy ? 90 : 64); i++) {
      final a = angle + (rng.nextDouble() - .5) * .75, v = 500 + rng.nextDouble() * 2600;
      particles.add(Particle(Speck.spark, m, dir(a) * v, .18 + rng.nextDouble() * .75, 1.6 + rng.nextDouble() * 2.8, z: 60, vz: rng.nextDouble() * 260));
    }
    embers(m + d * 220, 22, 170);
  }

  void embers(Offset at, int n, double spread) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi;
      particles.add(
        Particle(
          Speck.ember,
          at + dir(a) * rng.nextDouble() * spread,
          dir(a) * (30 + rng.nextDouble() * 130),
          .9 + rng.nextDouble() * 2.4,
          1.4 + rng.nextDouble() * 2.2,
          z: 1,
          vz: 60,
          spin: rng.nextDouble() * 90,
        ),
      );
    }
  }

  void sparks(Offset at, double angle, int n, {double spread = 1.2, double speed = 900}) {
    for (var i = 0; i < n; i++) {
      final a = angle + (rng.nextDouble() - .5) * spread;
      particles.add(
        Particle(Speck.spark, at, dir(a) * speed * (.25 + rng.nextDouble()), .12 + rng.nextDouble() * .45, 1.2 + rng.nextDouble() * 2, z: 30, vz: rng.nextDouble() * 200),
      );
    }
  }

  /// Sparks of the fire of the house.
  void coldSparks(Offset at, double angle, int n, {double spread = 1.2, double speed = 500}) {
    for (var i = 0; i < n; i++) {
      final a = angle + (rng.nextDouble() - .5) * spread;
      particles.add(ColdSpark(at, dir(a) * speed * (.25 + rng.nextDouble()), .2 + rng.nextDouble() * .5, 1.4 + rng.nextDouble() * 2, z: 30, vz: rng.nextDouble() * 200));
    }
  }

  void splinters(Offset at, int n) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi;
      particles.add(
        Particle(
          Speck.splinter,
          at,
          dir(a) * (120 + rng.nextDouble() * 620),
          1 + rng.nextDouble() * 1.6,
          5 + rng.nextDouble() * 15,
          vz: 180 + rng.nextDouble() * 320,
          spin: rng.nextDouble() * 24 - 12,
          angle: a,
        ),
      );
    }
  }

  /// Bits of straw, out of a rope that gives way.
  void fibres(Offset at, int n) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi;
      particles.add(
        Particle(
          Speck.fibre,
          at + dir(a) * rng.nextDouble() * 40,
          dir(a) * (60 + rng.nextDouble() * 560),
          .7 + rng.nextDouble() * 1.3,
          14 + rng.nextDouble() * 32,
          vz: 140 + rng.nextDouble() * 340,
          spin: rng.nextDouble() * 30 - 15,
          angle: a,
        ),
      );
    }
  }

  /// Bits of hard wax.
  void crumbs(Offset at, int n) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi;
      particles.add(
        Particle(
          Speck.wax,
          at + dir(a) * rng.nextDouble() * 50,
          dir(a) * (60 + rng.nextDouble() * 420),
          .9 + rng.nextDouble() * 1.8,
          2.5 + rng.nextDouble() * 7,
          vz: 120 + rng.nextDouble() * 260,
          spin: rng.nextDouble() * 30 - 15,
          angle: a,
        ),
      );
    }
  }

  /// Buckshot tears into the wood on [target]'s side. What a [vest] stood in the way
  /// of only chips the glass on both sides of it, clear of the holes it has got.
  void impact(int target, {required bool heavy, Offset? vest}) {
    final at = vest ?? seat(target, Offset(500 + rng.nextDouble() * 260 - 130, 2060));
    for (var i = 0; i < (vest != null ? 4 : (heavy ? 13 : 9)); i++) {
      final r = 40 + rng.nextDouble() * (heavy ? 300 : 230), a = rng.nextDouble() * 2 * pi;
      final p = at + (vest != null ? _beside(i, 150) : Offset(cos(a) * r * 1.35, sin(a) * r * .55));
      decals.add(Decal('decal_hole_${1 + rng.nextInt(4)}', p, rng.nextDouble() * 6.28, 62 + rng.nextDouble() * 44));
      splinters(p, 5);
    }
    _glassSettles();
    if (vest != null) {
      for (var i = 0; i < 2; i++) {
        _breaks(vest + _beside(i, 185), 300 + rng.nextDouble() * 60, .8);
      }
    } else {
      _breaks(at, heavy ? 980 : 780, 1);
      decals.add(Decal('decal_blood_${1 + rng.nextInt(3)}', at + seat(target, const Offset(500, 1040)) - tableCenter, rng.nextDouble() * 6.28, 620, alpha: .85));
    }
    // Keep the table readable (and cheap) in long matches.
    final holes = decals.where((d) => d.sprite.startsWith('decal_hole')).toList();
    for (final d in holes.take(max(0, holes.length - 40))) {
      decals.remove(d);
    }
    final cracks = decals.whereType<Crack>().toList();
    for (final d in cracks.take(max(0, cracks.length - 4))) {
      decals.remove(d);
    }
    final stains = decals.where((d) => d.sprite.startsWith('decal_blood')).toList();
    for (final d in stains.take(max(0, stains.length - 4))) {
      decals.remove(d);
    }
  }

  Offset _beside(int i, double off) => Offset((i.isEven ? 1 : -1) * (off + rng.nextDouble() * 90), rng.nextDouble() * 130 - 65);

  /// New glass is all there is to see for a moment. Then it steps back: the next turn
  /// is read through it.
  void _breaks(Offset at, double size, double alpha) {
    final it = Crack('decal_crack_${1 + rng.nextInt(2)}', at, rng.nextDouble() * 6.28, size)..alpha = alpha;
    decals.add(it);
    run(1.7, (v) => it.alpha = alpha * (1 - .55 * v), curve: Curves.easeInOut, delay: 1, tag: it);
  }

  /// And what was broken before it, further still.
  void _glassSettles() {
    for (final it in decals.whereType<Crack>()) {
      stop(it);
      final a = it.alpha;
      run(.4, (v) => it.alpha = a + (min(a, .3) - a) * v, tag: it);
    }
  }

  void puff(Offset at, {double size = 260, double life = 1.6, double density = .5, Offset drift = Offset.zero}) =>
      puffs.add(Puff(at, size, life, rng.nextDouble(), drift: drift, density: density));

  /// Clears the table for a new round.
  void clearTable() {
    stop(daybreak);
    for (final side in items) {
      side.fillRange(0, side.length, null);
    }
    shells.clear();
    for (final l in [...files, ...slips]) {
      l.clear();
    }
    held = barrel = null;
    props.clear();
    cups.clear();
    seal = null;
    vests[0] = vests[1] = null;
    sticks.clear();
    rope = null;
    watch = null;
    cower = vigil = grey = dawn = slats = bird = 0;
    sun = sunrise;
    particles.removeWhere((p) => p.kind == Speck.mote && p.z > 0);
    well = wellFire = gold = 0;
    assets.dropDay(this);
    castFrom = null;
    cuffs[0] = cuffs[1] = 0;
    cloth[0] = cloth[1] = 0;
    offered = _fresh = null;
    shiver[0] = shiver[1] = 0;
    cordOn = alarm = 0;
    lampBase = 1;
    gun
      ..aim = 0
      ..pump = 0
      ..sawed = false
      ..heat = 0
      ..lift = 0
      ..scale = 1
      ..alpha = 1
      ..pos = tableCenter;
    fuse = ringIdle = focus = 0;
  }
}
