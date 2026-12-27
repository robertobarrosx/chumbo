import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The last candle of a match, through the real director: what it does to the
/// table, and the two ways it ends. When it comes is in `test/game`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const deciding = {Phase.turn, Phase.word, Phase.answer, Phase.bid, Phase.pull, Phase.eyes};

  /// Everything the table can say for [f], with [who] in it.
  Iterable<String> lines(Fala f, String who) => [for (final l in falas[f]!) l.split('|').last.replaceAll(RegExp('{vez}', caseSensitive: false), who)];

  for (final mode in GameMode.values) {
    test('in ${mode.name} the lamp follows the rule, and the table keeps its word', () async {
      var nights = 0, asked = 0;
      for (var seed = 0; seed < 10; seed++) {
        final s = Sim(mode, seed), d = s.d..play(first: 0);
        var was = false;
        while (d.ending == null && s.t < 3600) {
          await s.step();
          final where = 'seed $seed at ${s.t.toStringAsFixed(1)}s, ${d.phase}', dark = s.stage.vigil == 1;
          if (dark && !was) nights++;
          was = dark;
          if (d.open && !s.m.roundOver && deciding.contains(d.phase)) {
            asked++;
            expect(dark, s.m.finale, reason: where);
            if (dark) expect(s.stage.lampBase, lessThanOrEqualTo(.05), reason: where);
          }
          // Hints are printed, not spoken.
          final c = d.caption;
          if (dark && !s.m.matchOver && c != null && !c.rule) {
            expect(lines(Fala.finale, ''), contains(c.text), reason: where);
          }
        }
        final loser = d.sideOf(1 - s.m.matchWinner);
        await s.run(2);
        expect((s.stage.vigil, s.stage.timeScale, s.stage.castFrom), (0, 1, null), reason: 'seed $seed: everything is back in its place under the bill');
        if (mode != GameMode.house) {
          expect((s.stage.litCount(loser), s.stage.litCount(1 - loser)), (0, s.m.maxLives), reason: 'seed $seed');
        }
      }
      expect(asked, greaterThan(50));
      expect(nights, mode == GameMode.house ? 0 : greaterThan(0));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('a candle lit again brings the lamp back', () async {
    final s = Sim(GameMode.classic, 3)..hands = false, d = s.d;
    await s.brink(1, 3);
    s.deal(0, 0, Item.aspirin);
    await s.until(() => d.open && d.phase == Phase.turn);
    expect((s.stage.vigil, s.stage.lampBase), (1, .05));
    d
      ..tapItem(0, 0)
      ..useCard();
    await s.until(() => s.stage.litCount(d.sideOf(0)) == 2);
    String? said;
    await s.until(() {
      said ??= s.stage.vigil < 1 ? d.caption?.text : null;
      return d.open && d.phase == Phase.turn;
    });
    said ??= d.caption?.text;
    expect(lines(Fala.finaleAdiado, 'Brasa'), contains(said), reason: 'it only gave its word for the dark');
    await s.run(2);
    expect((s.stage.vigil, s.stage.lampBase), (0, 1));
    expect(s.stage.lamp, greaterThan(.9));
  });

  /// Plays an exchange of `bluff` with a blank in the barrel that comes back to
  /// whoever loaded it. Returns how long it took from there to the bill.
  Future<double> breath(Sim s) async {
    final d = s.d;
    await s.until(() => d.open && d.phase == Phase.word);
    if (s.m.secretFor(d.asked) != Shell.blank) d.eyeTap(d.asked);
    s.m.items[d.asked].fillRange(0, Match.slots, null);
    if (s.m.secretFor(d.asked) == null) {
      d.eyeDown(d.asked);
      await s.run(.6);
      if (s.m.secretFor(d.asked) != Shell.blank) d.eyeTap(d.asked);
      d.eyeUp(d.asked);
    }
    d.padDown(d.asked, 0);
    await s.until(() => d.open && d.phase == Phase.answer);
    d.padDown(d.asked, 0);
    await s.until(() => s.m.roundOver);
    final from = s.t;
    await s.until(() => d.ending != null);
    return s.t - from;
  }

  for (final (mine, theirs) in const [(1, 1), (3, 1)]) {
    test('a match that ends over a blank ends on a breath, $mine candles against $theirs', () async {
      final s = Sim(GameMode.bluff, 7)..hands = false, d = s.d;
      await s.brink(mine, theirs);
      var flash = 0.0, low = 1.0, rose = false;
      s.stage.addListener(() {
        flash = flash < s.stage.muzzle ? s.stage.muzzle : flash;
        final flame = s.stage.candles[d.sideOf(1)].first.power;
        if (flame < low) low = flame;
        // It nearly dies, stands up again, and only then goes.
        if (low < .4 && flame > .7) rose = true;
      });
      final took = await breath(s);
      expect(flash, 0, reason: 'nobody fired');
      expect(rose, isTrue);
      expect(low, 0);
      expect(s.m.matchWinner, 0);
      expect(took, lessThan(15));
    });
  }

  test('no paper lies on the table for a shot that may be the last, and what nobody could read comes back', () async {
    for (final hasty in const [true, false]) {
      final s = Sim(GameMode.classic, 3)..hands = false, d = s.d, rule = Dica.moeda;
      d.hints
        ..addAll([for (final h in Dica.values) h.name])
        ..remove(rule.name);
      await s.brink(1, 1);
      s.deal(0, 0, Item.coin);
      await s.until(() => d.open && d.phase == Phase.turn);
      d
        ..tapItem(0, 0)
        ..useCard();
      await s.until(() => d.caption?.text == rule.texto);
      await s.until(() => d.open && d.phase == Phase.turn);
      if (!hasty) await s.run(5);
      expect(d.caption?.text, hasty ? rule.texto : null);
      d.padDown(0, 0);
      await s.until(() => s.m.log.last.deed == Deed.shot || s.m.matchOver);
      expect(d.caption, isNull);
      expect(d.hints.contains(rule.name), !hasty);
    }
  });

  test('an animation cut short still lets go of whoever waits for it, on time', () async {
    final s = Stage(GameAssets());
    var seen = 0.0, done = -1.0, t = 0.0;
    s.run(1, (v) => seen = v, tag: 'x').then((_) => done = t);
    Future<void> pass(double seconds) async {
      for (final end = t + seconds; t < end - 1e-6;) {
        s.tick(.05);
        t += .05;
        await Future<void>.value();
        await Future<void>.value();
      }
    }

    await pass(.5);
    s.stop('x');
    final at = seen;
    s.run(1, (v) => seen = -v, tag: 'x');
    await pass(.05);
    expect(seen, lessThan(0), reason: 'the one that took its place goes on alone');
    expect(done, -1);
    await pass(.6);
    expect(done, closeTo(1, .11));
    expect(at, inExclusiveRange(.3, .7));
  });
}
