part of 'choreography.dart';

/// A letter of the house on the table: `docs/CARTAS.md`, section 2.
extension LetterScenes on Choreography {

  PropActor get _letter => s.props.firstWhere((p) => p.sprite.startsWith('env'));

  /// Somebody knocks from under the table, and the drawer lets a letter out.
  Future<void> letterComes() async {
    lampTo(t: .8, k: .5);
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
    final env = PropActor('env', s.assets.frame('env', const Size(576, 720)), Offset(left ? 1330 : -330, 1190), angle: left ? .8 : -.8, lift: .25);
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
    final open = PropActor('env_open', env.size, env.pos, angle: env.angle, cols: 4, rows: 2);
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
  /// until there are [n].
  Future<void> nailTacks(int n) async {
    while (s.tacks < n) {
      final at = s.gun.pos + _rot(onGun(tackPlaces[s.tacks]), s.gun.angle);
      s
        ..tacks += 1
        ..tackUp = 1;
      await s.run(.12, (v) => s.tackUp = 1 - v, curve: Curves.easeInCubic);
      audio.play('tack', pan: _pan(at), jitter: .04);
      hap.clunk();
      s
        ..trauma = max(s.trauma, .24)
        ..knock(at, .6)
        ..sparks(at, 0, 8, spread: 2 * pi, speed: 420)
        ..run(.8, (v) => s.tackHot = 1 - v, tag: 'hot tack');
      await s.wait(.3);
    }
    s.assets.nail(n).ignore();
  }

  /// The light dies on one table and comes back on another.
  Future<void> tableTurns(Mood mood) async {
    await s.wait(.35);
    audio.play('candle_out', vol: .8, rate: .7);
    hap.snuff();
    await lampOff(t: .1);
    final f = s.fill;
    await s.run(.35, (v) => s.fill = f * (1 - v));
    s.mood = mood;
    await s.wait(.5);
    audio.play('table_creak', rate: .8);
    hap.clunk();
    s
      ..trauma = max(s.trauma, .35)
      ..run(1.2, (v) => s.fill = f * v);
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
