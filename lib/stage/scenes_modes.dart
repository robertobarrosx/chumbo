part of 'choreography.dart';

/// The opening ritual, the house laws, and what `bluff` and `wager` add.
extension ModeScenes on Choreography {
  // ------------------------------------------------------------- ritual

  /// White, bang and shake in the same frame: nobody can miss it.
  void drawSignal({bool short = false}) {
    audio.play('draw_signal', vol: 1.1, jitter: 0);
    hap.blast(heavy: false);
    s
      ..white = s.calmFlashes ? 0 : 1.6
      ..lamp = 1.6
      ..trauma = .5;
    _spot(tableCenter, const Color(0xFFFFF1D8), s.calmFlashes ? 1.4 : 5);
    s.gust(tableCenter, .9);
    s.embers(tableCenter, 26, 330);
    lampTo(t: .5);
  }

  /// A glass clinks, the lamp hiccups: it means nothing.
  void lure() {
    audio.play('lure', vol: .8);
    s.kickLamp(const Offset(260, 90));
    final l = s.lamp;
    s.run(.24, (v) => s.lamp = l * (v < .3 ? .35 : (v < .55 ? 1.12 : (v < .7 ? .6 : 1))), tag: Choreography._lamp);
  }

  /// Every candle of the table goes out at once: somebody let go. After a moment in
  /// the dark the table shows itself again.
  void blowAll() {
    for (final side in s.candles) {
      for (final c in side.where((c) => c.power > 0)) {
        s.snuff(c);
      }
    }
    audio.play('candle_out', vol: .8);
    lampOff(t: .3);
    _showsItself(after: .6);
  }

  /// The gun spins loose on the ring like a bottle and stops on [target].
  Future<void> bottle(int target, double seconds) async {
    final g = s.gun, a0 = g.angle;
    var d = turnDelta(a0, aimAngle(target));
    if (d <= 0) d += 2 * pi;
    d += 2 * pi * (seconds > 1.6 ? 3 : 2);
    // Half the time it almost settles on the other person first.
    final tease = s.rng.nextBool(), stop = d - pi - .10;
    s.stop(_tag);
    audio.play('bottle_spin', vol: 1, rate: 2 / seconds, jitter: 0);
    audio.hush(true);
    var crossed = 0;
    await s.run(seconds, (v) {
      final double a;
      if (tease) {
        a = v < .66 ? stop * Curves.easeOutCubic.transform(v / .66) : _lerp(stop, d, Curves.easeInOutCubic.transform((v - .66) / .34));
      } else {
        a = d * Curves.easeOutCubic.transform(v);
      }
      g.angle = a0 + a;
      g.lift = sin(min(1, v * 4) * pi / 2) * .5;
      g.scale = 1 + .06 * g.lift;
      final n = ((a0 + a - pi / 2) / pi).floor();
      if (n != crossed) {
        crossed = n;
        hap.tick();
        s.kickLamp(s.dir(g.angle) * 60);
      }
    }, tag: _tag);
    g.angle = aimAngle(target);
    audio.play('aim_swing', vol: .9);
    s
      ..fuseAngle = g.angle
      ..zoomTo = 1.06
      ..panTo = s.dir(g.angle) * 36;
    final l = s.lamp;
    await s.run(.26, (v) {
      g.aim = v;
      g.lift = _lerp(.5, 1, v);
      g.scale = _lerp(1.03, 1.12, v);
      s.fuse = v;
      s.focus = v;
      s.lamp = l * (1 - .5 * v);
    }, curve: Curves.easeOutCubic, tag: _tag);
  }

  static const _tag = Choreography._aim;

  /// The bottle lies back down with nobody shot (only the ritual does this).
  Future<void> bottleDone(int starter) async {
    s
      ..zoomTo = 1
      ..panTo = Offset.zero;
    rest = restAngle(starter);
    final g = s.gun, a0 = g.angle, d = turnDelta(a0, rest);
    audio.hush(false);
    lampTo();
    await s.run(.4, (v) {
      g.aim = 1 - v;
      g.angle = a0 + d * v;
      g.scale = _lerp(1.12, 1, v);
      g.lift = 1 - v;
      s.fuse = s.focus = 1 - v;
    }, curve: Curves.easeInOutCubic, tag: _tag);
  }

  // ------------------------------------------------------------- laws

  /// The card has been read: whatever it does to the room starts here.
  Future<void> blackout() async {
    audio.play('lure', vol: .5);
    s.lampBase = .03;
    await lampTo(t: .5);
    s.run(.6, (v) => s.fill = _lerp(1, .55, v));
  }

  Future<void> smallHours() async {
    s.lampBase = .62;
    lampOn(t: 1);
    await s.wait(.3);
  }

  /// Only the clicks tell how many went in.
  Future<void> loadBlind(int side, int n) async {
    sweepHulls();
    final g = s.gun;
    rest = restAngle(side);
    await _move(g, .3, angle: g.angle + turnDelta(g.angle, rest), scale: 1.05, lift: .5, tag: _tag);
    for (var i = 0; i < n; i++) {
      audio.play('shell_insert', vol: .95, jitter: .06);
      hap.insert();
      g.recoil = -.04;
      await s.wait(.3);
    }
    await rack();
    await _move(g, .16, scale: 1, lift: 0, tag: _tag);
  }

  /// `decor`: every shell in its true order, one at a time, once.
  Future<void> parade(List<Shell> order, int side, void Function(int i) onShell) async {
    sweepHulls();
    await _gunAside();
    await s.wait(.25);
    for (final (i, k) in order.indexed) {
      final sh = ShellActor(k, tableCenter + const Offset(0, -60), angle: -pi / 2, scale: 2.7, alpha: 0, lift: 1.2);
      s.shells.add(sh);
      onShell(i);
      _land(sh, .12, tableCenter, 2.1);
      await s.wait(.42);
      final g = s.gun;
      _move(sh, .13, to: g.pos, angle: g.angle, scale: .7, curve: Curves.easeInCubic).then((_) {
        s.shells.remove(sh);
        audio.play('shell_insert', vol: .8, jitter: .05);
        hap.insert();
      });
      await s.wait(.13);
    }
    await s.wait(.2);
    final g = s.gun;
    rest = restAngle(side);
    await _move(g, .34, to: tableCenter, angle: g.angle + turnDelta(g.angle, rest), scale: 1.05, lift: .5, tag: _tag);
    await rack();
    await _move(g, .16, scale: 1, lift: 0, tag: _tag);
    audio.play('gun_down', vol: .7);
  }

  /// `vira` with both people on the same edge: things cross the table instead.
  Future<void> slideTables() async {
    audio.play('table_creak');
    final all = [s.items[0].toList(), s.items[1].toList()];
    for (var p = 0; p < 2; p++) {
      for (var i = 0; i < Match.slots; i++) {
        final it = s.items[p][i] = all[1 - p][i];
        if (it != null) _move(it, .8, to: slotPos(p, i), angle: seatAngle(p), arc: .5, delay: i * .03);
      }
    }
    final lit = [s.litCount(0), s.litCount(1)], n = s.candles[0].length;
    await s.wait(.5);
    for (var p = 0; p < 2; p++) {
      for (var i = 0; i < n; i++) {
        final c = s.candles[p][i], on = i < lit[1 - p];
        if (on && c.power < .5) s.light(c);
        if (!on && c.power > .5) s.snuff(c);
      }
    }
    s.cuffs.setAll(0, [s.cuffs[1], s.cuffs[0]]);
    s.vests.setAll(0, [s.vests[1], s.vests[0]]);
    for (final p in const [0, 1]) {
      if (s.vests[p] case final it?) _move(it, .5, to: vestPos(p), angle: seatAngle(p), arc: .5);
    }
    await s.wait(.6);
  }

  /// The knock of something heavy that has just been dropped on the table:
  /// [at] is when it lands, in seconds from the start of its sound.
  void knock(double at, double force) => s.wait(at).then((_) {
    hap.clunk();
    s.trauma = max(s.trauma, force);
  });

  // ------------------------------------------------------------- bluff

  /// The gun turns to face [side], without threatening yet.
  Future<void> pointAt(int side, {double t = .5}) async {
    final g = s.gun;
    rest = aimAngle(side);
    audio.play('spin_ring', vol: .6, jitter: .02);
    await _move(g, t, angle: g.angle + turnDelta(g.angle, rest), curve: Curves.easeInOutQuart, tag: _tag);
  }

  /// A blank was returned: a breath from nowhere takes the candle.
  Future<void> fear(int side, int damage) async {
    await s.wait(.6);
    audio.play('fear_blow', vol: 1);
    s.gust(seat(side, const Offset(500, 1500)), 1.9);
    await s.wait(.16);
    await loseCandles(side, damage, byBreath: true);
  }

  /// The loader said nothing. The lamp leaves them alone.
  Future<void> silence(int side, int damage) async {
    final l = s.lamp;
    s.run(.4, (v) => s.lamp = l * (1 - .8 * v), tag: Choreography._lamp);
    await s.wait(.5);
    audio.play('fear_blow', vol: .9);
    await loseCandles(side, damage, byBreath: true);
    lampOn();
  }

  /// Lowers the gun, opens it, and holds the shell up for both to read.
  Future<void> present(Shell kind) async {
    final g = s.gun, am = g.aim, sc = g.scale, li = g.lift;
    if (am > 0) {
      await s.run(.2, (v) {
        g.aim = am * (1 - v);
        g.scale = _lerp(sc, 1, v);
        g.lift = _lerp(li, 0, v);
      }, curve: Curves.easeInOutCubic, tag: _tag);
    }
    audio.play('rack_back', jitter: .02);
    hap.rack();
    g.pump = 1;
    s.run(.16, (v) => g.pump = 1 - v, delay: .18).then((_) => audio.play('rack_fwd', jitter: .02));
    await presentShell(kind, g.pos, hold: .12, verdict: false);
  }

  /// Files the shell just shown on the loader's tray, newest first.
  void fileShell(int side, List<Offset> cells) {
    final mine = [for (final f in s.files[side]) f];
    final sh = s.shells.removeLast()..spent = true;
    s.files[side].insert(0, sh);
    while (s.files[side].length > cells.length) {
      s.files[side].removeLast();
    }
    _move(sh, .42, to: cells[0], scale: 1, lift: 0, angle: seatAngle(side), arc: .3).then((_) => audio.play('shell_drop', vol: .6, pan: _pan(cells[0])));
    for (final (i, f) in mine.indexed) {
      if (i + 1 < cells.length) _move(f, .3, to: cells[i + 1]);
    }
  }

  // ------------------------------------------------------------- wager

  /// Face-down slips, one per shell of the load, on both trays.
  Future<void> laySlips(int n) async {
    for (var i = 0; i < n; i++) {
      for (var p = 0; p < 2; p++) {
        final to = slotPos(p, i);
        final it = SlipActor(Shell.blank, seat(p, const Offset(500, 1300)), angle: seatAngle(p) + .6, scale: .4, alpha: 0, lift: 1);
        s.slips[p].add(it);
        _move(it, .2, to: to, angle: seatAngle(p), scale: .60, alpha: 1, lift: 0, curve: Curves.easeOutCubic);
      }
      audio.play('ui_card', vol: .7, jitter: .1);
      await s.wait(.06);
    }
    await s.wait(.16);
  }

  /// Turns slip [i] over on both trays.
  Future<void> turnSlip(int i, Shell what) async {
    audio.play('ui_card', vol: .8);
    await Future.wait([
      for (final side in s.slips)
        if (i < side.length) _turn(side[i]..face = what),
    ]);
  }

  Future<void> _turn(SlipActor it) => s.run(.24, (v) {
    it.flip = v;
    it.lift = sin(v * pi) * .4;
    it.scale = .60 * (1 + sin(v * pi) * .16);
  });

  Future<void> clearSlips() async {
    for (final side in s.slips) {
      for (final (i, it) in side.indexed) {
        _move(it, .26, to: it.pos + Offset(it.pos.dx < 500 ? -700 : 700, 0), curve: Curves.easeInCubic, delay: i * .015);
      }
    }
    await s.wait(.34);
    for (final side in s.slips) {
      side.clear();
    }
  }

  /// [k] triggers endured so far: the room closes in with every one, from what
  /// the lamp gave before the first, [rest].
  void tighten(int k, int of, {required double rest}) {
    s
      ..zoomTo = 1 + .10 * k / max(1, of)
      ..lampBase = rest * (1 - .6 * k / max(1, of));
  }

  /// Works the pump with the barrel still on somebody.
  Future<void> cycleAimed(Shell spent) async {
    audio.play('rack_back', jitter: .02);
    hap.rack();
    s.gun.recoil = .16;
    throwHull(spent);
    await s.wait(.15);
    audio.play('rack_fwd', jitter: .02);
    s.gun.recoil = -.08;
    await s.wait(.12);
  }

  /// The bidder made it: slowly, the gun remembers who doubted.
  Future<void> turnOn(int target) async {
    final g = s.gun, a0 = g.angle, d = turnDelta(a0, aimAngle(target)), z = s.zoom;
    audio.hush(true);
    // At this rate the ring stops with the gun, one second later.
    audio.play('spin_ring', rate: .48, jitter: 0);
    s.fuseAngle = aimAngle(target);
    await s.run(1.0, (v) {
      g.angle = a0 + d * v;
      g.aim = 1;
      g.lift = 1;
      g.scale = 1.12;
      s.fuse = v;
      s.focus = .5 + .5 * v;
      s.zoomTo = _lerp(z, 1.08, v);
      s.panTo = s.dir(aimAngle(target)) * 36 * v;
    }, curve: Curves.easeInOutCubic, tag: _tag);
  }

  /// Blanks nobody asked for, spat out in a row.
  Future<void> spit(int n, void Function(int i) onShell) async {
    for (var i = 0; i < n; i++) {
      audio.play('click_empty', vol: .4, rate: 1.1 + i * .06);
      audio.play('rack_fwd', vol: .46, rate: 1.3);
      hap.dryClick();
      s.gun.recoil = .1;
      throwHull(Shell.blank);
      onShell(i);
      await s.wait(.17);
    }
  }
}
