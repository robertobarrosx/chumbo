import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/sun_cord.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// How many leaves the bots tear in a row: `--dart-define=LEAVES=30` for a month.
const _leaves = int.fromEnvironment('LEAVES', defaultValue: 6);

/// The leaf of the day (`docs/FOLHINHA.md`, section 3), through the real director: what is
/// shown before it, the stairs between two rows, and what is written down on the way.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const today = Day(2026, 12, 28);

  test('a folha arrancada vem sozinha à mesa, e só depois se pede o polegar', () async {
    final s = Sim(GameMode.house, 3, day: today)..hands = false, d = s.d;
    d.play();
    final said = <String>[];
    double? on, off;
    while (d.marks == null || s.t - (off ?? s.t) < 3) {
      await s.step();
      if (d.caption?.text case final t? when !said.contains(t)) said.add(t);
      if (d.leafCard case final leaf?) {
        on ??= s.t;
        expect(leaf, today);
        expect([d.marks, d.letter, d.caption, d.stepCard], everyElement(null), reason: 'uma coisa de cada vez');
      } else if (on != null) {
        off ??= s.t;
      }
      expect(s.stage.well, 0, reason: 'a porta não se desce');
      if (s.t > 30) fail('parado em ${d.phase}');
    }
    expect(off! - on!, inInclusiveRange(2.5, 3.5), reason: 'dá para ler o dia e a regra');
    expect(said.where((t) => says(Fala.folhinha, t)), hasLength(1), reason: '$said');
    expect(s.ears.played, contains('leaf_tear'));
  });

  test('os robôs descem a folha, um degrau de cada vez, e o que desceram fica escrito', () async {
    final times = <double>[], reached = <int>[];
    for (var n = 0; n < _leaves; n++) {
      final leaf = today + n, lent = Lent(), s = Sim(GameMode.house, n, day: leaf, assets: lent)..sharp = n.isEven, d = s.d, m = s.m;
      final written = <DayMark>[], cards = <Cellar>[];
      d.onStep = () => written.add(m.mark!);
      d.play();
      var early = 0, light = s.stage.fill;
      double? woke;
      while (d.ending == null) {
        await s.step();
        final where = 'folha $leaf, degrau ${m.depth.name}, ${s.t.toStringAsFixed(1)} s';
        s.check(where);
        if (d.stepCard case final c? when cards.lastOrNull != c) {
          cards.add(c);
          expect((c, m.depth), (m.depth, Cellar.values[m.row]), reason: where);
          expect(d.caption, null, reason: 'ninguém lê por cima do poço, $where');
          expect(s.ears.played, isNot(contains('cup_break')), reason: 'as taças só quebram na última fileira, $where');
          expect(d.seats.map((it) => it.note), everyElement(false), reason: where);
        }
        // Whoever looks at the coin on the leather may not know before the gun does.
        if (d.landing != m.depth) {
          early++;
          expect((d.landing.next, d.open, d.front, d.stepCard), (m.depth, false, null, null), reason: 'a mesa só troca de degrau na escada, $where');
        }
        // The morning is there before anybody can win it, and not a step sooner.
        if (d.open && !d.dawning) expect(lent.mornings, m.depth == Cellar.bottom ? {s.stage} : isEmpty, reason: where);
        if (d.stepCard != null) woke = s.t;
        if (woke case final t? when d.stepCard == null && s.t - t < 2.5) expect((s.stage.fill - light).abs(), lessThan(.2), reason: 'a luz não pula, $where');
        light = s.stage.fill;
        if (s.t > 3600) fail('parado em ${d.phase}, $where');
      }
      s.quiet();
      final mark = d.ending!.leaf!;
      expect(cards, Cellar.values.skip(1).take(mark.dawn ? 7 : mark.steps), reason: 'um cartão por degrau, na ordem');
      expect(early > 0, cards.isNotEmpty);
      expect([for (final w in written) w.steps], [for (var i = 1; i <= cards.length; i++) i], reason: 'escrito antes de o couro abrir');
      expect(written.every((w) => w.day == leaf), true);
      expect((mark.day, mark.dawn), (leaf, m.matchWinner == 0));
      expect(d.tally, [0, 0], reason: 'uma folha não é partida ganha nem perdida');
      times.add(s.t / 60);
      reached.add(mark.steps);
    }
    // ignore: avoid_print
    print('leaves: $reached steps in ${[for (final t in times) t.toStringAsFixed(1)]} min');
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('quem levanta no meio tem escrito até onde foi', () async {
    final s = Sim(GameMode.house, 2, day: today)..sharp = true, d = s.d, written = <DayMark>[];
    d
      ..onStep = (() => written.add(s.m.mark!))
      ..play();
    await s.until(() => d.stepCard != null, within: 900);
    d.interrupted();
    s.hands = false;
    await s.run(1);
    d.leaveDown(1);
    await s.run(Core.holdSeconds + .1);
    expect(await d.after, After.leave);
    expect(d.ending, null);
    expect(written.single.steps, 1);
  });

  test('apagada a última chama do fundo, ninguém fala antes de ser dia', () async {
    final s = Sim(GameMode.house, 3, day: today), d = s.d, m = s.m, ledger = Ledger();
    d
      ..ledger = ledger
      ..hints.addAll([for (final it in Dica.values) it.name])
      ..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    s.hands = false;
    m.row = m.rows - 1;
    s
      ..row(1)
      ..load([Shell.live]);
    final said = <(double, String)>[];
    d.addListener(() {
      if (d.caption?.text case final t? when said.lastOrNull?.$2 != t) said.add((s.stage.dawn, t));
    });
    final p = d.asked;
    d.padDown(p, 0);
    await s.until(() => d.phase != Phase.turn, within: 3);
    d.padUp(p);
    said.clear();
    await s.until(() => d.dawning, within: 10);
    expect([for (final t in ledger.tacks) t.name], ['Viraram a Noite'], reason: 'já é deles, mesmo que fechem o jogo antes do sol');
    // Somebody rings, once with the flame on the stairs and once with the sun half in.
    for (final (scene, there) in [('na escada', () => s.stage.well > .9), ('no sol', () => s.stage.dawn > .5)]) {
      await s.until(there, within: 12);
      d.interrupted();
      expect((d.paused, d.dawning, s.ears.frozen), (true, true, true), reason: scene);
      await s.run(1);
      d.resume();
      expect((d.paused, s.ears.frozen), (false, false), reason: 'as notas voltam de onde pararam');
      await s.run(.3);
      expect(d.caption, null, reason: 'quem volta $scene não ouve nada');
    }
    await s.until(() => d.ending != null, within: 40);
    expect((d.ending!.leaf!.dawn, d.ending!.winner), (true, 0));
    expect(d.bills!.map((b) => (b.title.nome, b.fresh)), everyElement(('Viraram a Noite', true)));
    expect(said.where((e) => says(Fala.amanhece, e.$2)), hasLength(1), reason: '$said');
    expect(says(Fala.amanhece, said.first.$2, 'primeira'), true, reason: 'o primeiro sol desta Caderneta: $said');
    expect(said.first.$1, greaterThan(.95), reason: 'a primeira palavra já é de dia: $said');
    s.quiet();
  });

  /// Two people who have just put out the last flame of the last step, and take their hands off
  /// the table.
  Future<Sim> lastFlame() async {
    final s = Sim(GameMode.house, 3, day: today), d = s.d, m = s.m;
    d
      ..hints.addAll([for (final it in Dica.values) it.name])
      ..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    s.hands = false;
    m.row = m.rows - 1;
    s
      ..row(1)
      ..load([Shell.live]);
    final p = d.asked;
    d.padDown(p, 0);
    await s.until(() => d.phase != Phase.turn, within: 3);
    d.padUp(p);
    return s;
  }

  test('com a corda na mão, quem chama lá fora não faz nada ranger debaixo do pano', () async {
    final s = await lastFlame(), d = s.d;
    await s.until(() => d.cord?.lies ?? false, within: 30);
    Future<void> pull(int id, double from, double to) async {
      d.fieldDown(0, id, bigMark, s.now);
      for (var i = 1; i <= 12; i++) {
        d.fieldMove(id, bigMark + Offset(0, SunCord.travel * (to - from) * i / 12));
        await s.step();
      }
    }

    await pull(1, 0, .5);
    expect(s.ears.beds, contains('cord_creak'));
    d.interrupted();
    await s.run(8);
    expect([d.paused, d.cord!.byItself, d.cord!.pulled[0]], [true, false, closeTo(.5, .001)], reason: 'ninguém perde a vez de abrir');
    expect(s.ears.beds, isNot(contains('cord_creak')));
    // Quem volta pega a corda onde a deixou.
    d.resume();
    await pull(2, .5, .8);
    expect(d.cord!.pulled[0], closeTo(.8, .001));
    expect(s.ears.beds, contains('cord_creak'));
    await s.until(() => d.ending != null, within: 60);
    s.quiet();
  });

  test('quem estende a mão antes de a corda chegar já está com ela na mão', () async {
    // O polegar pousa tantos segundos antes, e depois faz o mesmo caminho até o fim.
    for (final early in const [3.0, .5, .25, .05]) {
      final s = await lastFlame(), d = s.d;
      await s.until(() => d.dawning, within: 10);
      final from = s.t;
      await s.until(() => s.t - from >= DawnScenes.falls + SunCord.falls - early, within: 12);
      for (final p in const [0, 1]) {
        d.fieldDown(p, 7 + p, bigMark, s.now);
      }
      await s.until(() => d.cord != null, within: 6);
      expect(d.cord!.lies, false, reason: 'ela ainda está no ar');
      for (var i = 1; !d.cord!.all(0); i++) {
        if (i > 40) fail('$early s antes, puxou ${d.cord!.pulled}');
        for (final p in const [0, 1]) {
          d.fieldMove(7 + p, bigMark + Offset(0, 20.0 * i));
        }
        await s.step();
      }
      await s.until(() => d.cord == null, within: 1.8);
      await s.until(() => d.ending != null, within: 40);
      s.quiet();
    }

    // Quem já tirou a mão, ou foi chamado lá fora, não puxa nada.
    for (final called in const [false, true]) {
      final s = await lastFlame(), d = s.d;
      await s.until(() => d.dawning, within: 10);
      await s.run(3);
      d.fieldDown(0, 7, bigMark, s.now);
      await s.run(.5);
      if (called) {
        d.interrupted();
        await s.run(1);
        d.resume();
      } else {
        d.fieldUp(7, s.now);
      }
      await s.until(() => d.cord?.lies ?? false, within: 6);
      expect(d.cord!.held(0), false);
    }
  });

  test('com a corda na mesa, o "voltar" do telefone cobre a mesa na hora', () async {
    for (final alone in const [false, true]) {
      final s = await lastFlame(), d = s.d;
      await s.until(() => alone ? d.cord?.byItself ?? false : d.cord != null, within: 40);
      final open = d.cord!.open;
      d.askPause();
      expect((d.paused, d.pausePending), (true, false), reason: 'ali ninguém ganha tempo de ninguém');
      await s.run(6);
      expect((d.cord!.open, d.ending), (open, null));
      d.resume();
      await s.until(() => d.ending != null, within: 60);
      expect((d.paused, d.pausePending), (false, false));
      s.quiet();
    }
  });

  test('o sol é de quem o ganhou: a conta espera um toque, ou uns segundos', () async {
    // Contados de quando a corda cai e as placas dizem que amanheceu: o sol ainda está entrando
    // aos .5 s, e a Mesa fala de 1 s em diante.
    for (final touch in const [null, .5, 1.5, 6.0]) {
      final s = await lastFlame(), d = s.d;
      await s.until(() => d.dawning, within: 10);
      expect(d.seenEnough(), false, reason: 'ninguém corta o amanhecer');
      await s.until(() => d.cord != null, within: 20);
      await s.until(() => d.cord == null, within: 40);
      final from = s.t;
      Future<void> look() async {
        await s.run(from + touch! - s.t);
        expect(d.seenEnough(), true, reason: 'aos $touch s');
        expect(d.seenEnough(), false, reason: 'um toque é um só');
      }

      await s.run(.2);
      expect(d.seenEnough(), false, reason: 'essa mão ainda vinha para a corda');
      if (touch == .5) await look();
      await s.until(() => !d.dawning, within: 20);
      expect(d.caption, isNotNull);
      final read = s.t - from + d.reading(1.6, 3.6);
      if (touch != null && touch > .5) await look();
      await s.until(() => d.ending != null, within: 20);
      // Quem toca antes de a frase acabar tem a conta assim que ela acaba, e não antes.
      final after = touch == null ? DawnScenes.day + Director.sunny : max(touch, read);
      expect(s.t - from, closeTo(after, .3), reason: 'com um toque aos $touch s');
      expect(d.seenEnough(), false, reason: 'na conta, os dedos têm mais o que fazer');
      s.quiet();
    }
  });

  test('contar para alguém: o aparelho abre o seu, ou diz que copiou', () async {
    for (final copies in const [false, true]) {
      final s = Sim(GameMode.house, 1, day: today), d = s.d, told = <DayMark>[];
      d
        ..days = (() => 4)
        ..onShare = (leaf) async {
          told.add(leaf);
          return copies;
        }
        ..play();
      await s.until(() => d.ending != null, within: 1800);
      expect(d.daysRunning, 4);
      s.hands = false;
      d
        ..share()
        ..share();
      expect(told, hasLength(1), reason: 'dois toques, ou um de cada lado, são um só');
      expect(told.first.day, today);
      await s.run(.2);
      expect(d.copied, copies);
      await s.run(3);
      expect(d.copied, false);
      d.share();
      expect(told, hasLength(2), reason: 'quem voltou sem mandar pode tentar outra vez');
    }
  });
}
