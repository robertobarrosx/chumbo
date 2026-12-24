part of 'choreography.dart';

/// One short scene per item. A whole use takes about a second and a half: the
/// next touch is accepted as soon as the point has been made, and what is left
/// of the motion finishes on its own.
extension ItemScenes on Choreography {
  Offset _hold(int side) => seat(side, const Offset(500, 1392));

  /// Takes an item out of its cell. [user] differs from [owner] when stolen.
  Future<ItemActor> pick(int owner, int slot, int user) async {
    final it = s.items[owner][slot]!;
    s.items[owner][slot] = null;
    s.held = it;
    it.glow = 0;
    audio.play('item_pick', vol: .9, pan: _pan(it.pos));
    hap.tap();
    final own = owner == user;
    await _move(it, own ? .26 : .42, to: _hold(user), angle: it.angle + turnDelta(it.angle, seatAngle(user)), scale: 1.75, lift: 1, curve: Curves.easeInOutCubic, arc: own ? .2 : .7);
    return it;
  }

  Future<void> _vanish(ItemActor it, {double t = .25}) async {
    s.puff(it.pos, size: 380, life: 1.2, density: .4);
    await _move(it, t, scale: it.scale * .7, alpha: 0, lift: .2, curve: Curves.easeIn);
    if (s.held == it) s.held = null;
  }

  Offset get _port => s.gun.pos + _rot(const Offset(-26, -20), s.gun.angle);

  void _spot(Offset at, Color c, double power) => s
    ..spot = at
    ..spotColor = c
    ..spotPower = power;

  /// Private: the table only sees somebody looking into the chamber.
  Future<void> useMagnifier(ItemActor it, int side) async {
    await _move(it, .32, to: _port + const Offset(10, 20), scale: 1.9);
    audio.play('use_magnifier');
    _spot(_port, const Color(0xFFFFE2B0), 1.1);
    await s.wait(.3);
    await _toEye(it, side);
  }

  /// What was learnt goes to the peephole of whoever learnt it.
  Future<void> _toEye(ItemActor it, int side) async {
    await _move(it, .3, to: seat(side, eyeDisc), scale: .4, alpha: .2, curve: Curves.easeInCubic);
    s.held = null;
    _spot(seat(side, eyeDisc), const Color(0xFFFFD9A0), 1.2);
    audio.play('peek_open', vol: .8);
  }

  Future<void> useDrink(ItemActor it, int side) async {
    audio.play('use_drink');
    await _move(it, .26, to: seat(side, const Offset(500, 1700)), scale: 2.1, angle: it.angle - .5);
    await s.run(.45, (v) => it.scale = 2.1 + sin(v * pi * 3) * .05);
    hap.tap();
    _vanish(it, t: .2);
    _spot(seat(side, const Offset(500, 2011)), const Color(0xFFFF9A3C), 1.4);
    await gainCandles(side, 1);
  }

  Future<void> usePliers(ItemActor it, Shell kind) async {
    await _move(it, .24, to: _port + const Offset(0, 10), scale: 1.6);
    audio.play('use_pliers');
    final a = it.angle;
    await s.run(.32, (v) {
      it.angle = a + sin(v * pi * 4) * .22 * (1 - v);
      s.gun.pos = tableCenter + Offset(sin(v * 60) * 4 * (1 - v), 0);
    });
    s.gun.pos = tableCenter;
    hap.rack();
    audio.play('rack_back');
    s.gun.pump = 1;
    s.run(.2, (v) => s.gun.pump = 1 - v, delay: .16);
    _vanish(it);
    await presentShell(kind, _port, hold: .42);
    final sh = s.shells.last, to = hullRest(_hulls++, s.rng);
    // The rest of the fall belongs to nobody's time.
    _move(sh, .4, to: to, scale: .82, lift: 0, angle: 5 + s.rng.nextDouble() * 3, arc: .5, curve: Curves.easeInOut).then((_) {
      sh.spent = true;
      audio.play('shell_drop', vol: .8, pan: _pan(to));
    });
  }

  /// Holds a shell up where both can read it. It stays there, on top.
  Future<void> presentShell(Shell kind, Offset from, {double hold = .6, bool verdict = true}) async {
    final sh = ShellActor(kind, from, angle: 0, scale: .9, lift: 1);
    s.shells.add(sh);
    await _move(sh, .28, to: tableCenter, scale: 2.7, curve: Curves.easeOutBack);
    if (verdict) audio.play(kind == Shell.live ? 'bad' : 'good', vol: .5);
    await s.wait(hold);
  }

  Future<void> useSaw(ItemActor it) async {
    final g = s.gun, cut = g.pos + _rot(sawCut, g.angle);
    await _move(it, .26, to: cut, scale: 1.7, angle: g.angle + pi / 2);
    audio.play('use_saw', jitter: 0, rate: 1.15);
    hap.saw();
    final along = s.dir(g.angle + pi / 2);
    await s.run(.82, (v) {
      it.pos = cut + along * sin(v * pi * 5) * 34;
      g.heat = v * 1.6;
      if (s.rng.nextDouble() < .7) s.sparks(cut, g.angle + pi / 2 + (sin(v * pi * 5) > 0 ? 0 : pi), 3, spread: .9, speed: 620);
    });
    _dropBarrel();
    _vanish(it);
    await s.wait(.2);
  }

  void _dropBarrel() {
    final g = s.gun;
    g
      ..sawed = true
      ..heat = 1.8;
    s.trauma = .4;
    hap.clunk();
    final b = Actor(g.pos + _rot(sawCut + const Offset(62, 0), g.angle), angle: g.angle, lift: .6);
    s.barrel = b;
    _move(b, .55, to: b.pos + _rot(const Offset(150, 190), g.angle), angle: b.angle + 1.9, alpha: 0, curve: Curves.easeIn).then((_) => s.barrel = null);
  }

  /// The house itself cuts the barrel: one stroke, no hands.
  Future<void> houseCut() async {
    if (s.gun.sawed) return;
    final g = s.gun, cut = g.pos + _rot(sawCut, g.angle);
    audio.play('use_saw', jitter: 0, rate: 1.7, vol: .8);
    hap.saw();
    await s.run(.55, (v) {
      g.heat = v * 1.8;
      s.sparks(cut, g.angle + pi / 2 + (s.rng.nextBool() ? 0 : pi), 3, spread: 1, speed: 700);
    });
    _dropBarrel();
    await s.wait(.15);
  }

  Future<void> useCuffs(ItemActor it, int rivalSide) async {
    final to = seat(rivalSide, const Offset(500, 1745));
    await _move(it, .36, to: to, scale: 2, angle: it.angle + pi, arc: .6);
    s.held = null;
    await irons(rivalSide);
  }

  /// Half of it: they have fallen over the tray and lie there open.
  static const ironsOpen = .5;

  /// Irons fall over the tray of [side] and snap shut, or shut the ones that lay
  /// there. [open]: they wait, for somebody who still has this turn to play.
  Future<void> irons(int side, {bool open = false}) async {
    final from = s.cuffs[side], to = open ? ironsOpen : 1.0;
    if (from >= to) return;
    final sound = audio.play('use_cuffs', skip: from * .36);
    if (open) {
      s.wait(.2).then((_) => audio.stop(sound, fade: .12));
      hap.clunk();
    } else if (from > 0) {
      hap.clunk();
    } else {
      hap.cuffs();
    }
    await s.run(.36 * (to - from), (v) => s.cuffs[side] = _lerp(from, to, v));
    s.trauma = max(s.trauma, open ? .22 : .38);
    if (!open) s.sparks(seat(side, const Offset(500, 1745)), 0, 16, spread: 6.2, speed: 520);
    await s.wait(.25);
  }

  /// A saint stands up at the free end of the rail and minds the candles.
  Future<void> useSaint(ItemActor it, int side) async {
    final to = saintPos(side);
    await _move(it, .34, to: to, scale: 1.4, lift: .7, arc: .4);
    s.held = null;
    final saint = s.saints[side] = PropActor('saint_up', saintSize, to, angle: seatAngle(side), scale: 1.25, lift: .4);
    s.props.add(saint);
    audio.play('saint_up');
    await _move(saint, .15, scale: 1, lift: 0, curve: Curves.easeInCubic);
    hap.tap();
    s.puff(to, size: 200, life: .9, density: .2);
    _spot(to, const Color(0xFFFFE3A6), 1.6);
    for (final c in s.candles[side]) {
      if (c.power > .5) s.run(.7, (v) => c.power = 1 + .45 * sin(v * pi));
    }
    // The end of the rail is a dark corner, and both people have to see at any
    // time that somebody is under its protection.
    s.run(.9, (v) => saint.glow = _saintGlow * v, delay: .1);
    await s.wait(.3);
  }

  static const _saintGlow = .55;

  PropActor? _saintLeaves(int side) {
    final it = s.saints[side];
    s.saints[side] = null;
    return it;
  }

  /// It got the shell in the place of a candle, and burns for it.
  Future<void> saintBurns(int side) async {
    final it = _saintLeaves(side);
    if (it == null) return;
    audio.play('saint_burn');
    hap.snuff();
    s.run(1.3, (v) {
      it
        ..burn = v
        ..glow = 1.6 * sin(v * pi);
      if (s.rng.nextDouble() < .55) s.embers(it.pos + _rot(Offset(0, 80 - 160 * v), it.angle), 1, 60);
    }).then((_) {
      s.props.remove(it);
      s.puff(it.pos, size: 260, life: 1.6, density: .4);
    });
    await s.wait(.7);
  }

  /// A blank only knocked it down.
  Future<void> saintFalls(int side) async {
    final it = _saintLeaves(side);
    if (it == null) return;
    audio.play('saint_fall');
    s.run(.3, (v) => it.glow = _saintGlow * (1 - v));
    await _move(it, .3, angle: it.angle + 1.35, to: it.pos + _rot(const Offset(44, 40), it.angle), scale: .92, curve: Curves.bounceOut);
    hap.tap();
    _move(it, .5, alpha: 0, delay: .5).then((_) => s.props.remove(it));
    await s.wait(.2);
  }

  Future<void> breakCuffs(int side) async {
    final at = seat(side, const Offset(500, 1745));
    audio.play('use_cuffs', rate: 1.25, vol: .8);
    hap.cuffs();
    s.sparks(at, 0, 30, spread: 6.2, speed: 760);
    s.trauma = max(s.trauma, .35);
    final from = s.cuffs[side];
    await s.run(.3, (v) => s.cuffs[side] = from * (1 - v), curve: Curves.easeIn);
    s.cuffs[side] = 0;
  }

  Future<void> useCoin(ItemActor it, int side) async {
    it.flip = .001;
    audio.play('use_coin', jitter: 0);
    hap.tick();
    const turns = 9.0;
    final from = it.pos;
    await s.run(.86, (v) {
      it.flip = max(.001, Curves.easeOut.transform(v) * turns);
      it.pos = Offset.lerp(from, tableCenter, v)! + Offset(0, (side == 0 ? -1 : 1) * sin(v * pi) * 90);
      it.scale = 1.4 + sin(v * pi) * 1.3;
      it.lift = .3 + sin(v * pi) * 1.2;
    });
    it.flip = turns;
    hap.clunk();
    s.trauma = .25;
    _spot(tableCenter, const Color(0xFFBFD8FF), 2);
    s.embers(tableCenter, 18, 200);
    await s.wait(.22);
    _vanish(it);
    await s.wait(.12);
  }
}
