part of 'choreography.dart';

/// The one question on the house, once it has been answered, and the table it came
/// between: `flow_treat.dart`. From the answer to the light of that other table there are
/// three seconds.
extension TreatScenes on Choreography {
  /// Right, and the house leaves in the dark, and leaves them the two candles they came
  /// with: the lamp has to wait for the table it belongs to. Wrong, and it keeps both.
  Future<void> treatOver(bool right) async {
    if (!right) return houseOver(false);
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
    final f = s.fill, cups = s.cups.toList();
    lampOff(t: .2);
    s
      ..run(.3, (v) => s.fill = _lerp(f, .2, v))
      ..run(.4, (v) => [for (final c in cups) c.alpha = 1 - v]);
    await s.wait(.5);
    s.cups.clear();
    audio.play('pair_win', jitter: 0);
    hap.win();
    for (final c in [for (final side in s.candles) ...side.where((c) => c.power > .5)]) {
      s.run(1, (v) => c.power = 1 + sin(v * pi) * .8);
    }
    for (final side in const [0, 1]) {
      s.embers(seat(side, const Offset(500, 1900)), 24, 320);
    }
    _even(0, t: .6);
    _gunDown();
    await _putAway();
  }

  /// The light goes for a blink and comes back over the table where these two had been
  /// fighting, with [candles] for each: from the ones that still burn to the last, on both
  /// sides at once, and nobody is left in the dark this time. Unless [dark] says which side
  /// is: then only the other gets its own back, and everything is as they had left it.
  Future<void> treatLeaves(Mood mood, int candles, {int? dark}) async {
    final l = s.lamp, f = s.fill, blue = s.cups.toList();
    s
      ..stop('shade')
      ..stop(Choreography._lamp);
    for (final c in blue) {
      s.stop(c);
    }
    s.run(.2, (v) {
      s
        ..lamp = l * (1 - v)
        ..fill = _lerp(f, .03, v)
        ..cower = v;
      for (final c in blue) {
        c.power = min(c.power, 1 - v);
      }
    }, tag: Choreography._lamp);
    await s.wait(.24);
    s
      ..cups.clear()
      ..mood = mood
      ..dark.fillRange(0, 2, 0)
      ..setCandles(candles);
    // One of each row stands where the only one they had stood.
    final still = 2 - (6 - candles) ~/ 2, order = [for (var i = 0; i < candles; i++) i]..sort((a, b) => (a - still).abs().compareTo((b - still).abs()));
    if (dark == null) {
      for (final side in s.candles) {
        side[still].power = 1;
      }
      lampOn(t: 1);
    } else {
      lampTo(t: 1, k: .3);
    }
    s.run(1, (v) {
      s
        ..fill = _lerp(.03, dark == null ? 1 : .5, v)
        ..cower = max(0, 1 - v * 4);
      if (dark != null) s.dark[dark] = .86 * v;
    }, tag: 'shade');
    final wicks = [
      for (final i in order)
        for (final (side, row) in s.candles.indexed)
          if (side != dark && row[i].power == 0) row[i],
    ];
    for (final (n, c) in wicks.indexed) {
      audio.play('candle_lit', vol: .5, pan: _pan(c.base), rate: 1 + .3 * n / wicks.length, jitter: .04);
      hap.tap();
      s.light(c);
      await s.wait(min(.13, 1 / wicks.length));
    }
    await s.wait(.3);
  }
}
