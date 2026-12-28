part of 'choreography.dart';

/// The items for two people. `SticksDuel`, `RopeTug` and `EyesShut` keep the
/// time and the score; here is what they look, sound and feel like.
extension DuoScenes on Choreography {
  // ------------------------------------------------------------- sticks

  /// The box comes to the middle, its drawer stops at .43 s and two matches
  /// slide over to each person.
  Future<void> openBox(ItemActor box) async {
    audio.play('use_sticks', jitter: 0);
    _gunAside();
    await _move(box, .28, to: tableCenter, scale: 2.1, lift: .9, curve: Curves.easeInOutCubic);
    final a = box.angle;
    s.run(.22, (v) => box.angle = a + sin(v * pi * 5) * .13 * (1 - v));
    await s.wait(.15);
    for (final (i, side) in const [0, 1, 0, 1].indexed) {
      final x = 440.0 + (i ~/ 2) * 120;
      final k = StickActor(side, tableCenter, angle: aimAngle(1 - side) + (i.isEven ? .5 : -.5), scale: .5, alpha: 0, lift: .9);
      s.sticks.add(k);
      _move(k, .15, to: seat(side, Offset(x, 1476)), angle: aimAngle(1 - side) + (x - 500) / 700, scale: 1.05, alpha: 1, lift: 0, curve: Curves.easeOutCubic).then((_) {
        hap.tap();
        // Under the slate, where nobody sees how many are taken.
        return _move(k, .24, to: seat(side, Offset(x, 1640)), alpha: 0, curve: Curves.easeInCubic, delay: .1);
      }).then((_) => s.sticks.remove(k));
      await s.wait(.045);
    }
  }

  /// The table counts: the box jumps with every knock.
  void knocked() {
    hap.clunk();
    s
      ..trauma = max(s.trauma, .24)
      ..kickLamp(const Offset(0, 40));
    s.gust(tableCenter, .35);
    if (s.held case final box?) {
      final k = box.scale;
      s.run(.2, (v) {
        box.lift = .4 + sin(v * pi) * .9;
        box.scale = k * (1 + sin(v * pi) * .09);
      });
    }
  }

  /// A match strikes out from under each finger towards the middle, where its
  /// owner is plain to see, and they line up to be added. [tips] by side, in
  /// table coordinates; null comes out of the box.
  Future<void> countSticks(List<List<Offset?>> tips) async {
    final box = s.held, away = s.gun.pos.dx < 500 ? 1 : -1;
    final from = box?.pos ?? tableCenter;
    if (box != null) _move(box, .3, to: Offset(500 + away * 372, 1111), scale: .95, lift: .1);
    final all = [
      for (final side in const [0, 1])
        for (final at in tips[side]) (side, at ?? from),
    ];
    for (final (i, (side, at)) in all.indexed) {
      final way = (tableCenter - at).distance < 60 ? aimAngle(1 - side) : (tableCenter - at).direction;
      final k = StickActor(side, at, angle: way, scale: .25, alpha: 0, lift: .7);
      s.sticks.add(k);
      final to = tableCenter + Offset((i - (all.length - 1) / 2) * 88, side == 0 ? 44 : -44);
      _move(k, .16, to: at + s.dir(way) * 170, scale: 1.3, alpha: 1, curve: Curves.easeOutCubic)
          .then((_) => _move(k, .34, to: to, angle: way + turnDelta(way, aimAngle(1 - side)), scale: 1.25, lift: 0, curve: Curves.easeInOutCubic, delay: .06 + i * .05))
          .then((_) {
        audio.play('item_deal', vol: .6, rate: 1.5, pan: _pan(to), jitter: .1);
        hap.tap();
      });
    }
    await s.wait(.68);
  }

  /// Odd: nothing changes hands, and all of it goes up in smoke.
  Future<void> burnSticks() async {
    final box = s.held;
    audio.play('fuse_lit', vol: .8);
    for (final k in s.sticks) {
      s.run(.6, (v) {
        k.flame = sin(min(1, v * 1.1) * pi) * .9;
        k.burnt = v;
      }, delay: s.rng.nextDouble() * .08);
    }
    if (box != null) {
      s.run(.6, (v) {
        box.alpha = 1 - v * v;
        box.scale = .95 - .12 * v;
        if (s.rng.nextDouble() < .6) s.embers(box.pos, 2, 90);
      });
      s.puff(box.pos, size: 420, life: 1.8, density: .7);
    }
    _spot(box?.pos ?? tableCenter, const Color(0xFFFF8A3C), 1.4);
    await s.wait(.62);
    s.held = null;
    _dropSticks((k) => k.pos + const Offset(0, 0));
  }

  /// Nobody showed a finger: the box goes away with all that was in it.
  Future<void> shutSticks() async {
    _dropSticks((k) => k.pos);
    if (s.held case final box?) await _move(box, .3, scale: .4, alpha: 0, curve: Curves.easeInCubic);
    s.held = null;
    await gunHome();
  }

  /// Even: they catch together and lean over to whoever won.
  Future<void> winSticks(int side) async {
    audio.play('sticks_win', vol: 1.1, jitter: 0);
    for (final k in s.sticks) {
      s.run(.5, (v) => k.flame = Curves.easeOutBack.transform(v), delay: .15);
    }
    _spot(tableCenter, const Color(0xFFFFB45A), 2);
    hap.tap();
    if (s.held case final box?) _vanish(box, t: .3);
    await s.wait(.62);
    _dropSticks((k) => seat(side, const Offset(500, 1660)) + Offset(k.pos.dx - 500, 0) * .3);
  }

  void _dropSticks(Offset Function(StickActor k) to) {
    for (final k in s.sticks.toList()) {
      final f = k.flame;
      s.run(.3, (v) => k.flame = f * (1 - v), delay: .35);
      _move(k, .42, to: to(k), alpha: 0, curve: Curves.easeInCubic, delay: .35).then((_) => s.sticks.remove(k));
    }
  }

  /// The gun comes back from the edge of the table to where it rests.
  Future<void> gunHome() async {
    final g = s.gun;
    await _move(g, .3, to: tableCenter, angle: g.angle + turnDelta(g.angle, rest), scale: 1, lift: 0, tag: Choreography._aim);
    g.angle = rest;
    audio.play('gun_down', vol: .55);
    hap.tap();
  }

  /// The light goes over to the tray of [side], whose things stir: one of these
  /// is about to leave.
  void offer(int side) {
    shade(side, depth: .62);
    s.offered = side;
  }

  /// Chosen: the light comes back to [side].
  void withdraw(int side) {
    shade(side);
    s.offered = null;
    for (final it in s.items.expand((e) => e).nonNulls) {
      final g = it.glow;
      if (g > 0) s.run(.25, (v) => it.glow = g * (1 - v));
    }
  }

  /// An item won goes over to the tray of whoever won it.
  Future<void> changeTrays(int from, int slot, int to, int cell) async {
    final it = s.items[from][slot]!;
    s.items[from][slot] = null;
    s.items[to][cell] = it;
    it.glow = 0;
    audio.play('item_pick', vol: .9, pan: _pan(it.pos));
    hap.tap();
    final at = slotPos(to, cell);
    await _move(it, .52, to: at, angle: it.angle + turnDelta(it.angle, seatAngle(to)), scale: 1, lift: 0, arc: 1.1);
    audio.play('item_deal', vol: .9, pan: _pan(at));
    hap.tap();
    s
      ..trauma = max(s.trauma, .14)
      ..puff(at, size: 230, life: .9, density: .25);
  }

  /// Used up, with nothing to show for it.
  Future<void> spend(ItemActor it) => _vanish(it);

  // ------------------------------------------------------------- rope

  Offset get _knot => s.gun.pos + _rot(ropeKnot + Offset(s.rope?.slide ?? 0, 0), s.gun.angle) * s.gun.scale;

  /// The rope unrolls to both edges, goes round the stock and the knot bites at
  /// .85 s, with the gun already on the rival of [user].
  Future<void> tieRope(ItemActor it, int user) async {
    final g = s.gun;
    audio.play('use_rope', jitter: 0);
    await _move(it, .24, to: _knot, scale: 1.25, lift: .9, curve: Curves.easeInOutCubic);
    s.held = null;
    final r = s.rope = RopeActor();
    s.run(.36, (v) => r.out = v, curve: Curves.easeOutCubic);
    _move(g, .46, angle: g.angle + turnDelta(g.angle, restAngle(user) - pi / 2), lift: .12, curve: Curves.easeInOutCubic, tag: Choreography._aim);
    await s.wait(.38);
    await s.run(.22, (v) => r.knot = v, curve: Curves.easeInCubic);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .22)
      ..splinters(_knot, 5);
  }

  /// A hand takes the rope, or lets go of it.
  void taut(int side, bool held) {
    final r = s.rope;
    if (r == null) return;
    final from = r.slack[side], to = held ? .28 : 1.0;
    s.run(.18, (v) => r.slack[side] = _lerp(from, to, v), curve: Curves.easeOut, tag: ('slack', side));
    if (!held) return;
    r.jerk[side] = .7;
    audio.play('rope_tug', vol: .5, pan: 0);
    hap.tap();
  }

  /// JÁ: white, bang and shake in the same frame.
  void tugGo() {
    audio.play('rope_go', vol: 1.15, jitter: 0);
    audio.hush(true);
    hap.go();
    s
      ..white = s.calmFlashes ? 0 : 1.1
      ..trauma = .45
      ..zoomTo = 1.03;
    _spot(tableCenter, const Color(0xFFFFE2B0), s.calmFlashes ? 1 : 2.6);
    for (final side in const [0, 1]) {
      final r = s.rope, from = r?.slack[side] ?? 0;
      s.run(.12, (v) => r?.slack[side] = from * (1 - v), tag: ('slack', side));
    }
  }

  /// One finger down at [at]: it pulled, or it was one too many.
  void tugged(int side, bool strong, Offset at) {
    final r = s.rope;
    if (r == null) return;
    r.marks.add(PullMark(at, strong: strong));
    if (!strong) return;
    r.jerk[side] = max(r.jerk[side], 1);
    audio.play('rope_tug', vol: .6, pan: _pan(at), jitter: .07);
    s.trauma = max(s.trauma, .16);
  }

  /// How hard the rope works, 0..1. Loud next to the pulls, or a dozen of them
  /// a second would sound like a machine gun.
  void strain(double k) => audio.bed('rope_creak', .3 + .7 * min(1, k), t: .1);

  /// Strand [n] of three gives way and the knot jumps to [place] on the stock.
  /// The gun lurches [by] to [to], whose half of the rope is dragged tight while
  /// the other one falls loose: one look tells what happened, and to whom.
  void slip(int n, int to, double by, double place) {
    final r = s.rope;
    if (r == null) return;
    final k = min(1.0, by / .6), at = _knot, from = r.slide, d = -place * 120 - from;
    r.frayed = n;
    audio.play('rope_slip', vol: .8 + .3 * k, pan: _pan(seat(to, bigMark)));
    // Only the crack of it: the gun locking comes later in the same recording.
    final h = audio.play('rope_snap', vol: .3 + n * .08, rate: 1.7 - n * .12, jitter: .02);
    s.wait(.1).then((_) => audio.stop(h, fade: .04));
    hap.clunk();
    _spot(at, const Color(0xFFFFE2B0), s.calmFlashes ? .5 : 1.1);
    s.run(.24, (v) => r.slide = from + d * v, curve: Curves.easeOutBack);
    r.jerk[to] = 1.7 + .5 * k;
    s.run(.42, (v) => r.slack[1 - to] = 1.7 * (1 - v), curve: Curves.easeInCubic, tag: ('slack', 1 - to));
    s
      ..fibres(at, 14 + n * 6)
      ..puff(at, size: 260 + 120 * k, life: .8, density: .7)
      ..trauma = max(s.trauma, .32 + .12 * k)
      ..zoomTo = 1.03 + .015 * n;
  }

  void _letFly({double t = .55}) {
    final r = s.rope;
    if (r == null) return;
    s.run(t, (v) {
      r.loose[0] = r.loose[1] = v;
      r.knot = max(0, 1 - v * 3);
      r.alpha = 1 - ((v - .55) / .45).clamp(0, 1);
    }, curve: Curves.easeOut).then((_) {
      if (s.rope == r) s.rope = null;
    });
    s.splinters(_knot, 14);
  }

  /// It lets go at .05 s, and at .25 the gun is locked on [target].
  Future<void> ropeSnaps(int target) async {
    final g = s.gun, l = s.lamp;
    audio.bed('rope_creak', 0, t: .03);
    audio.play('rope_snap', vol: 1.15, jitter: 0);
    await s.wait(.05);
    _letFly();
    s
      ..trauma = .6
      ..zoomTo = 1.09
      ..panTo = s.dir(aimAngle(target)) * 40;
    final a0 = g.angle, d = turnDelta(a0, aimAngle(target));
    s.stop(Choreography._lamp);
    await s.run(.2, (v) {
      g.angle = a0 + d * v;
      g.aim = v;
      g.lift = v;
      g.scale = 1 + .12 * v;
      s.focus = v;
      s.lamp = l * (1 - .6 * v);
    }, curve: Curves.easeOutQuart, tag: Choreography._aim);
    hap.lock();
    s
      ..fuse = 1
      ..fuseAngle = aimAngle(target);
  }

  /// It was level: the rope tears, and the gun drops flat at .25 s with the
  /// shell still in it.
  Future<void> ropeBreaks() async {
    final g = s.gun;
    audio.bed('rope_creak', 0, t: .03);
    audio.play('rope_break', vol: 1.15, jitter: 0);
    await s.wait(.05);
    _letFly();
    s.trauma = .4;
    await _move(g, .2, angle: g.angle + turnDelta(g.angle, rest), lift: 0, arc: .7, curve: Curves.easeIn, tag: Choreography._aim);
    g.angle = rest;
    hap.clunk();
    s
      ..trauma = .5
      ..zoomTo = 1
      ..puff(tableCenter, size: 520, life: 1.4, density: .35);
    audio.hush(false);
    await s.wait(.5);
  }

  /// The rope slides off the table, if there is one.
  void ropeOff() {
    audio.bed('rope_creak', 0);
    if (s.rope == null) return;
    audio.play('cloth', vol: .7);
    _letFly(t: .7);
  }

  /// Nobody took it.
  Future<void> ropeFalls() async {
    ropeOff();
    await gunHome();
  }

  // ------------------------------------------------------------- blindfold

  /// The strip of cloth unrolls from the middle of the table and falls over the
  /// half of [side]: it has landed at .86 s.
  Future<void> dropCloth(ItemActor it, int side) async {
    audio.play('use_blindfold', jitter: 0);
    await _move(it, .34, to: seat(side, const Offset(500, 1230)), angle: it.angle + turnDelta(it.angle, seatAngle(side)), scale: 2, lift: 1, arc: .3);
    _move(it, .2, scale: 3, alpha: 0, curve: Curves.easeIn).then((_) => s.held = null);
    await s.run(.52, (v) => s.cloth[side] = v, curve: Curves.easeInCubic);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .2)
      ..gust(seat(side, const Offset(500, 1500)), .9);
  }

  /// The bell, felt by the finger that waits for it, and the cloth goes.
  Future<void> liftCloth(int side) async {
    audio.bed('blind_hush', 0);
    audio.play('blind_open', vol: 1.1, jitter: 0);
    hap.bell();
    await s.wait(.75);
    await s.run(.42, (v) => s.cloth[side] = 1 - v, curve: Curves.easeInOutCubic);
  }
}
