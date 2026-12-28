import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// The ritual of the seven letters (`docs/CARTAS.md`, section 2), through the
/// real director.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Sim sit(Gift gift, {GameMode mode = GameMode.classic, List<Gift>? read, bool hands = false}) {
    final s = Sim(gift == Gift.house ? GameMode.house : mode, 4, gifts: {...Gift.values.take(gift.index)})..hands = hands;
    s.d.onLetter = read?.add;
    s.d.play(sealed: gift, guise: mode);
    return s;
  }

  test('one thumb warms the wax, and only two break it', () async {
    final read = <Gift>[], s = sit(Gift.vest, read: read), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d.thumbDown(0, s.now);
    await s.run(6);
    expect(d.letter!.step, LetterStep.sealed);
    expect(s.stage.seal!.warm[0], greaterThan(.9));
    expect(s.stage.seal!.warm[1], 0);
    expect(s.stage.seal!.crack, 0);

    // Letting go halfway cools it down.
    d.thumbDown(1, s.now);
    await s.run(.5);
    expect(s.stage.seal!.crack, inExclusiveRange(.3, .8));
    d.thumbUp(1, s.now);
    await s.run(1);
    expect(s.stage.seal!.crack, 0);
    expect(read, isEmpty);

    d.thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading, within: 5);
    expect(s.stage.seal, isNull);
    expect(read, isEmpty, reason: 'nobody has read it yet');
  });

  test('a thumb brings all the ink at once, and two turn the page', () async {
    final read = <Gift>[], s = sit(Gift.vest, read: read), d = s.d;
    Future<void> both(bool Function() then) async {
      await s.until(() => d.marks != null);
      d
        ..thumbDown(0, s.now)
        ..thumbDown(1, s.now);
      await s.until(then, within: 4);
      d
        ..thumbUp(0, s.now)
        ..thumbUp(1, s.now);
    }

    await both(() => d.letter!.step == LetterStep.opening);
    await s.until(() => d.letter!.step == LetterStep.reading);
    final from = s.t;
    await s.run(.3);
    expect(d.letter!.written, isFalse);
    d.thumbDown(1, s.now);
    expect(d.letter!.written, isTrue);
    d.thumbUp(1, s.now);
    await both(() => d.letter!.step == LetterStep.gift);
    expect(read, [Gift.vest], reason: 'both have seen what came with it');
    await both(() => d.letter == null);
    expect(s.t - from, lessThan(6), reason: 'whoever wants to play passes by in five seconds');
    expect(s.stage.props, isEmpty);

    // What came along is on both trays from the first load on.
    s.hands = true;
    await s.until(() => s.m.loads == 1 && d.phase == Phase.turn && d.open);
    for (final p in const [0, 1]) {
      expect(s.m.items[p], contains(Item.vest));
    }
    expect(read, [Gift.vest]);
  });

  test('getting up before the page is turned leaves the letter for another night', () async {
    final read = <Gift>[], s = sit(Gift.tab, read: read), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading);
    d.end(After.leave);
    await s.run(5);
    expect(read, isEmpty);
  });

  for (final gift in Gift.values) {
    test('letter ${gift.index + 1} is opened by the bots, and the match that follows ends', () async {
      final read = <Gift>[], moods = <Mood>{}, s = Sim(gift == Gift.house ? GameMode.house : GameMode.classic, 11, gifts: {...Gift.values.take(gift.index)});
      s.stage
        ..mood = Mood.classic
        ..addListener(() => moods.add(s.stage.mood));
      s.d.onLetter = read.add;
      await s.play(seed: 11, sealed: gift, guise: GameMode.classic);
      expect(read, [gift]);
      expect(moods, {Mood.classic, if (gift == Gift.house) Mood.house});
      if (gift == Gift.laws) expect(s.m.log, isNotEmpty);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  /// The first match of a device, with what the shell gives the table: [l] is a
  /// ledger where nobody has finished a match yet.
  Sim debut(Ledger l, {GameMode mode = GameMode.classic, int seed = 4}) {
    final s = Sim(mode, seed, lesson: true, gifts: l.gifts, setup: const TableSetup(alwaysCount: true));
    s.d
      ..midway = (() => l.midway)
      ..next = (() => l.due)
      ..onLetter = ((_) => l.openLetter())
      ..onOver = (() => l.record(s.m, s.d.names));
    return s;
  }

  test('na primeira partida de um aparelho a carta vem entre a primeira rodada e a segunda', () async {
    for (final mode in const [GameMode.classic, GameMode.quick]) {
      final l = Ledger(), s = debut(l, mode: mode), d = s.d..play();
      final came = <(int, int)>[], from = <double>[];
      LetterView? was;
      var vested = false;
      while (d.ending == null) {
        await s.step();
        s.check('na estreia, ${mode.name}, ${s.t.toStringAsFixed(1)}');
        if (d.letter case final v? when v != was) {
          was = v;
          came.add((s.m.round, s.m.wins[0] + s.m.wins[1]));
          from.add(s.t);
          expect(s.stage.items.expand((side) => side).nonNulls, isEmpty, reason: 'a mesa foi arrumada');
          expect([d.roundWinner, d.roundBanner, d.marks], [null, null, null]);
          expect((s.m.loads, s.m.cuffed.contains(true), d.counted), (0, false, null), reason: 'nas placas só o placar, sem vez, algema nem conta da outra rodada');
        }
        if (d.letter == null && from.length == 1) from.add(s.t);
        // Both have the vest from the very first load of the second round on.
        if (s.m.round == 1 && s.m.loads == 1 && d.phase == Phase.turn && d.open && !vested) {
          vested = true;
          for (final p in const [0, 1]) {
            expect(s.m.items[p], contains(Item.vest), reason: '${mode.name}, pessoa $p');
          }
        }
        if (s.m.round == 0) expect(s.m.items.expand((e) => e), isNot(contains(Item.vest)));
      }
      s.quiet();
      expect(came, [(1, 1)], reason: 'uma vez, depois da primeira rodada');
      expect(vested, true);
      expect((l.matches, l.opened), (1, 1));
      expect(d.arrived, Gift.tab, reason: 'a conta da primeira partida já anuncia a segunda carta');
      // ignore: avoid_print
      print('${mode.name}: the letter came at ${from[0].toStringAsFixed(0)} s and took ${(from[1] - from[0]).toStringAsFixed(1)} s, the match ${(s.t / 60).toStringAsFixed(1)} min');

      // The next match of the same people has nothing in the middle.
      final n = debut(l, mode: mode, seed: 5)..d.next = null;
      n.d.play();
      while (n.d.ending == null) {
        await n.step();
        expect(n.d.letter, isNull);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('um modo de uma rodada só não tem meio: a carta espera pelo fim', () async {
    for (final mode in const [GameMode.bluff, GameMode.wager, GameMode.chaos, GameMode.house]) {
      final l = Ledger(), s = debut(l, mode: mode);
      s.d.play(first: 0);
      while (s.d.ending == null) {
        await s.step();
        expect(s.d.letter, isNull, reason: mode.name);
      }
      expect(s.d.arrived, Gift.vest, reason: mode.name);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  /// The first match up to the middle of the letter, at [step], with nobody
  /// touching the table from then on.
  Future<(Ledger, Sim)> midway(LetterStep step) async {
    final l = Ledger(), s = debut(l);
    s.d.play(first: 0);
    await s.until(() => s.d.letter?.step == step, within: 900);
    s.hands = false;
    return (l, s);
  }

  test('quem levanta antes de virar a folha acha a carta de novo; depois, nunca mais', () async {
    for (final step in LetterStep.values) {
      final (l, s) = await midway(step);
      final read = step.index >= LetterStep.gift.index;
      s.d
        ..interrupted()
        ..leaveDown(0);
      await s.run(Core.holdSeconds + .1);
      expect(s.d.closed, true);
      s.d.dispose();
      // Nobody has finished a match: the next one is still the first.
      expect((l.matches, l.opened, l.midway), (0, read ? 1 : 0, read ? null : Gift.vest), reason: step.name);
      final n = debut(l, seed: 6);
      expect(n.m.gifts, read ? {Gift.vest} : isEmpty, reason: 'o que veio na carta ficou');
      n.d.play(first: 0);
      var came = 0;
      LetterView? was;
      while (n.m.round < 2 && n.d.ending == null) {
        await n.step();
        if (n.d.letter != null && n.d.letter != was) came++;
        was = n.d.letter;
      }
      expect(came, read ? 0 : 1, reason: step.name);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('com o jogo fora da tela no meio da carta, ela espera onde estava', () async {
    for (final step in LetterStep.values) {
      final (l, s) = await midway(step);
      final d = s.d, v = d.letter!;
      d.interrupted();
      expect(d.paused, true);
      final before = (v.step, v.open.value, v.ink.value, v.turn.value, l.opened);
      await s.run(20);
      expect((v.step, v.open.value, v.ink.value, v.turn.value, l.opened), before, reason: step.name);
      expect(d.marks?.fingers ?? const [0, 0], [0, 0], reason: 'quem volta põe os polegares de novo');
      d.resume();
      s.hands = true;
      await s.until(() => d.letter == null, within: 40);
      expect(l.opened, 1);
      await s.until(() => s.m.round == 1 && s.m.loads == 1 && d.phase == Phase.turn && d.open, within: 40);
      s.check('depois da carta, ${step.name}');
      expect(s.m.items.every((tray) => tray.contains(Item.vest)), true);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('o anel da casa diz a frase dela, e troca no escuro quando a carta traz a mesa', () async {
    final s = sit(Gift.house, hands: true), d = s.d;
    expect(s.stage.plate, isNull, reason: 'a mesa que escolheram era outra');
    while (d.letter == null) {
      await s.step();
    }
    while (s.stage.plate == null) {
      await s.step();
      if (d.letter != null) expect(s.stage.mood, Mood.classic);
    }
    expect((s.stage.plate, s.stage.mood), (Rotulo.osDoisOuNinguem, Mood.house));
    expect([s.stage.fill, s.stage.lamp], everyElement(lessThan(.1)), reason: 'ninguém vê a troca');

    // With owners the ring is theirs, there as everywhere else.
    final o = Sim(GameMode.house, 4)..stage.plate = 'CASA DE BRASA E CINZA';
    o.d.play(first: 0);
    await o.until(() => o.d.phase == Phase.turn);
    expect(o.stage.plate, 'CASA DE BRASA E CINZA');

    // And when it comes, it falls over what the house says.
    final n = Sim(GameMode.house, 4);
    n.d.plate = () => 'CASA DE BRASA E CINZA';
    n.d.play();
    expect(n.stage.plate, Rotulo.osDoisOuNinguem);
    await n.until(() => n.d.plating != null, within: 5);
    await n.until(() => n.d.plating == null, within: 5);
    expect(n.stage.plate, 'CASA DE BRASA E CINZA');

    // Nowhere else is anybody told that both get up.
    final c = Sim(GameMode.classic, 4)..stage.plate = Rotulo.osDoisOuNinguem;
    c.d.play(first: 0);
    expect(c.stage.plate, isNull);
  });

  test('the last words of the seventh are followed by silence', () async {
    final s = sit(Gift.owners), d = s.d;
    await s.until(() => d.letter?.step == LetterStep.sealed);
    d
      ..thumbDown(0, s.now)
      ..thumbDown(1, s.now);
    await s.until(() => d.letter!.step == LetterStep.reading);
    await s.until(() => d.letter!.written, within: 20);
    final from = s.t;
    await s.until(() => d.marks != null, within: 8);
    expect(s.t - from, greaterThan(3), reason: 'they were told to look up');
    expect(d.caption, isNull);
  });

  test('every letter opens before anybody has to draw, whatever the mode', () async {
    for (final mode in GameMode.values) {
      if (mode == GameMode.house) continue;
      final s = sit(Gift.lawful, mode: mode, hands: true), d = s.d;
      var drawn = false;
      await s.until(() {
        drawn = drawn || d.draw != null;
        expect(drawn && d.letter != null, isFalse, reason: mode.name);
        return drawn;
      }, within: 90);
    }
    expect(Gift.lawful.carta.corpo, startsWith('O'));
  });
}
