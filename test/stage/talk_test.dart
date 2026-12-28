import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// What the table tells people, and when, through the real director.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final mode in const [GameMode.classic, GameMode.quick, GameMode.chaos]) {
    test('the count in sight is right for whoever decides and never ahead of the table, in ${mode.name}', () async {
      var seen = 0;
      for (var seed = 0; seed < 4; seed++) {
        final s = Sim(mode, seed, setup: const TableSetup(alwaysCount: true)), d = s.d..play(first: 0);
        while (d.ending == null && s.t < 3600) {
          await s.step();
          final c = d.counted, where = 'seed $seed at ${s.t.toStringAsFixed(1)}s, law ${s.m.law}';
          if (c != null) expect(c.total, greaterThanOrEqualTo(s.m.chamber.length), reason: 'told before it was shown, $where');
          if (d.phase != Phase.turn || !d.open || s.m.roundOver) continue;
          expect(c, (live: s.m.law == Law.apagao ? null : s.m.liveLeft, total: s.m.chamber.length, coin: s.m.flipped), reason: where);
          seen++;
        }
      }
      expect(seen, greaterThan(500));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('each law is read out beside its card, unless it is the last candle, and the words are gone before it begins', () async {
    final read = <Law>{};
    for (var seed = 0; seed < 8; seed++) {
      final s = Sim(GameMode.chaos, seed), d = s.d..play(first: 0);
      Law? card;
      var before = 0, heard = 0.0;
      while (d.ending == null && s.t < 3600) {
        await s.step();
        final id = d.caption?.id ?? 0;
        if (d.lawCard case final law?) {
          if (card == null) (before, heard) = (id, 0);
          card = law;
          if (id > before) heard += dt;
        } else if (card != null) {
          expect(heard, s.stage.vigil > 0 ? 0 : greaterThan(1.4), reason: '$card, seed $seed');
          read.add(card);
          card = null;
        }
        if (d.paradeAt != null) expect(d.caption, isNull, reason: 'paper over the shells to learn by heart, seed $seed');
        if (d.marks?.label == Rotulo.girem) expect(d.caption, isNull, reason: 'paper over the marks that turn the phone, seed $seed');
      }
    }
    expect(read, containsAll([Law.decor, Law.vira, Law.apagao]));
  }, timeout: const Timeout(Duration(minutes: 2)));

  for (final mode in GameMode.values) {
    test('nobody talks over an aimed gun, and small talk needs a silence, in ${mode.name}', () async {
      var aims = 0, lines = 0, talked = 0.0, all = 0.0;
      for (var seed = 0; seed < 3; seed++) {
        final s = Sim(mode, seed), d = s.d..play(first: 0);
        var was = false, id = 0, ended = -9.0;
        while (d.ending == null && s.t < 3600) {
          await s.step();
          final c = d.caption, aimed = d.aimedAt != null;
          all += dt;
          if (c != null && !c.rule) talked += dt;
          if (aimed && !was) aims++;
          was = aimed;
          if (aimed) expect(c == null || c.rule, isTrue, reason: '"${c?.text}" at ${s.t.toStringAsFixed(1)}s, seed $seed');
          if (c != null && c.id != id) {
            id = c.id;
            if (!c.rule) lines++;
          }
          if (c != null) ended = s.t;
        }
        expect(ended, greaterThan(0));
      }
      expect((aims > 10, lines > 10), (true, true), reason: '$aims aims, $lines lines');
      // These hands decide within a second; people at a bid take ten.
      expect(talked / all, lessThan(mode == GameMode.wager ? .52 : .45), reason: 'the table never shuts up: $lines lines');
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('in the wager nobody has to decide on top of words still burning', () async {
    var lines = 0;
    for (var seed = 0; seed < 6; seed++) {
      final s = Sim(GameMode.wager, seed), d = s.d..play(first: 0);
      var id = 0, on = 0.0;
      var needs = 0.0;
      while (d.ending == null && s.t < 3600) {
        await s.step();
        final c = d.caption;
        if (c != null && c.id != id) {
          id = c.id;
          on = 0;
          needs = d.bidPlaque != null && d.pullsLeft == null && d.phase == Phase.busy ? .46 + c.text.length * .034 : 0;
        }
        on += dt;
        if (needs == 0 || d.phase == Phase.busy) continue;
        expect(on, greaterThan(needs - .1), reason: '"${c?.text}", seed $seed');
        lines++;
        needs = 0;
      }
    }
    expect(lines, greaterThan(20));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('tapping: the first tap points, the second fires, and an idle one lapses', () async {
    final s = Sim(GameMode.classic, 2, setup: const TableSetup(tapToArm: true))..hands = false, d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    final me = d.asked, load = s.m.chamber.length;
    void tap(int pad) {
      d.padDown(me, pad);
      d.padUp(me);
    }

    tap(0);
    await s.run(1);
    expect((d.armedPad, d.aimedAt, s.m.chamber.length), (0, 1 - me, load));
    expect(s.stage.gun.aim, greaterThan(.8), reason: 'the gun shows who it is for');

    tap(1);
    await s.run(1);
    expect((d.armedPad, d.aimedAt, s.m.chamber.length), (1, me, load));

    await s.run(3.4);
    expect((d.armedPad, d.aimedAt, d.phase), (null, null, Phase.turn));
    await s.run(1);
    expect(s.stage.gun.aim, lessThan(.05), reason: 'nobody said yes');

    // Reading what one has takes the aim back too.
    final slot = s.m.items[me].indexWhere((it) => it != null);
    if (slot >= 0) {
      tap(0);
      await s.run(.5);
      d.tapItem(d.sideOf(me), slot);
      expect((d.armedPad, d.seats[me].card), (null, (me, slot)));
      d.closeCard(me);
    }

    tap(1);
    await s.run(.4);
    tap(1);
    await s.until(() => s.m.chamber.length == load - 1, within: 2);
    expect(d.armedPad, isNull);
  });

  test('with nobody at the marks the table shows how it is done, and then asks for it, twice', () async {
    for (final mode in const [GameMode.classic, GameMode.house]) {
      final s = Sim(mode, 3)..hands = false, d = s.d, asked = <double>[], turns = <(bool, double)>[];
      d.play();
      await s.until(() => d.marks != null);
      var from = s.t;
      int? id;
      d.addListener(() {
        if (d.lonely != (turns.lastOrNull?.$1 ?? false)) turns.add((d.lonely, s.t - from));
        if (d.caption case final c? when c.id != id && says(Fala.ninguemSegura, c.text)) {
          id = c.id;
          asked.add(s.t - from);
        }
      });
      await s.run(80);
      expect(turns.single.$1, true, reason: 'a interface ouve uma vez só');
      expect(turns.single.$2, closeTo(Core.lonelySeconds, .1));
      expect(asked, [closeTo(Core.lonelySeconds + 3.6, .1), closeTo(30, .1)], reason: 'depois do segundo pedido ela espera calada');

      // The first touch of anybody is an answer, and it takes as long again.
      d.thumbDown(1, s.now);
      expect((turns.last.$1, d.lonely), (false, false));
      await s.run(20);
      expect(d.lonely, false, reason: 'há um polegar ali');
      d.thumbUp(1, s.now);
      from = s.t;
      await s.run(Core.lonelySeconds - .2);
      expect(d.lonely, false);
      await s.run(.4);
      expect((turns.last.$1, turns.length), (true, 3));
      expect(asked, hasLength(2));
    }
  });

  test('a pause asked during a fuse is announced at once and comes after the move', () async {
    final s = Sim(GameMode.quick, 2)..hands = false, d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.burning);
    d.nailDown(1 - d.asked);
    await s.run(Core.nailSeconds + .1);
    expect((d.pausePending, d.paused), (true, false));
    final load = s.m.chamber.length;
    d.padDown(d.asked, 0);
    await s.until(() => d.paused, within: 20);
    expect(s.m.chamber.length, lessThan(load));
    expect(d.pausePending, isFalse);
  });
}
