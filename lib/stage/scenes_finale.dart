part of 'choreography.dart';

/// What belongs to the end of a night and to nothing else: the two flames left to
/// light the table, and the last shot.
extension FinaleScenes on Choreography {
  /// One candle on each side, and the next live shell ends it. The bulb gives up,
  /// and the two flames stand up to do its work.
  Future<void> vigil() async {
    final l = s.lamp, f = s.fill;
    s.stop(Choreography._lamp);
    audio.play('lure', vol: .6, rate: .6, jitter: 0);
    hap.tick();
    s.kickLamp(const Offset(420, -160));
    // Gasps of the filament, each one shorter than the last.
    await s.run(1.7, (v) {
      s
        ..lamp = l * switch (v) { < .12 => 1, < .20 => .1, < .36 => .8, < .46 => .05, < .55 => .45, < .68 => .03, < .73 => .2, _ => 0 }
        ..fill = _lerp(f, Choreography.nightFill, v)
        ..cower = .7 * v;
    }, tag: Choreography._lamp);
    await s.wait(.4);
    for (final side in const [0, 1]) {
      if (s.lastLit(side) case final c?) s.embers(c.base, 12, 40);
    }
    audio.play('candle_lit', vol: .9, rate: .78, jitter: 0);
    hap.tap();
    lampTo(t: 1.3);
    await s.run(1.3, (v) {
      s
        ..vigil = v
        ..cower = .7 * (1 - v);
    }, curve: Curves.easeOutCubic);
  }

  /// Somebody has got a candle back: the bulb thinks better of it.
  Future<void> vigilOver() async {
    final f = s.fill;
    lampOn(t: 1.1);
    await s.run(1.1, (v) {
      s
        ..vigil = 1 - v
        ..fill = _lerp(f, 1, v);
    });
  }

  /// The shot that ends a match. For one long look the table hangs in its light,
  /// every shadow thrown away from the muzzle. Then time comes back and takes the
  /// flame with it, and one side is all there is.
  Future<void> fireLast(int target, {required int damage}) async {
    final aim = aimAngle(target), calm = s.calmFlashes;
    s
      ..stop(Choreography._lamp)
      ..stop('shade');
    audio
      ..play('shot_last', jitter: 0)
      ..deafen();
    hap.blast(heavy: true);
    s
      ..fuse = 0
      ..focus = 0
      ..cower = 0
      ..lamp = 0
      ..fill = .12
      ..zoom = 1.2
      ..zoomTo = 1.08
      ..panTo = s.dir(aim) * 40
      ..castFrom = s.muzzlePos
      ..fire(angle: aim, heavy: true)
      ..impact(target, heavy: true)
      ..muzzle = calm ? .8 : 2.2
      ..sway = 1
      ..timeScale = .04;
    s.blood[target] = 1;
    s.dark[0] = s.dark[1] = 0;
    s.run(.026, (_) {}).then((_) => s.run(.5, (v) => s.timeScale = _lerp(.04, 1, v)));
    if (!calm) {
      s.run(.012, (v) => s.white = .95 * (1 - v) * (1 - v));
      s.run(.34, (v) => s.grey = .5 * (1 - v));
    }
    s.run(4.2, (v) => s.blood[target] = 1 - v, curve: Curves.easeInCubic);
    s.run(3, (v) => s.sway = 1 - v);
    s.run(.3, (v) => s.dark[target] = .9 * v, delay: .08, tag: 'shade');
    await s.wait(.045);
    for (var i = 0; i < damage; i++) {
      if (s.candles[target].where((c) => c.power > .5 && !_torn.contains(c)).lastOrNull case final c?) _tear(c);
      await s.wait(.05);
    }
    await s.wait(.6);
    _torn.clear();
    s
      ..castFrom = null
      ..zoomTo = 1
      ..panTo = Offset.zero;
  }

  /// A match can end without a shot too: over a blank handed back, or a word that
  /// never came. It is the breath that takes any candle, in no hurry this time,
  /// against flames that will not go.
  Future<void> lastBreath(int side) async {
    final mine = s.candles[side].where((c) => c.power > .5).toList(), l = s.lamp, f = s.fill;
    s
      ..stop(Choreography._lamp)
      ..stop('shade');
    audio.still(true, within: .5);
    await s.wait(.8);
    audio.play('breath_last', jitter: 0);
    hap.tick();
    await s.run(2.6, (v) {
      s
        ..lamp = l * (1 - v)
        ..fill = _lerp(f, .2, v);
      for (final c in mine) {
        // Down, up again, further down, nearly up, and gone.
        final fight = cos(v * 4.5 * pi);
        c
          ..power = (1 - v * v) * (.62 + .38 * fight)
          ..wind = _outward(c) * (.9 - .7 * fight);
      }
    }, tag: Choreography._lamp);
    audio.play('candle_out', vol: 1, pan: _pan(seat(side, const Offset(500, 2011))), jitter: 0);
    hap.snuff();
    for (final c in mine) {
      s.embers(c.base, 10, 30);
      c
        ..power = 0
        ..smoke = 1;
    }
    s.run(.5, (v) => s.dark[side] = .9 * v, tag: 'shade');
    await s.wait(1.2);
  }

  /// The way out of the table for the flame of [c].
  double _outward(CandleActor c) => (c.base.dx - 500) * (c.player == 0 ? 1 : -1) < 0 ? -1 : 1;

  /// The blast takes a flame off its wick.
  void _tear(CandleActor c) {
    _torn.add(c);
    final way = _outward(c) * 1.6;
    s.run(.26, (v) {
      c
        ..power = v < .2 ? 1 + v * 3 : 1.6 * (1 - (v - .2) / .8)
        ..wind = way * min(1, v * 6);
    }).then((_) {
      audio.play('candle_out', vol: .8, pan: _pan(c.base), jitter: .04);
      hap.snuff();
      s.embers(c.base, 16, 30);
      c
        ..power = 0
        ..smoke = 1;
    });
  }
}
