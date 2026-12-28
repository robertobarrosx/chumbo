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

  /// The bottle is shaken twice, and a tablet jumps out of it onto the wick.
  Future<void> useAspirin(ItemActor it, int side) async {
    final cold = s.firstOut(side), wick = cold == null ? seat(side, const Offset(500, 1960)) : s.wickOf(cold);
    audio.play('use_aspirin', jitter: 0);
    await _move(it, .22, to: seat(side, const Offset(470, 1690)), scale: 2.1, angle: it.angle - .3);
    final at = it.pos, a = it.angle;
    for (final t in const [.02, .13]) {
      s.wait(t).then((_) => hap.tick());
    }
    await s.run(.24, (v) {
      final shake = sin(v * pi * 4);
      it
        ..angle = a + shake * .10
        ..pos = at + _rot(Offset(0, -shake * 16), seatAngle(side));
    });
    final pill = PropActor('pill', pillSize, it.pos + _rot(bottleMouth * it.scale, it.angle), angle: a, scale: 1.15, lift: .5, above: true);
    s.props.add(pill);
    _vanish(it, t: .3);
    await _move(pill, .28, to: wick, scale: .7, lift: .1, angle: a + 7, curve: Curves.easeInOutSine, arc: .9);
    s.props.remove(pill);
    hap.tap();
    s
      ..puff(wick, size: 130, life: .9, density: .35)
      ..embers(wick, 9, 60);
    _spot(wick, const Color(0xFFFF9A3C), 1.4);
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

  /// A vest goes up at the free end of the rail and minds the candles. Two
  /// knuckles on the iron: it will have to do.
  Future<void> useVest(ItemActor it, int side) async {
    final to = vestPos(side);
    await _move(it, .34, to: to, scale: 1.4, lift: .7, arc: .4);
    s.held = null;
    final vest = s.vests[side] = PropActor('vest_up', vestSize, to, angle: seatAngle(side), scale: 1.25, lift: .4);
    s.props.add(vest);
    audio.play('vest_up', jitter: 0);
    await _move(vest, .15, scale: 1, lift: 0, curve: Curves.easeInCubic);
    hap.tap();
    s.puff(to, size: 200, life: .9, density: .2);
    _spot(to, const Color(0xFFFFE3A6), 1.6);
    _flare(side);
    // The end of the rail is a dark corner, and both people have to see at any
    // time that somebody is under its protection.
    s.run(.9, (v) => vest.glow = _vestGlow * v, delay: .1);
    for (final t in const [.15, .27]) {
      s.run(.10, (v) => vest.scale = 1 - .06 * sin(v * pi), delay: t);
      s.wait(t).then((_) => hap.tick());
    }
    await s.wait(.3);
  }

  static const _vestGlow = .95;

  /// Every flame of [side] stands up for a moment.
  void _flare(int side) {
    for (final c in s.candles[side]) {
      if (c.power > .5) s.run(.7, (v) => c.power = 1 + .45 * sin(v * pi));
    }
  }

  /// With the barrel on who wears one, a vest leaves the end of the rail and
  /// stands before the candles: that is where the shell will come, and what both
  /// people are looking at. Any other goes back to its place.
  void vestGuards(int? target, {double t = .3}) {
    for (final (side, it) in s.vests.indexed) {
      if (it == null || it.above == (side == target)) continue;
      final up = side == target, to = up ? vestGuard(side) : vestPos(side);
      it.above = up;
      final there = _move(it, t, to: to, scale: up ? vestGuardScale : 1, lift: up ? .35 : 0, arc: .3, curve: up ? const Cubic(.25, .45, .75, .8) : Curves.easeOutCubic, tag: _guard);
      if (up) audio.play('item_pick', vol: .7, rate: .8);
      if (up) there.then((_) => _plants(it, side));
    }
  }

  /// All that iron comes to rest, if it is still wanted there.
  void _plants(PropActor it, int side) {
    if (!it.above || s.vests[side] != it) return;
    hap.tap();
    s
      ..puff(it.pos + seat(side, const Offset(500, 1181)) - tableCenter, size: 230, life: .9, density: .3)
      ..run(.24, (v) => it.scale = vestGuardScale * (1 - .09 * sin(v * pi) * (1 - v)), tag: _guard);
  }

  static const _guard = 'guard';

  PropActor? _vestLeaves(int side) {
    final it = s.vests[side];
    s.vests[side] = null;
    s.stop(_guard);
    return it;
  }

  /// What a shell does to it, before anybody can hear again: the iron caves in,
  /// and the whole thing is thrown at the person behind it and up, towards
  /// whoever looks from above.
  void _vestStruck(int side) {
    final it = s.vests[side];
    if (it == null) return;
    s.stop(_guard);
    audio.play('vest_hit');
    final at = it.pos, a = it.angle, size = it.scale, lid = at + _rot(vestLid * size, a);
    it
      ..sprite = 'vest_shot'
      ..above = true;
    s
      ..sparks(lid, seatAngle(side) - pi / 2, 30, spread: 2.6, speed: 820)
      ..puff(lid, size: 230, life: 1.6, density: .4);
    s.run(.5, (v) {
      it
        ..pos = at + _rot(const Offset(-14, 40), a) * v
        ..angle = a - .16 * v
        ..scale = _lerp(size, 1.66, v)
        ..lift = _lerp(.35, 1, v)
        ..glow = 1.6 - .8 * v;
    }, curve: Curves.easeOutCubic);
    // The rims of the holes go on burning, less and less, in a room whose lamp
    // has just died.
    s.run(1.9, (v) {
      final left = (1 - v) * (1 - v);
      it.embers = 2.8 * left;
      s
        ..spot = it.pos
        ..spotColor = const Color(0xFFFF7A2E)
        ..spotPower = .9 * left;
    });
  }

  /// It got the shell in the place of a candle. One look at the holes, with every
  /// flame still there, and it goes over the edge of the table.
  Future<void> vestHolds(int side) async {
    final it = _vestLeaves(side);
    if (it == null) return;
    hap.tap();
    _flare(side);
    s.embers(it.pos, 8, 50);
    await s.wait(.34);
    audio.play('vest_drop');
    _overTheEdge(it, side);
    await s.wait(.36);
  }

  /// A blank, and the fright of it: a buckle gives, and the iron comes off.
  Future<void> vestFalls(int side) async {
    final it = _vestLeaves(side);
    if (it == null) return;
    audio.play('vest_fall', jitter: 0);
    final a = it.angle, lid = PropActor('vest_lid', lidSize, it.pos + _rot(vestLid * it.scale, a), angle: a, scale: it.scale, lift: .3, above: true);
    it
      ..sprite = 'vest_limp'
      ..above = true;
    s.props.add(lid);
    s.run(.9, (v) => it.glow = lid.glow = _lerp(1.1, .3, v));
    _move(it, .22, angle: a - .10, scale: it.scale * .95, curve: Curves.easeOut);
    _lidSpins(lid, side);
    _overTheEdge(it, side, delay: .8);
    await s.wait(.5);
  }

  /// It lands at .109, again at .218, and spins itself to rest, faster and
  /// flatter, as stove lids do on a kitchen floor.
  Future<void> _lidSpins(PropActor lid, int side) async {
    final floor = seat(side, const Offset(232, 1846)), a = lid.angle;
    await _move(lid, .109, to: Offset.lerp(lid.pos, floor, .62), lift: 0, curve: Curves.easeInQuad);
    hap.tick();
    await _move(lid, .109, to: floor, arc: .18, curve: Curves.linear);
    hap.tick();
    await s.run(.73, (v) {
      final left = (1 - v) * (1 - v);
      lid
        ..angle = a + 9 * v + 14 * v * v * v
        ..squash = 1 - .42 * left
        ..pos = floor + s.dir(lid.angle) * 6 * left;
    });
    lid.squash = 1;
    hap.tap();
    await _overTheEdge(lid, side, delay: .3);
  }

  /// Nobody needs it any more: off the table, on the side of who wore it.
  Future<void> _overTheEdge(PropActor it, int side, {double delay = 0}) async {
    _move(it, .2, alpha: 0, delay: delay + .26);
    await _move(it, .46, to: seat(side, const Offset(330, 2330)), angle: it.angle - .9, scale: 1.1, lift: 0, curve: Curves.easeInCubic, delay: delay);
    s.props.remove(it);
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
