part of 'choreography.dart';

/// A letter of the house on the table: `docs/CARTAS.md`, section 2.
extension LetterScenes on Choreography {

  PropActor get _letter => s.props.firstWhere((p) => p.sprite.startsWith('env'));

  /// A round is over and the table is bare. For a moment it asks nothing of anybody,
  /// and the lamp comes back to it: whoever knocks after that is heard.
  Future<void> lull() async {
    await s.wait(.6);
    lampTo(t: 1.1, k: .5);
    await s.wait(1.4);
  }

  /// Somebody knocks from under the table, and the drawer lets a letter out: [to] is whom it is for.
  Future<void> letterComes(Address to) async {
    final f = s.fill;
    lampTo(t: .8, k: .5);
    s.run(.8, (v) => s.fill = _lerp(f, 1, v));
    for (var i = 0; i < 3; i++) {
      audio.play('drawer_knock', vol: 1 - i * .08, jitter: .03);
      hap.clunk();
      s
        ..knock(tableCenter, .5)
        ..trauma = max(s.trauma, .16);
      await s.wait(i == 1 ? .42 : .24);
    }
    audio.play('drawer_open');
    // It comes from the edge the gun is not on, so from nobody's side.
    final left = cos(s.gun.angle) >= 0;
    _gunAside();
    await s.wait(.3);
    final env = PropActor('env', s.assets.frame('env', const Size(576, 720)), Offset(left ? 1330 : -330, 1190), angle: left ? .8 : -.8, lift: .25, address: to);
    final wax = s.seal = SealActor(env.pos, angle: env.angle, lift: env.lift);
    s.props.add(env);
    s.run(.85, (_) {
      wax
        ..pos = env.pos
        ..angle = env.angle
        ..lift = env.lift;
    });
    await _move(env, .8, to: tableCenter, angle: left ? .045 : -.045, lift: 0, curve: Curves.easeOutCubic);
    hap.tap();
    s
      ..trauma = max(s.trauma, .12)
      ..puff(tableCenter, size: 420, life: 1.1, density: .16);
    lampTo(t: .5, k: .8);
  }

  /// One more crack in the wax, [at] from 0 to 1.
  void waxGives(double at) {
    audio.play('wax_tick', vol: .5 + at * .4, rate: 1 + at * .25);
    at > .7 ? hap.clunk() : hap.tap();
    s
      ..trauma = max(s.trauma, .06 + at * .1)
      ..crumbs(tableCenter, 2);
  }

  /// The seal jumps in two and the letter opens.
  Future<void> sealBreaks() async {
    final wax = s.seal!, env = _letter;
    s.seal = null;
    audio.play('wax_break');
    hap.lock();
    s
      ..trauma = max(s.trauma, .42)
      ..knock(tableCenter, .8)
      ..crumbs(tableCenter, 26)
      ..kickLamp(const Offset(60, -30));
    for (final (name, to, turn) in const [('seal_l', Offset(-228, 62), -1.1), ('seal_r', Offset(236, -48), 1.3)]) {
      final half = PropActor(name, s.assets.frame(name, SealActor.frame), wax.pos, angle: wax.angle, above: true);
      s.props.add(half);
      _move(half, .5, to: wax.pos + to, angle: wax.angle + turn, arc: .55, curve: Curves.easeOutCubic).then((_) => half.above = false);
    }
    await s.wait(.32);
    audio.play('paper_open');
    final open = PropActor('env_open', env.size, env.pos, angle: env.angle, cols: 4, rows: 2, address: env.address);
    s.props
      ..remove(env)
      ..insert(0, open);
    await s.run(.4, (v) => open.frame = min(7, (v * 8).floor()));
  }

  /// Brass meets brass, on both sides of the ring at once.
  void plateLands() {
    hap.lock();
    s
      ..trauma = max(s.trauma, .36)
      ..knock(tableCenter, .9)
      ..kickLamp(const Offset(-40, 70));
    for (final side in const [0, 1]) {
      s.puff(seat(side, const Offset(500, 1560)), size: 460, life: 1.3, density: .16);
    }
  }

  /// The nicknames of the last match go into the stock of the gun, one blow each,
  /// until there are [n]. A tack is smaller than the head of a match: everybody leans
  /// over the wood for it, and is back before there is a mark to look for.
  Future<void> nailTacks(int n) async {
    final g = s.gun, fresh = n - s.tacks, t = min(1.0, 2 / max(1, fresh)), first = s.time + .3;
    if (fresh <= 0) return;
    lampTo(t: .3, k: .95);
    s
      ..zoomTo = 2.3
      ..panTo = (g.pos + _rot(onGun(stockPart.center), g.angle) - tableCenter) * .9
      ..run(.3, (v) => s.focus = .5 * v);
    for (var i = 0; i < fresh; i++) {
      await s.wait(first + .5 * t * i - s.time);
      final at = g.pos + _rot(onGun(tackPlaces[s.tacks]), g.angle);
      s
        ..tacks += 1
        ..tackUp = 1;
      // It is set on its point, waits for as long as a hammer goes up, and is in.
      await s.run(.15 * t, (v) => s.tackUp = 1 - .85 * v, curve: Curves.easeOutCubic);
      hap.tick();
      await s.wait(.11 * t);
      await s.run(.03, (v) => s.tackUp = .15 * (1 - v));
      audio.play('tack', pan: _pan(at), jitter: .04);
      hap.clunk();
      g.recoil = .035;
      s
        ..trauma = max(s.trauma, .32)
        ..knock(at, .8)
        ..puff(at, size: 90, life: .7, density: .3)
        ..sparks(at, 0, 12, spread: 2 * pi, speed: 300)
        ..run(.9, (v) => s.tackHot = 1 - v, tag: 'hot tack');
    }
    await s.wait(.35);
    final dim = s.focus;
    s
      ..zoomTo = 1
      ..panTo = Offset.zero
      ..run(.4, (v) => s.focus = dim * (1 - v))
      ..assets.nail(n).ignore();
    // What comes next is put on a table that lies still, or nearly.
    await s.wait(.3);
  }

  /// What a shot leaves on the side of whoever it hit, and not in the wood.
  static bool broken(Decal d) => !d.sprite.startsWith('decal_hole');

  /// The light dies on one table and comes back on another. When that one is [whole], the
  /// candles go too, and nobody has been left in the dark at it: whatever the last shot
  /// did is not there, and the gun lies on the leather, at [rest], as good as new.
  Future<void> tableTurns(Mood mood, {bool whole = false}) async {
    await s.wait(.35);
    audio.play('candle_out', vol: .8, rate: .7);
    hap.snuff();
    if (whole) s.candles.expand((side) => side).where((c) => c.power > 0).forEach(s.snuff);
    await lampOff(t: .1);
    final f = s.fill;
    await s.run(.35, (v) => s.fill = f * (1 - v));
    s.mood = mood;
    if (whole) {
      s
        ..stop('shade')
        ..stop(Choreography._aim)
        ..cower = 0
        ..vigil = 0
        ..fuse = 0
        ..focus = 0
        ..dark.fillRange(0, 2, 0)
        ..blood.fillRange(0, 2, 0)
        ..decals.removeWhere(broken);
      s.gun
        ..sawed = false
        ..heat = 0
        ..aim = 0
        ..pump = 0
        ..pos = tableCenter
        ..angle = rest
        ..scale = 1
        ..lift = 0;
      audio.play('gun_down', vol: .7);
    }
    await s.wait(.5);
    audio.play('table_creak', rate: .8);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .35)
      ..run(1.2, (v) => s.fill = (whole ? 1 : f) * v);
    await lampOn(t: 1.1);
  }

  /// Everything goes back into the drawer.
  Future<void> letterLeaves() async {
    audio.play('drawer_shut');
    final side = cos(s.gun.angle - pi / 2) >= 0 ? 1 : -1, all = s.props.where((p) => p.sprite.startsWith('env') || p.sprite.startsWith('seal')).toList();
    for (final p in all) {
      _move(p, .5, to: p.pos + Offset(side * 940, 90), angle: p.angle + side * .5, lift: .1, curve: Curves.easeInCubic);
    }
    await s.wait(.5);
    hap.clunk();
    s.trauma = max(s.trauma, .14);
    s.props.removeWhere(all.contains);
    lampTo(t: .5);
    await gunHome();
  }
}
