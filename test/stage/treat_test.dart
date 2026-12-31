import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// One question on the house (`docs/FOLHINHA.md`, section 1), through the real director:
/// what comes between the last shot of the first night and its bill.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const lesson = [Dica.casa, Dica.casaLeva, Dica.casaOlho, Dica.casaSilencio];

  /// The end of a match at [mode], from its last candles to the moment the house takes the
  /// table. What it is told goes to the list.
  Future<(Sim, List<bool>)> night({GameMode mode = GameMode.classic, int seed = 4, bool knows = false, String? worth, Ledger? ledger, TableSetup setup = const TableSetup()}) async {
    final s = Sim(mode, seed, setup: setup), told = <bool>[];
    s.d.ledger = ledger;
    if (knows) s.d.hints.addAll([for (final d in lesson) d.name]);
    s.d
      ..treats = (() => told.isEmpty)
      ..onTreat = told.add;
    await s.brink(1, 1);
    if (worth != null) {
      s.d
        ..worth = worth
        ..owed = () => (who: 1 - s.m.matchWinner, what: worth, times: 1);
    }
    await s.until(() => s.d.treating, within: 200);
    s.hands = false;
    return (s, told);
  }

  /// Both hold, and on the third beat somebody lets go: whoever has the live one, or nobody.
  Future<void> answer(Sim s, {required bool right}) async {
    final d = s.d;
    if (d.front?.state != StepState.asking) {
      await s.until(() => d.front?.state == StepState.invite, within: 30);
      await s.run(.2);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
    }
    final f = d.front!, live = d.knownBy(0).single.$2 == Shell.live ? 1 : 0;
    expect(d.knownBy(live).single.$2, Shell.blank, reason: 'sempre há um cheio e um vazio');
    await s.until(() => f.elapsed > f.call - .1, within: 20);
    if (right) d.eyeUp(live);
    await s.until(() => f.state == StepState.shut, within: 4);
    expect(f.valid, true);
  }

  for (final mode in GameMode.values.where((m) => m != GameMode.house)) {
    test('${mode.name}: acertaram, e ninguém fica no escuro', () async {
      final (s, told) = await night(mode: mode);
      final d = s.d, m = s.m, written = m.log.length, wins = m.wins.toList();
      expect((d.match.mode, d.match.treat, d.ending), (GameMode.house, true, null));
      final from = s.t;
      await answer(s, right: true);
      await s.until(() => d.ending != null, within: 30);
      expect(told, [true]);
      expect((d.treated, d.treating, identical(d.match, m)), (true, false, true));
      expect([m.log.length, ...m.wins], [written, ...wins], reason: 'nada muda no que foi jogado');
      expect((d.ending!.mode, d.ending!.house, d.ending!.winner), (mode, null, m.matchWinner));
      expect(d.tally, [for (final p in const [0, 1]) p == m.matchWinner ? 1 : 0]);
      expect([s.stage.litCount(0), s.stage.litCount(1)], [m.maxLives, m.maxLives]);
      expect((s.stage.mood, s.stage.plate, s.stage.cups.length), (Mood.of(mode), null, 0), reason: 'a mesa de antes voltou');
      s.quiet();
      // ignore: avoid_print
      print('${mode.name}: ${(s.t - from).toStringAsFixed(1)} s from the turn of the table to the bill');
      expect(s.t - from, lessThan(45));
    });
  }

  test('a folhinha só está na parede depois da resposta, e a conta já diz quanto falta', () async {
    const hanging = (day: Day(2026, 12, 31), wait: 2);
    for (final right in const [true, false]) {
      final (s, told) = await night();
      final d = s.d;
      expect(d.hanging, null);
      d.hangs = (together) => together || told.isEmpty ? null : hanging;
      await answer(s, right: right);
      await s.until(() => d.ending != null, within: 30);
      expect(d.hanging, hanging);
    }
  });

  test('a arma está deitada no couro durante a pergunta, venha de que mesa vier', () async {
    for (final mode in GameMode.values.where((m) => m != GameMode.house)) {
      final (s, _) = await night(mode: mode);
      final d = s.d, g = s.stage.gun;
      // The shot has just been fired, and nobody has turned to anything else yet.
      if (mode != GameMode.bluff) expect(d.gunUp, true, reason: mode.name);
      g.sawed = true;
      await s.until(() => d.front?.state == StepState.invite, within: 30);
      expect((g.aim, g.sawed, d.gunUp, d.gunAside), (0, false, false, 0), reason: mode.name);
      expect((g.pos - tableCenter).distance, lessThan(1));
      expect(sin(g.angle).abs(), lessThan(.01), reason: '${mode.name}: entre as duas janelas, e não debaixo delas');
    }
  });

  test('uma pausa pedida no meio da pergunta vem logo depois dela, e não sobra na conta', () async {
    for (final right in const [true, false]) {
      final (s, told) = await night();
      final d = s.d;
      await s.until(() => d.front?.state == StepState.invite, within: 30);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
      d.askPause();
      expect((d.paused, d.pausePending), (false, true));
      await answer(s, right: right);
      await s.until(() => d.paused, within: 12);
      expect((told.single, d.ending), (right, null), reason: 'a resposta já está escrita');
      await s.run(1);
      d.resume();
      await s.until(() => d.ending != null, within: 30);
      expect((told.single, d.pausePending, d.paused), (right, false, false));
    }
  });

  test('erraram: a Casa fica com as velas, e só quem venceu tem as suas', () async {
    final (s, told) = await night();
    final d = s.d, m = s.m, glass = s.stage.decals.where(LetterScenes.broken).toList();
    expect(glass, isNotEmpty);
    await answer(s, right: false);
    await s.until(() => d.ending != null, within: 30);
    expect(s.stage.decals.where(LetterScenes.broken), unorderedEquals(glass), reason: 'o vidro que a Casa quebrou não fica na frente de quem venceu');
    expect((told.single, d.treated), (false, false));
    final won = d.sideOf(m.matchWinner);
    expect([s.stage.litCount(won), s.stage.litCount(1 - won)], [m.maxLives, 0]);
    s.quiet();
  });

  test('a pergunta é feita na luz de sempre, mesmo depois de uma vigília no escuro', () async {
    List<double> light(Sim s) => [s.stage.lamp, s.stage.fill, s.stage.vigil, s.stage.cower, ...s.stage.dark, s.stage.lampBase];
    final (s, _) = await night();
    await s.until(() => s.d.front?.state == StepState.invite, within: 30);
    final h = Sim(GameMode.house, 3)..d.play(first: 0);
    await h.until(() => h.d.front?.state == StepState.invite, within: 60);
    for (final (i, v) in light(h).indexed) {
      expect(light(s)[i], closeTo(v, .06), reason: 'a luz número $i');
    }
    expect(s.stage.plate, Rotulo.osDoisOuNinguem);
  });

  test('a lição é dada inteira, também a quem fechou no meio dela, e volta quando a carta da Casa chegar', () async {
    for (final knows in const [false, true]) {
      final (s, told) = await night(knows: knows);
      final d = s.d, kept = <(bool, bool)>[], learnt = <String>{};
      d.onHint = () {
        kept.add((d.hints.contains(Dica.casa.name), told.isEmpty));
        learnt.addAll([for (final it in lesson) if (d.hints.contains(it.name)) it.name]);
      };
      await answer(s, right: true);
      await s.until(() => d.ending != null, within: 30);
      expect(learnt, {for (final it in lesson) it.name}, reason: 'as três, e escritas');
      expect([for (final it in lesson) d.hints.contains(it.name)], everyElement(false));
      // It is written down without them before the answer is, and never after it.
      expect(kept.where((e) => e.$2).last, (false, true));
    }
  });

  test('quem fecha o jogo no meio da pergunta já tem escrito o apelido da partida', () async {
    final ledger = Ledger();
    final (s, told) = await night(ledger: ledger);
    expect([...told, s.d.ending], [null]);
    final earned = [for (final t in ledger.tacks) t.name];
    expect(earned, isNotEmpty);
    await answer(s, right: true);
    await s.until(() => s.d.ending != null, within: 30);
    expect({for (final b in s.d.bills!) b.title.nome}, earned.toSet(), reason: 'e a conta diz os mesmos');
    expect([for (final b in s.d.bills!) b.fresh], everyElement(true));
    expect([for (final t in ledger.tacks) t.name], earned, reason: 'uma vez só');
  });

  test('quem levanta no meio encontra a pergunta outra vez, e quem só parou continua', () async {
    final (s, told) = await night();
    final d = s.d;
    await s.until(() => d.front?.state == StepState.invite, within: 30);
    d.askPause();
    expect(d.paused, true);
    await s.run(1);
    d.leaveDown(0);
    await s.run(Core.holdSeconds + .1);
    expect(await d.after, After.leave);
    expect([...told, d.treated, d.ending], [null, null]);

    final (r, heard) = await night(seed: 5);
    await r.until(() => r.d.front?.state == StepState.invite, within: 30);
    r.d
      ..eyeDown(0)
      ..eyeDown(1);
    await r.until(() => r.d.front?.state == StepState.asking, within: 6);
    r.d.interrupted();
    await r.run(3);
    r.d.resume();
    await answer(r, right: true);
    await r.until(() => r.d.ending != null, within: 30);
    expect(heard, [true]);
  });

  test('a dívida continua: a Casa paga a conta, não a louça', () async {
    for (final (right, worth) in const [(true, null), (false, null), (true, 'passar o café'), (false, 'passar o café')]) {
      final (s, _) = await night(worth: worth);
      final d = s.d, said = <String>{};
      expect(d.ending, null);
      d.addListener(() {
        if (d.caption?.text case final t?) said.add(t);
      });
      await answer(s, right: right);
      await s.until(() => d.ending != null, within: 30);
      final paid = said.where((t) => says(right ? Fala.cortesiaPaga : Fala.cortesiaCobra, t)).toList();
      expect(paid, hasLength(1), reason: '$said');
      expect(paid.single.contains(RegExp('[Pp]assar o café|O combinado')), worth != null, reason: paid.single);
      expect(d.settled?.what, worth);
    }
  });

  test('acabe a partida como acabar, o convite fica no papel o tempo de ler, antes de a luz mudar', () async {
    // In the dark of a vigil there is a pause before it. Most nights end without one, with the
    // last word on the match still on the paper.
    var bright = 0;
    for (final mode in GameMode.values.where((m) => m != GameMode.house)) {
      for (final (seed, mine, hers) in const [(4, 1, 1), (5, 2, 1), (6, 1, 2), (7, 2, 1)]) {
        final s = Sim(mode, seed), d = s.d, night = Mood.of(mode), where = '${mode.name}, semente $seed';
        d.treats = () => true;
        s.stage.mood = night;
        await s.brink(mine, hers);
        String? offer;
        double read = 0, last = 0, words = 0;
        final before = <String>{};
        while (s.stage.mood == night) {
          await s.step();
          final t = d.caption?.text;
          if (says(Fala.cortesia, t)) {
            offer = t;
            read += dt;
          } else if (t != null && s.m.matchOver && offer == null) {
            if (before.add(t)) last = 0;
            words = .5 + t.length / 18;
            last += dt;
          }
          if (s.t > 400) fail('$where: a Casa não veio');
        }
        if (s.m.lives[s.m.matchWinner] > 1) bright++;
        expect(offer, isNotNull, reason: '$where: ninguém foi convidado');
        expect(read, greaterThan(offer!.length / 18), reason: '$where: "$offer"');
        if (before.isNotEmpty) expect(last, greaterThan(words - .5), reason: '$where: e o que se disse antes também: "${before.last}"');
      }
    }
    expect(bright, greaterThan(4), reason: 'as que acabam com a lâmpada acesa');
  });

  test('com as falas da Mesa desligadas, o convite é feito mesmo assim, e só ele', () async {
    final s = Sim(GameMode.classic, 4, setup: const TableSetup(voiceOn: false)), d = s.d, said = <String>{};
    d
      ..treats = (() => true)
      ..addListener(() {
        if (d.caption case final c? when !c.rule) said.add(c.text);
      });
    await s.brink(1, 1);
    await s.until(() => d.treating, within: 200);
    expect(says(Fala.cortesia, said.single), true, reason: '$said');
    s.hands = false;
    await answer(s, right: true);
    await s.until(() => d.ending != null, within: 30);
    expect(said, hasLength(1), reason: '$said');
  });

  test('sem pergunta por fazer, a conta vem como sempre veio', () async {
    final s = Sim(GameMode.classic, 4)..d.treats = () => false;
    await s.brink(1, 1);
    await s.until(() => s.d.ending != null, within: 200);
    expect((s.d.treated, s.d.treating), (null, false));
  });
}
