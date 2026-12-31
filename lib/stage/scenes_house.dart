part of 'choreography.dart';

/// `house`: blue flames in cups round the ring, and a gun that takes no sides.
/// While people choose, nothing here depends on what either of them does.
extension HouseScenes on Choreography {
  static const _blue = Color(0xFF4F8DFF);

  /// Where the barrel goes for [target]: a person, or the flame it is closest to.
  double _aimAt(int target) => target == Match.house ? _prey?.way ?? s.gun.angle : aimAngle(target);

  CupActor? get _prey {
    CupActor? best;
    var least = double.infinity;
    for (final c in s.cups.where((c) => c.lit)) {
      final off = turnDelta(s.gun.angle, c.way).abs();
      if (off < least - .01) (best, least) = (c, off);
    }
    return best;
  }

  // ------------------------------------------------------------- the cellar

  /// The middle of the table gives, turns away, and there are stairs under it, cold
  /// air, and one flame. It goes from step [from] to step [to], or only waits when
  /// they are the same, and leaves a little of itself on each it has been on: what was
  /// asked of people up there still is. Then the wood falls back into its seat.
  /// [card] is told when there is something to read by, and when there is not any
  /// more. However far it goes, all of it is over in five seconds, and in four when it is
  /// [brisk]: people on a leaf of the calendar go down seven times, and know how it goes. Its
  /// sounds hurry with it, so that each still ends with its picture.
  Future<void> descends(Cellar from, Cellar to, {void Function(bool on)? card, bool brisk = false}) async {
    final way = (to.index - from.index).sign, steps = (to.index - from.index).abs(), each = steps == 0 ? 0.0 : min(.7, 1.5 / steps), pace = brisk ? 1.25 : 1.0;
    final f = s.fill, ready = s.assets.holdWell(s);
    var fire = 1.0, at = from.index + 0.0, air = double.infinity;
    // Air comes up the stairs. The lowest flame bends first, then each one above it.
    double stands(double above) {
      final t = (s.time - air) / .7 - above * .11;
      return t < 0 || t > 1 ? 1 : 1 - .5 * sin(pow(t, .6) * pi);
    }

    void burns(double _) {
      s
        ..wellAt = at
        ..wellFire = fire * stands(0);
      for (var i = 0; i < s.wellFlames.length; i++) {
        s.wellFlames[i] = .3 * (at - i).clamp(0, 1) * stands(at - i);
      }
    }

    s.well = 0;
    burns(0);
    s.run(9, burns, tag: _stairs);
    audio.still(true, within: .6);
    lampTo(t: .8, k: .12);
    s.run(.8, (v) => s.fill = _lerp(f, .4, v));
    await _gunAside();
    // Two pictures late are not worth a match that waits.
    await Future.any([ready, s.wait(.5)]);
    // Stairs that were never drawn cost more than a frame. They are paid for while the
    // hide is shut over them and nothing was heard yet: the picture may not run behind
    // its own sound.
    s.well = .001;
    await s.wait(.05);

    // It moves as it sounds: the bolt jumps, the hide holds on, and then it turns.
    audio.play('well_open', rate: pace, jitter: 0);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .26)
      ..knock(tableCenter, .3)
      ..zoomTo = 1.03;
    leatherOpens(1.3 / pace);
    // What has been down there all this time comes out, and then the cellar breathes.
    for (final (i, t) in const [.45, 1.75, 3.0].indexed) {
      s.wait(t / pace).then((_) {
        air = s.time;
        _coldAir(i.isEven ? 0 : pi);
        if (i == 0) _coldAir(pi);
      });
    }
    s.wait(.3).then((_) => _dustRises());
    await s.wait(1.3 / pace);
    final open = s.time;
    hap.clunk();
    s
      ..trauma = max(s.trauma, .28)
      ..kickLamp(const Offset(0, -170));
    card?.call(true);
    await s.wait(.15);
    for (var n = 1; n <= steps; n++) {
      final i = at;
      // It crouches, lets go, and there is hardly any light while it is in the air. The
      // next step catches with the sound of its heel, and every shadow has turned.
      await s.run(each * .34, (v) => fire = 1 - .4 * v, curve: Curves.easeOut);
      await s.run(each * .24, (v) {
        at = i + way * v;
        fire = .65 - .15 * v;
      }, curve: Curves.easeInQuad);
      audio.play('well_step', rate: 1 - .035 * at);
      hap.clunk();
      s
        ..trauma = max(s.trauma, .24)
        ..zoomTo = 1.03 + .015 * n / steps;
      await s.run(each * .42, (v) => fire = 1 + .9 * (1 - v) * (1 - v) * cos(v * 1.5 * pi));
    }
    if (steps == 0) await s.run(1.1, (v) => fire = 1 + .4 * sin(v * pi));
    await s.run(open + (brisk ? 1.56 : 2.2) - s.time, (v) => s.zoomTo = max(s.zoomTo, 1.03 + .015 * v));

    audio.play('well_close', rate: pace, jitter: 0);
    await s.run(.8 / pace, (v) => s.well = 1 - v, curve: const Cubic(.3, .1, .7, .8));
    s
      ..stop(_stairs)
      ..wellFire = 0
      ..assets.dropWell(s);
    hap.lock();
    s
      ..trauma = max(s.trauma, .52)
      ..knock(tableCenter, 1)
      ..zoom += .02
      ..zoomTo = 1
      ..kickLamp(const Offset(110, 170));
    for (var i = 0; i < 8; i++) {
      final out = s.dir(i * pi / 4 + .3);
      s.puff(tableCenter + out * 380, size: 330, life: 1.3, density: .26, drift: out);
    }
    card?.call(false);
    audio.still(false, within: 2.5);
    // The bulb feels it too, and shows the dust.
    lampTo(t: .15, k: .5);
    s.run(.8, (v) => s.fill = _lerp(.4, f, v), tag: _stairs);
    gunHome();
    // The paper takes .14 to fall. Then there is a bare table, for a moment, and only
    // then something to put a thumb on.
    await s.wait(.34);
  }

  static const _stairs = 'stairs';

  /// The bolt jumps, the hide holds on, and then it turns: the picture of `well_open`.
  void leatherOpens([double t = 1.3]) => s.run(t, (v) => s.well = v < .17 ? .1 * Curves.easeOutCubic.transform(v / .17) : _lerp(.1, 1, Curves.easeInOutSine.transform((v - .17) / .83)), tag: _stairs);

  /// Mist, over the brass on the side of [way] and lost on the wood.
  void _coldAir(double way) {
    for (var i = 0; i < 4; i++) {
      final a = way + (i - 1.5) * .38 + .2 * (s.rng.nextDouble() - .5), out = s.dir(a);
      s.wait(.1 + i * .08).then(
        (_) => s.puffs.add(
          Puff(tableCenter + out * 320, 560 + 160 * s.rng.nextDouble(), 2.4, s.rng.nextDouble(), drift: out * .6, velocity: out * 340 + s.dir(a + pi / 2) * 120, density: .55),
        ),
      );
    }
  }

  /// The dust of the whole room goes where there is light to be seen in, and up.
  void _dustRises() {
    for (final p in s.particles.where((p) => p.kind == Speck.mote)) {
      final out = s.dir(s.rng.nextDouble() * 2 * pi), far = s.rng.nextDouble();
      p
        ..pos = tableCenter + out * (90 + 430 * far)
        ..vel = out * (16 + 44 * s.rng.nextDouble())
        ..life = p.maxLife * (.4 + .5 * s.rng.nextDouble());
    }
  }

  // ------------------------------------------------------------- the flames

  /// The house takes its place: its cups come down on the ring, and then a fire
  /// in each of them.
  Future<void> houseSits(int n) async {
    s.cups.clear();
    for (var i = 0; i < n; i++) {
      final at = cupPos(i), k = CupActor(at, i * .37 % 1, angle: i * 2.4, scale: 1.7, alpha: 0, lift: 1.3);
      s.cups.add(k);
      _move(k, .24, scale: CupActor.rest, alpha: 1, lift: 0, curve: Curves.easeInCubic).then((_) {
        audio.play('shell_drop', vol: .8, rate: .58, pan: _pan(at), jitter: .08);
        hap.tap();
        s
          ..trauma = max(s.trauma, .14)
          ..puff(at, size: 210, life: .9, density: .2);
      });
      await s.wait(.07);
    }
    await s.wait(.32);
    await houseRow(n);
  }

  /// A row catches fire out of the dark, one flame after the other.
  Future<void> houseRow(int n) async {
    // Down a leaf the room was still waking up from the stairs.
    s.stop(_stairs);
    final f = s.fill;
    s.run(.4, (v) => s.fill = _lerp(f, .55, v));
    await lampTo(t: .4, k: .25);
    await s.wait(.3);
    audio.play('blue_row', jitter: 0);
    for (final c in s.cups.take(n)) {
      _kindle(c);
      hap.tap();
      await s.wait(.12);
    }
    await s.wait(.35);
    s.run(.8, (v) => s.fill = _lerp(.55, 1, v));
    lampTo(t: .8);
    await s.wait(.3);
  }

  /// [n] flames come back, because two people did not agree.
  Future<void> houseLights(int n) async {
    for (final c in s.cups.where((c) => !c.lit).take(n).toList()) {
      audio.play('blue_lit', pan: _pan(c.pos), jitter: .03);
      await s.wait(.1);
      _kindle(c);
      s.coldSparks(c.pos, c.way, 12, spread: 6.2, speed: 260);
      hap.tap();
      await s.wait(.35);
    }
  }

  /// They told each other, and say so. The house writes it down, and [n] of its
  /// flames come back: not as when two people do not agree, but slowly, and almost
  /// asking. The one next to it leans over, and a fire no bigger than a match walks
  /// round the ring and sits down in the cold cup. With no cup left for it, the whole
  /// row nods: it will not be forgotten. Nobody has to wait for any of this.
  Future<void> houseHears(int n) async {
    final chalk = audio.play('house_hears', jitter: 0), cold = s.cups.where((c) => !c.lit).take(n).toList();
    hap.tick();
    if (cold.isEmpty) {
      _flare(-.5, .75);
      return s.wait(.34).then((_) => audio.stop(chalk, fade: .06));
    }
    final near = s.cups.where((c) => c.lit).toList();
    for (final (i, c) in cold.indexed) {
      c
        ..lit = true
        ..smoke = 0
        ..torn = false;
      _walksTo(c, near, i * .4);
    }
    await s.wait(1.1 + .4 * (cold.length - 1));
  }

  /// It gets there with the flame of its sound, [after] so many seconds, and then takes
  /// its time.
  Future<void> _walksTo(CupActor c, List<CupActor> near, double after) async {
    if (after > 0) await s.wait(after);
    double off(CupActor k) => turnDelta(c.way, k.way);
    near.sort((a, b) => off(a).abs().compareTo(off(b).abs()));
    // From the one beside it, or out of nowhere when that is at the other end.
    final host = near.firstOrNull, from = (host == null ? .6 : off(host)).clamp(-.6, .6), to = from < 0 ? 1.0 : -1.0;
    final fire = CupActor(tableCenter, c.seed, bare: true);
    s.cups.add(fire);
    await s.run(.6, (v) {
      final u = Curves.easeInOutSine.transform(v), a = c.way + from * (1 - u);
      if (host != null && host.lit && off(host).abs() < .7) host.wind = to * 1.1 * sin(min(1, v * 1.4) * pi);
      fire
        ..pos = tableCenter + s.dir(a) * (c.pos - tableCenter).distance
        ..angle = a + pi / 2
        ..power = .42 * min(1, v * 4)
        ..wind = -to * .5 * sin(v * pi);
    }, delay: .06);
    s.cups.remove(fire);
    // Somebody may have shot at it before it was there.
    if (!c.lit) return;
    if (after > 0) audio.play('blue_lit', vol: .4, pan: _pan(c.pos), jitter: .03);
    hap.tap();
    await s.run(1.2, (v) => c.power = _lerp(.42 - .16 * sin(min(1, v * 3) * pi), 1, Curves.easeInOutSine.transform(v)), tag: c);
  }

  void _kindle(CupActor c) {
    c
      ..lit = true
      ..smoke = 0
      ..torn = false;
    _spot(c.pos, _blue, 1.1);
    s.run(.55, (v) => c.power = v < .35 ? v / .35 * 1.8 : 1.8 - .8 * (v - .35) / .65, tag: c);
  }

  /// Every flame up by [k], and back.
  void _flare(double k, double t) {
    for (final c in s.cups.where((c) => c.lit)) {
      s.run(t, (v) => c.power = 1 + k * sin(v * pi), tag: c);
    }
  }

  /// How low every fire of the room crouches.
  Future<void> _crouch(double to, double t) {
    final from = s.cower;
    s.stop('cower');
    return s.run(t, (v) => s.cower = _lerp(from, to, v), tag: 'cower');
  }

  /// Buckshot is hard on a flame, and on its cup once the house plays its last
  /// row.
  void _douse(CupActor c, {required bool torn}) {
    s.stop(c);
    c
      ..lit = false
      ..wind = s.rng.nextBool() ? .9 : -.9;
    final from = min(1.0, c.power);
    s.run(.2, (v) => c.power = from * (1 - v)).then((_) => c.smoke = 1);
    audio.play(torn ? 'cup_break' : 'blue_out', pan: _pan(c.pos), jitter: .03);
    hap.snuff();
    s.coldSparks(c.pos, c.way, torn ? 26 : 14, spread: 2.6, speed: torn ? 900 : 520);
    if (!torn) return;
    c.torn = true;
    s
      ..sparks(c.pos, c.way, 16, spread: 3, speed: 700)
      ..run(.35, (v) => c.angle += .06 * (1 - v));
  }

  // ------------------------------------------------------------- the question

  /// It is the house that plays now. The lamp steps back from both people alike,
  /// the gun rises between them, and two fires trade places round the ring.
  Future<void> houseWakes() async {
    sweepHulls();
    _even(.1);
    lampTo(t: .5, k: .5);
    s
      ..ringTint = _blue
      ..zoomTo = 1.03
      ..run(.6, (v) => s.ringIdle = .8 * v, tag: 'house');
    audio.play('gun_lift', vol: .7);
    hap.clunk();
    _move(s.gun, .45, lift: .5, scale: 1.06, tag: Choreography._aim);
    _flare(.5, .7);
    for (final from in const [pi / 2, -pi / 2]) {
      final fire = CupActor(tableCenter, .5 + from / 9, bare: true);
      s.cups.add(fire);
      s
          .run(.85, (v) {
            final a = from + pi * v;
            fire
              ..pos = tableCenter + s.dir(a) * ringRadius
              ..angle = a + pi / 2
              ..power = 1.25 * min(1, sin(v * pi) * 3)
              ..wind = -.8 * sin(v * pi);
            if (s.rng.nextDouble() < .5) s.coldSparks(fire.pos, a - pi / 2, 1, speed: 200);
          }, curve: Curves.easeInOutQuad)
          .then((_) => s.cups.remove(fire));
    }
    await s.wait(.75);
  }

  /// Out of its drawer, one shell for each person, on their ends: from here on
  /// both look the same to everybody.
  Future<void> houseDeals(List<Shell> shells) async {
    audio.play('drawer_open', vol: .85, jitter: 0);
    await s.wait(.22);
    await Future.wait([
      for (final side in const [0, 1])
        () {
          final sh = StandingShell(shells[side], StandingShell.place(side), angle: seatAngle(side), scale: 2.3, alpha: 0, lift: 1.2);
          s.shells.add(sh);
          return _move(sh, .2, scale: StandingShell.size, alpha: 1, lift: 0, curve: Curves.easeInCubic);
        }(),
    ]);
    audio.play('shells_reveal', vol: .9);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .24)
      ..knock(tableCenter, .35);
    houseWaits();
  }

  /// Until both thumbs are down: nothing happens, for as long as it takes.
  void houseWaits() {
    s
      ..stop('breath')
      ..zoomTo = 1.03;
    _crouch(0, .3);
    lampTo(t: .4, k: .5);
    _straight(.3);
  }

  void _straight(double t) => _move(s.gun, t, angle: s.gun.angle + turnDelta(s.gun.angle, rest), tag: Choreography._aim);

  /// The house draws breath, a bar long, and every fire of the room goes with it.
  void houseBreathes() {
    audio.play('house_breath', jitter: 0);
    s.stop(Choreography._lamp);
    final l = s.lamp;
    _crouch(.8, 2.85);
    s.run(2.85, (v) {
      s
        ..lamp = l * (1 - .55 * v)
        ..zoomTo = 1.03 + .03 * v;
    }, curve: Curves.easeInOutSine, tag: 'breath');
  }

  /// From under the table. Whoever cannot hear it sees it and feels it.
  void houseBeat(int n) {
    audio.play('house_beat_$n', vol: 1, jitter: 0);
    hap.heartbeat(n / 3);
    s
      ..stop('breath')
      ..zoomTo = 1.05 + .015 * n
      ..trauma = max(s.trauma, .16 + .08 * n);
    _spot(tableCenter, _blue, 1.1 + .5 * n);
    _crouch(.4, .1);
    _flare(.4 + .2 * n, .5);
  }

  /// The barrel swings from one person to the other, [x] seconds from the first
  /// beat: wider each time, and on the third it points at nobody. [way] is where
  /// it goes first. It never gets as far as the window of either.
  void houseSways(double x, int way) {
    final reach = x < 0 ? .13 * Curves.easeIn.transform((x / 3 + 1).clamp(0, 1)) : (x < 1 ? .28 : .4);
    s.gun.angle = rest + (x > 2 ? 0 : way * reach * sin(pi * x));
  }

  /// The choice is made. Everything holds still: no music and next to no light.
  void houseShuts() {
    audio.still(true, within: .08);
    s
      ..stop('house')
      ..stop('breath')
      ..ringIdle = 0
      ..zoomTo = 1.07;
    _straight(.08);
    _crouch(1, .1);
    lampTo(t: .1, k: .16);
  }

  /// Somebody let go too soon. The house takes its shells back, when it may.
  void houseSlips({required bool again}) {
    audio
      ..still(false, within: 1)
      ..play('bad');
    hap.alarm();
    s.trauma = max(s.trauma, .34);
    _crouch(0, .3);
    lampTo(t: .3, k: .6);
    if (!again) return;
    s.wait(.8).then((_) {
      audio.play('drawer_shut', vol: .85);
      for (final sh in s.shells.whereType<StandingShell>().toList()) {
        _move(sh, .24, scale: 2.2, alpha: 0, lift: 1.2, curve: Curves.easeInCubic).then((_) => s.shells.remove(sh));
      }
    });
  }

  /// Whatever still stands there falls over: this is what it was. It lands on
  /// the slap of its sound.
  Future<void> houseShows(List<Shell> shells) async {
    audio.play('house_open', jitter: 0);
    lampTo(t: .2, k: .7);
    for (final side in const [0, 1]) {
      final sh = _standing(side);
      if (sh == null) continue;
      sh
        ..up = false
        ..kind = shells[side];
      s.run(.1, (v) {
        sh
          ..tumble = .25 * (1 - v)
          ..lift = .001 + .3 * sin(v * pi)
          ..scale = _lerp(StandingShell.size, 1.3, v);
      }, curve: Curves.easeInCubic).then((_) => sh.tumble = null);
    }
    await s.wait(.1);
    hap.clunk();
    s.trauma = max(s.trauma, .22);
    await s.wait(1.1);
  }

  StandingShell? _standing(int side) => s.shells.whereType<StandingShell>().where((e) => (e.pos - StandingShell.place(side)).distance < 60).firstOrNull;

  // ------------------------------------------------------------- the answer

  /// The gun takes the shell in front of [side], and throws the [spent] one.
  Future<void> houseLoads(int side, {Shell? spent}) async {
    final g = s.gun, sh = _standing(side);
    // From the first trigger on, the fires dare to rise again.
    if (spent != null) _crouch(0, .5);
    if (g.aim > 0) {
      final am = g.aim, a0 = g.angle, d = turnDelta(a0, rest), sc = g.scale, li = g.lift;
      s
        ..zoomTo = 1.04
        ..panTo = Offset.zero;
      await s.run(.24, (v) {
        g
          ..aim = am * (1 - v)
          ..angle = a0 + d * v
          ..scale = _lerp(sc, 1.06, v)
          ..lift = _lerp(li, .5, v);
        s.fuse = s.focus = 0;
      }, curve: Curves.easeInOutCubic, tag: Choreography._aim);
    }
    if (sh != null) {
      final port = g.pos + _rot(const Offset(-10, 34), g.angle);
      await _move(sh, .18, to: port, scale: .74, lift: .6, curve: Curves.easeInCubic);
      s.shells.remove(sh);
    }
    audio.play('shell_insert', jitter: .04);
    hap.insert();
    g.recoil = -.05;
    await s.wait(.1);
    await rack(throwing: spent);
  }

  /// It has all been told: the light of a turn, and the gun at hand.
  void houseRests() {
    s
      ..stop('house')
      ..ringIdle = 0
      ..zoomTo = 1;
    _crouch(0, .4);
    _even(0);
    lampTo(t: .6);
    audio
      ..still(false, within: 2)
      ..hush(false);
  }

  /// Nobody holds it: the gun turns to [target] by itself, and takes its time.
  Future<void> houseSeeks(int target, {double t = .42}) async {
    final g = s.gun, a0 = g.angle, to = _aimAt(target), d = turnDelta(a0, to), l0 = g.lift, sc = g.scale, am = g.aim, lamp = s.lamp, f0 = s.focus;
    s
      ..stop(Choreography._aim)
      ..stop(Choreography._lamp)
      ..fuseAngle = to
      ..zoomTo = 1.07
      ..panTo = s.dir(to) * 38;
    audio
      ..play('aim_swing')
      ..hush(true);
    vestGuards(target, t: t);
    await s.run(t, (v) {
      g
        ..angle = a0 + d * v
        ..aim = max(am, v)
        ..lift = _lerp(l0, 1, v)
        ..scale = _lerp(sc, 1.12, v);
      s
        ..fuse = v
        ..focus = _lerp(f0, 1, v)
        ..lamp = lamp * (1 - .4 * v);
    }, curve: Curves.easeInOutCubic, tag: Choreography._aim);
    hap.lock();
  }

  /// The gun is fired at the flames, and [out] of them go out: in the last row,
  /// [torn], with their cups. [seek]: nobody aimed it, it finds them by itself.
  /// [over]: there is nothing left to light the room with.
  Future<void> fireHouse({required bool live, required int out, required bool heavy, required bool torn, required bool over, bool seek = false}) async {
    if (seek) await houseSeeks(Match.house, t: .32);
    await _breath();
    final g = s.gun, aim = g.angle, f = s.focus;
    s
      ..fuse = 0
      ..zoomTo = 1
      ..panTo = Offset.zero;
    if (!live) {
      audio.play('click_empty', vol: 1.1, jitter: .02);
      hap.dryClick();
      s.trauma = .22;
      g.recoil = .1;
      s.run(.4, (v) => s.focus = f * (1 - v));
      lampTo(t: .5);
      audio.hush(false);
      // The one that was to die has a good laugh.
      if (_prey case final c?) s.run(.5, (v) => c.power = 1 + .9 * sin(v * pi), tag: c);
      await s.wait(.5);
      if (g.sawed) mend();
      return;
    }
    s
      ..stop(Choreography._lamp)
      ..stop('shade');
    audio
      ..play(heavy ? 'shot_sawed' : 'shot', jitter: .015)
      ..deafen();
    hap.blast(heavy: heavy);
    s
      ..focus = 0
      ..lamp = 0
      ..fill = .25
      ..zoom = 1.13
      ..fire(angle: aim, heavy: heavy)
      ..shockCenter = Offset(.5 + .3 * cos(aim), .5 + .15 * sin(aim))
      ..sway = 1
      ..timeScale = .16;
    s.run(.075, (_) {}).then((_) => s.run(.5, (v) => s.timeScale = _lerp(.16, 1, v), tag: Choreography._hung));
    s.run(3, (v) => s.sway = 1 - v, tag: Choreography._hung);
    for (var i = 0; i < out; i++) {
      final c = _prey;
      if (c == null) break;
      if (i > 0) await s.wait(.12);
      _douse(c, torn: torn);
    }
    for (final c in s.cups) {
      c.wind = (c.wind + (s.rng.nextDouble() - .5) * 2).clamp(-1.6, 1.6);
    }
    await s.wait(.45);
    if (over) return;
    s.fill = 1;
    _even(0);
    lampOn(t: .9);
    audio.hush(false);
    await s.wait(.35);
    if (g.sawed) mend();
  }

  // ------------------------------------------------------------- the end

  /// For both people at once. Beaten, the house gets up in the dark, and the lamp
  /// comes back over the table they had before it came. If not, it keeps their
  /// candles, and they burn for it.
  Future<void> houseOver(bool won) async {
    s
      ..stop('shade')
      ..stop('house')
      ..stop('breath')
      ..stop(Choreography._lamp)
      ..cordOn = 0
      ..ringIdle = 0
      ..zoomTo = 1;
    _crouch(0, .3);
    audio
      ..still(false, within: 2)
      ..hush(false);
    final f = s.fill;
    if (won) {
      lampOff(t: .2);
      s.run(.3, (v) => s.fill = _lerp(f, .2, v));
      await s.wait(.55);
      s
        ..mood = Mood.classic
        ..cups.clear();
      audio.play('pair_win', jitter: 0);
      hap.win();
      for (final side in s.candles) {
        for (final c in side) {
          c.power > .5 ? s.run(1.4, (v) => c.power = 1 + sin(v * pi) * .6) : s.light(c);
        }
      }
      s.lampBase = 1;
      lampOn(t: 1.2);
      s.run(1.2, (v) => s.fill = _lerp(.2, 1, v));
      for (final side in const [0, 1]) {
        s.embers(seat(side, const Offset(500, 1900)), 34, 420);
      }
    } else {
      audio.play('house_win', jitter: 0);
      hap.win();
      for (final c in [for (final side in s.candles) ...side.where((c) => c.power > 0)]) {
        s.snuff(c);
      }
      lampTo(t: 1, k: .3);
      s.run(1, (v) => s.fill = _lerp(f, .8, v));
      _flare(1.1, 1.8);
      _keeps();
    }
    _even(won ? 0 : .3, t: .8);
    _gunDown();
    await _putAway();
    await s.wait(.7);
  }

  /// One after the other, every candle there is catches the fire of the house.
  Future<void> _keeps() async {
    await s.wait(.5);
    for (final k in [for (final side in s.candles) ...side]) {
      final turn = seatAngle(k.player), fire = CupActor(_wick(k), k.index * .37 + k.player * .5, angle: turn, bare: true);
      s.cups.add(fire);
      audio.play('blue_lit', vol: .5, pan: _pan(fire.pos), jitter: .06);
      hap.tap();
      s
        ..coldSparks(fire.pos, turn - pi / 2, 7, spread: 2.4, speed: 260)
        ..run(.5, (v) => fire.power = v < .35 ? v / .35 * 1.7 : 1.7 - .7 * (v - .35) / .65, tag: fire);
      await s.wait(.11);
    }
  }

  Offset _wick(CandleActor k) {
    final m = s.assets.candle('candle_${'abc'[k.variant]}');
    return k.base + _rot(Offset((m.wick.dx - m.base.dx) * 96, (m.wick.dy - m.base.dy) * 160), seatAngle(k.player));
  }

  void _gunDown() {
    final g = s.gun, am = g.aim, a0 = g.angle, d = turnDelta(a0, rest), sc = g.scale, li = g.lift;
    s.fuse = s.focus = 0;
    s.run(.5, (v) {
      g
        ..aim = am * (1 - v)
        ..angle = a0 + d * v
        ..scale = _lerp(sc, 1, v)
        ..lift = _lerp(li, 0, v);
    }, curve: Curves.easeInOutCubic, tag: Choreography._aim).then((_) => audio.play('gun_down', vol: .7));
  }

  /// Everything that was played is gone before the bill comes.
  Future<void> _putAway() async {
    final gone = <Actor>[for (final side in s.items) ...side.nonNulls, ...s.shells, ...s.vests.nonNulls];
    for (final (i, a) in gone.indexed) {
      _move(a, .34, to: a.pos + Offset(a.pos.dx < 500 ? -520 : 520, 0), alpha: 0, curve: Curves.easeInCubic, delay: .3 + i * .014);
    }
    if (gone.isNotEmpty) audio.play('cloth', vol: .5, rate: 1.2);
    await s.wait(.7 + gone.length * .014);
    for (final side in s.items) {
      side.fillRange(0, side.length, null);
    }
    s.props.removeWhere(s.vests.contains);
    s.vests[0] = s.vests[1] = null;
    s.shells.clear();
  }
}
