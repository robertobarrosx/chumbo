part of 'choreography.dart';

/// What nobody sees who has not beaten the house at the bottom of its cellar: the night
/// ends, and the two of them open the blind. `docs/FOLHINHA.md`, section 2, is the score of
/// it, and `dawn_*` were recorded over these times, in seconds from the last flame, on the
/// clock of the stage.
extension DawnScenes on Choreography {
  /// The leather gives; the golden flame gets to each of the steps, from the bottom up; all
  /// of them leave the stairs, and burst over the table; the cord of the lamp snaps; that of
  /// the blind falls out of the dark; and the light finds the gaps.
  static const opens = 1.0, notes = [1.60, 2.30, 2.92, 3.46, 3.92, 4.32, 4.66, 4.94], leaps = 5.16, bursts = 5.4, snaps = 6.0, falls = 6.1, gaps = 6.25;

  /// And from when the blind is open: something flies past it, and it is day.
  static const passes = .10, day = 1.0;

  /// How far the slats stand open, and how much of the day there is, before anybody pulls.
  static const ajar = .22, dim = .34;

  static const _gold = Color(0xFFFFB45A);

  /// Done when the ends of the cord have come down, one in front of each of them.
  Future<void> dawnBreaks([void Function()? cord]) async {
    final from = s.time, a = s.assets;
    Future<void> at(double t) => s.wait(from + t - s.time);

    // It is recorded: from the last shot on, the clock runs as that of anybody.
    s
      ..stop('shade')
      ..stop('house')
      ..stop('breath')
      ..stop(Choreography._lamp)
      ..stop(Choreography._hung)
      ..timeScale = 1
      ..cordOn = 0
      ..ringIdle = 0
      ..zoomTo = 1;
    a.holdWell(s).ignore();
    a.holdDay(s).ignore();
    audio
      ..hush(false)
      ..still(true, within: .3)
      ..play('dawn_hush', jitter: 0);
    hap.snuff();
    _lastBreath();
    await at(.5);
    _inTheDark();
    // What was never drawn costs more than a frame. It is paid for here, where there is
    // nothing to be seen, and nothing of it is.
    await at(.86);
    s.dawn = Stage.unseen;
    await s.wait(.04);
    s
      ..dawn = 0
      ..well = .001;

    await at(opens);
    // Under it the first note has to be heard.
    audio.play('well_open', vol: .6, jitter: 0);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .26)
      ..knock(tableCenter, .3)
      ..zoomTo = 1.03
      ..run(notes[0] - opens - .12, (v) => s.wellFire = .5 * v, delay: .1, tag: _dawn);
    leatherOpens();
    s.wait(.4).then((_) => _dustRises());
    for (final (n, t) in notes.indexed) {
      if (n > 0) {
        // It crouches, lets go, and is on the next step with the note: faster every time.
        final each = t - notes[n - 1], step = 8 - n;
        await at(t - each * .55);
        s.stop(_flame);
        final fire = s.wellFire;
        await s.run(from + t - s.time, (v) {
          s
            ..wellAt = step - Curves.easeInOutQuad.transform(v)
            ..wellFire = fire * (1 - .45 * sin(v * pi));
        }, tag: _dawn);
      } else {
        await at(t);
        audio.play('dawn_climb', jitter: 0);
      }
      _lands(7 - n, n == 7 ? bursts - t : notes[n + 1] - t);
    }

    await at(leaps);
    final fires = _leaps();
    await at(bursts);
    _bursts(fires);
    await at(snaps);
    _snaps();
    await at(falls);
    _cordFalls();
    cord?.call();
    await at(gaps);
    _sunFinds();
    await at(falls + SunCord.falls);
  }

  /// The blind is open. Done when it is day, and the Mesa may speak: the candles go out after
  /// that, one by one, and nobody waits for them. Then the sun climbs by itself for as long as
  /// people look.
  Future<void> dayComes() async {
    audio
      ..bed('cord_creak', 0, t: .05)
      ..bed('dawn_bed', .8, t: 1.2)
      ..play('blind_up', jitter: 0);
    hap.win();
    final d = s.dawn;
    s
      ..slats = 1
      ..run(.3, (v) => s.dawn = _lerp(d, 1, v), tag: _dawn)
      ..trauma = max(s.trauma, .16)
      ..knock(tableCenter, .22)
      ..gust(tableCenter, .5)
      ..run(.88, (v) => s.bird = v % 1, delay: passes, tag: _dawn);
    _cordGoes();
    await s.wait(day);
    // By now the sun has been everywhere, and that is what the table looks like.
    s.mood = Mood.classic;
    _paleOnes();
  }

  static const _dawn = Stage.daybreak, _flame = 'flame';

  /// Whatever was burning is drawn down, towards the middle, and is not there any more.
  void _lastBreath() {
    final f = s.fill, l = s.lamp, w = s.sway;
    s.run(.45, (v) {
      s
        ..fill = f * (1 - v)
        ..lamp = l * (1 - v)
        ..sway = w * (1 - v);
    }, curve: Curves.easeInQuad, tag: _dawn);
    _crouch(0, .3);
    for (final c in [for (final side in s.candles) ...side.where((c) => c.power > 0)]) {
      final p = c.power, to = ((500 - c.base.dx) / 260 * (c.player == 0 ? 1 : -1)).clamp(-1.0, 1.0);
      s.run(.34, (v) {
        c
          ..wind = 1.3 * to * v
          ..power = p * (1 - v * v * v);
      }, tag: _dawn).then((_) => c.smoke = 1);
    }
    for (final p in s.particles.where((p) => p.kind == Speck.ember || p.kind == Speck.spark)) {
      p.life = min(p.life, .7);
    }
  }

  /// Nobody sees who clears the table. Only the hulls stay where they fell, for the sun to
  /// find them.
  void _inTheDark() {
    for (final side in s.items) {
      side.fillRange(0, side.length, null);
    }
    s
      ..stop(Choreography._aim)
      ..cups.clear()
      ..props.removeWhere(s.vests.contains)
      ..vests.fillRange(0, 2, null)
      ..dark.fillRange(0, 2, 0)
      ..shells.clear()
      ..shells.addAll([
        for (var i = 0; i < 6; i++) ShellActor(i % 3 == 2 ? Shell.blank : Shell.live, hullRest(i, s.rng), angle: s.rng.nextDouble() * 2 * pi, scale: .82, spent: true),
      ])
      ..fuse = 0
      ..focus = 0
      ..gold = 1
      ..wellAt = 7
      ..wellFire = 0
      ..wellFlames.fillRange(0, 8, 0);
    s.gun
      ..sawed = false
      ..heat = 0
      ..aim = 0
      ..pump = 0
      ..pos = Offset(500 + (cos(rest) < 0 ? 1 : -1) * 442.0, tableCenter.dy)
      ..angle = rest + pi / 2
      ..scale = .84
      ..lift = .25;
  }

  Offset _step(int i) => (s.assets.well.wicks[i] - const Offset(.5, .5)) * 820;

  /// The golden flame is on step [i], with [left] seconds to the next beat: it leaves a
  /// candle there, and the whole room has a little more light than before.
  void _lands(int i, double left) {
    final up = (8 - i) / 8, big = .75 + .75 * up, f = s.fill;
    i > 3 ? hap.tap() : hap.clunk();
    s
      ..wellAt = i.toDouble()
      ..trauma = max(s.trauma, .10 + .12 * up)
      ..zoomTo = 1.03 + .09 * up
      ..embers(tableCenter + _step(i), 5, 16)
      ..run(min(.34, left * .45), (v) => s.wellFire = big * (1 + .7 * (1 - v) * (1 - v) * cos(v * 1.5 * pi)), tag: _flame)
      ..run(.45, (v) => s.wellFlames[i] = v < .3 ? v / .3 * 1.7 : 1.7 - .7 * (v - .3) / .7, tag: _dawn)
      ..run(.3, (v) => s.fill = _lerp(f, .62 * up * up, v), tag: _dawn);
  }

  /// The fire of every step lets go of its wick, goes round once more, and over the middle of
  /// the table they are one: a sun with a point for each, the same from both sides.
  List<CupActor> _leaps() {
    final fires = [for (var i = 0; i < 8; i++) CupActor(tableCenter + _step(i), i * .23 + .1, scale: 1.2, bare: true)], first = _step(0).direction;
    // Where they meet it is too hot for the blue foot of a flame.
    final heart = Particle(Speck.ember, tableCenter, Offset.zero, .45, 0);
    s.stop(_flame);
    s
      ..wellFire = 0
      ..zoomTo = 1.16
      ..spot = tableCenter
      ..spotColor = _gold
      ..cups.addAll(fires)
      ..particles.add(heart)
      ..run(bursts - leaps, (v) {
        heart
          ..life = .45
          ..size = 34 * v * v;
        final near = Curves.easeInOutSine.transform(v);
        for (final (i, fire) in fires.indexed) {
          final at = _step(i), to = first + i * pi / 4 + .9, way = at.direction + turnDelta(at.direction, to) * near;
          fire
            ..pos = tableCenter + s.dir(way) * _lerp(at.distance, 14, near)
            ..angle = way + pi / 2
            ..power = .7 + 1.5 * v * v;
          s.wellFlames[i] = 1 - .5 * v;
        }
        s.spotPower = 1.8 * v * v;
      }, tag: _dawn);
    return fires;
  }

  /// Over the table, and everything there is to be lit catches from it. There is nothing but
  /// light for a moment, and it leaves the edges first: it came from the middle. The leather
  /// shuts under it, and the gun comes down in its place.
  void _bursts(List<CupActor> fires) {
    final soft = s.calmFlashes ? .4 : 1.0, f = s.fill, g = s.gun;
    audio.play('dawn_burst', jitter: 0);
    hap.win();
    for (final fire in fires) {
      final way = s.dir(fire.angle - pi / 2);
      s.run(.24, (v) {
        fire
          ..pos = tableCenter + way * (14 + 560 * Curves.easeOutCubic.transform(v))
          ..power = 2.2 * (1 - v);
      }, tag: _dawn).then((_) => s.cups.remove(fire));
    }
    s
      ..white = s.calmFlashes ? 0 : 2.3
      ..heart = s.calmFlashes ? 0 : 1
      ..shock = s.calmFlashes ? .15 : .9
      ..shockCenter = const Offset(.5, .5)
      ..sway = 0
      ..spot = tableCenter
      ..spotColor = _gold
      ..spotPower = 3.4 * soft
      ..trauma = max(s.trauma, .55)
      ..zoom += .04
      ..zoomTo = 1
      ..knock(tableCenter, 1)
      ..kickLamp(const Offset(320, 460))
      ..embers(tableCenter, s.lite ? 40 : 90, 150)
      ..run(.10, (v) => s.lamp = 1.35 * v * soft, tag: Choreography._lamp)
      ..run(.4, (v) => s.lamp = _lerp(1.35 * soft, 1, v), delay: .10, tag: Choreography._lamp)
      ..run(.12, (v) => s.fill = _lerp(f, .9, v), tag: _dawn);
    for (var i = 0; i < 12; i++) {
      s.sparks(tableCenter, i * pi / 6, s.lite ? 3 : 7, spread: .5, speed: 1500);
    }
    for (final side in s.candles) {
      side.forEach(s.light);
    }
    final over = s.wellFlames.toList();
    s
        .run(.46, (v) {
          s.well = 1 - Curves.easeInOutSine.transform(v);
          for (var i = 0; i < 8; i++) {
            s.wellFlames[i] = over[i] * (1 - v);
          }
        }, tag: _dawn)
        .then((_) {
          s.assets.dropWell(s);
          hap.lock();
          s.trauma = max(s.trauma, .3);
        });
    final d = turnDelta(g.angle, rest);
    _move(g, .44, to: tableCenter, angle: g.angle + d, scale: 1, lift: 0, arc: .9, curve: Curves.easeInOutCubic, delay: .04, tag: Choreography._aim).then((_) {
      audio.play('gun_down', vol: .6);
      hap.clunk();
      s.knock(tableCenter, .5);
    });
  }

  /// Somebody pulls the cord of the lamp: that is all there was of the night.
  void _snaps() {
    final f = s.fill;
    hap.tick();
    lampOff(t: .05);
    s
      ..trauma = max(s.trauma, .10)
      ..run(.12, (v) => s.fill = _lerp(f, .16, v), tag: _dawn);
    // From behind the slats it is not much yet.
    audio.bed('dawn_bed', .34, t: 2.4);
  }

  /// Out of the dark over the table, and an end of it lands before each of them.
  void _cordFalls() {
    final r = s.rope = RopeActor(cord: true)..out = 1;
    audio.play('cord_falls', jitter: 0);
    for (final side in const [0, 1]) {
      // The wood is there with each of the two knocks that were recorded.
      final t = side == 0 ? .36 : .43;
      s
        ..run(t, (v) => r.ends[side] = seat(side, Offset.lerp(tableCenter, cordEnd, v)!), curve: Curves.easeInCubic, tag: _dawn).then((_) {
          hap.tick();
          s.knock(r.ends[side], .12);
        })
        ..run(1.5, (v) => r.swing[side] = .42 * exp(-4 * v) * sin(v * 15) * (1 - v), delay: t, tag: _dawn);
    }
  }

  /// The light finds the gaps, with the dust of a whole night in them. That is how it stays
  /// until somebody does something about it.
  void _sunFinds() {
    var up = 0.0;
    s
      ..run(.55, (v) => s.dawn = max(.001, dim * v), curve: Curves.easeOutSine, tag: _dawn)
      ..run(.14, (v) => s.slats = ajar * v, curve: Curves.easeOutCubic, tag: _dawn)
      // On its way when people first see it, and when they stop looking.
      ..run(3.2, (v) {
        s.sun += 1.5 * (v - up);
        up = v;
      }, curve: Curves.easeInOutSine, tag: _dawn);
    if (!s.lite) {
      _dustRises();
      s.sunDust(70);
    }
  }

  /// A hand takes its end of the cord, or lets go of it.
  void cordTaken(int side, bool on) {
    final r = s.rope;
    if (r == null) return;
    final from = r.slack[side], to = on ? .12 : .4;
    s.run(.16, (v) => r.slack[side] = _lerp(from, to, v), curve: Curves.easeOut, tag: ('slack', side));
    if (on) {
      audio.play('rope_tug', vol: .22, pan: 0);
      return hap.tap();
    }
    // What is not held any more swings, and lies still where it was pulled to.
    s.run(1.1, (v) => r.swing[side] = .24 * exp(-4 * v) * sin(v * 13) * (1 - v), tag: ('swing', side));
  }

  /// As far as the two of them have pulled it: the slats go with whoever has pulled less, and
  /// shiver for the other one.
  void cordPulled(SunCord c, List<double> bySide, double dt) {
    final r = s.rope;
    if (r == null || c.done || !c.lies) return;
    audio.bed('cord_creak', pow(min(1, c.speed / 3), .6).toDouble(), t: .08);
    for (final side in const [0, 1]) {
      // It goes with the thumb, and after a touch that was all of it at once.
      r.ends[side] = Offset.lerp(r.ends[side], seat(side, cordEnd + Offset(0, SunCord.travel * bySide[side])), min(1, dt * 24))!;
    }
    final alone = (bySide[0] - bySide[1]).abs() * (1 - c.open);
    s
      ..slats = _lerp(ajar, 1, c.open) + (c.still < .5 ? .035 * alone * sin(s.time * 47) : 0)
      ..dawn = max(s.dawn, _lerp(dim, 1, c.open));
  }

  /// One more of them has turned.
  void slatTurns(int n) {
    audio.play('slat', vol: .5 + .3 * n / SunCord.slats, pan: -.35, jitter: .04);
    hap.tick();
  }

  /// Nobody holds it any more, and it runs up to where it came from.
  void _cordGoes() {
    final r = s.rope;
    if (r == null) return;
    s.run(.55, (v) {
      r
        ..loose[0] = v
        ..loose[1] = v
        ..alpha = 1 - ((v - .55) / .45).clamp(0, 1);
    }, curve: Curves.easeIn, tag: _dawn).then((_) {
      if (s.rope == r) s.rope = null;
    });
  }

  /// In the sun they were hardly burning. One by one there is smoke in their place.
  Future<void> _paleOnes() async {
    final most = s.candles.fold(0, (v, side) => max(v, side.length));
    for (var i = 0; i < most; i++) {
      for (final side in s.candles) {
        if (i >= side.length || s.dawn <= 0) continue;
        final c = side[i];
        audio.play('candle_out', vol: .28, pan: _pan(c.base), jitter: .08);
        hap.tick();
        s.snuff(c);
        await s.wait(.26);
      }
    }
  }
}
