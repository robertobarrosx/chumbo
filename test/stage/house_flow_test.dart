import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/cups.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// Someone at the table of the house who knows its rules, but for [news], up to
/// the first turn.
Future<Sim> seated(int seed, {bool learnt = true, List<Dica> news = const [], Cellar depth = Cellar.door, TableSetup setup = const TableSetup()}) async {
  final s = Sim(GameMode.house, seed, depth: depth, setup: setup);
  if (learnt) s.d.hints.addAll([for (final d in Dica.values) if (!news.contains(d)) d.name]);
  s.d.play(first: 0);
  await s.until(() => s.d.phase == Phase.turn && s.d.open);
  s.hands = false;
  return s;
}

extension on Sim {
  /// Whoever has the turn holds the pad: 0 fires at the house, 1 at themselves.
  Future<void> fire(int pad) async {
    final me = d.asked;
    d.padDown(me, pad);
    await until(() => d.phase != Phase.turn || !d.open, within: 6);
    d.padUp(me);
  }

  /// To the moment both hold and the house has begun to ask.
  Future<StepIn> answer() async {
    await until(() => d.front?.state == StepState.invite, within: 20);
    await run(.2);
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await until(() => d.front?.state == StepState.asking, within: 6);
    return d.front!;
  }

  List<Object> get stand => [m.flames, m.row, ...m.lives];

  /// To the turn after question number [n], with every hand off the table.
  Future<void> past(int n) async {
    hands = true;
    await until(() => m.asked == n && d.phase == Phase.turn && d.open || m.roundOver, within: 200);
    hands = false;
    expect(m.roundOver, false, reason: 'a partida acabou antes da pergunta ${n + 1}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('bots finish matches in house', () async {
    final times = <double>[];
    var asked = 0, checks = 0, wins = 0;
    for (var seed = 0; seed < 16; seed++) {
      final s = Sim(GameMode.house, seed);
      times.add(await s.play(ritual: seed.isEven, seed: seed));
      asked += s.m.asked;
      checks += s.checks;
      if (s.m.matchWinner == 0) wins++;
    }
    times.sort();
    // ignore: avoid_print
    print('house: median ${(times[8] / 60).toStringAsFixed(1)} min, longest ${(times.last / 60).toStringAsFixed(1)}, $asked questions, $checks checks, $wins wins of 16');
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('a folha de hoje sai de baixo da conta da Casa, menos da dela mesma, e um toque leva até lá', () async {
    const today = Day(2026, 12, 31), hanging = (day: today, wait: null);
    for (final (mode, day, there) in const [(GameMode.house, null, hanging), (GameMode.house, today, null), (GameMode.quick, null, null)]) {
      final s = Sim(mode, 5, day: day), d = s.d;
      d.hangs = (together) => together ? hanging : null;
      await s.play();
      expect(d.hanging, there, reason: '$mode, $day');
      if (there == null) continue;
      d.end(After.leaf);
      expect(await d.after, After.leaf);
      expect((d.marks, d.closed), (null, true));
    }
  });

  test('quem solta cedo ganha outros dois cartuchos uma vez; na segunda, vale como ninguém', () async {
    final s = await seated(3);
    for (final last in const [false, true]) {
      if (last) s.hands = true;
      if (!last) await s.fire(0);
      await s.until(() => s.d.front != null, within: 90);
      s.hands = false;
      final before = s.stand, f = await s.answer();
      await s.run(1);
      s.d.eyeUp(0);
      await s.until(() => s.d.slip != null, within: 8);
      expect(f.missing, [true, false]);
      expect(s.d.slip, last ? Slip.counts : Slip.again);
      if (!last) {
        // Nothing has happened yet, and it asks again.
        expect(s.stand, before);
        await s.until(() => s.d.front != null && s.d.front != f, within: 10);
        expect(s.stand, before);
        final g = await s.answer();
        s.d.eyeUp(0);
        await s.run(.2);
        s.d.eyeDown(0);
        await s.until(() => g.state == StepState.shut, within: 8);
        expect(g.valid, isTrue, reason: 'coming back before the last beat chooses nothing');
        expect(g.steps, [true, true]);
      } else {
        await s.until(() => s.d.stepped != null, within: 6);
        expect(s.d.stepped, [false, false]);
      }
      await s.until(() => s.d.stepped == null && s.d.slip == null && s.d.front == null, within: 20);
    }
    s.hands = true;
    await s.until(() => s.d.open && s.d.phase == Phase.turn || s.m.roundOver, within: 30);
    s.check('after both slips');
  });

  /// What is there to be read, frame by frame, from here until [end]: the paper,
  /// where the question is, and whether shells stand on the table. Each different
  /// moment once, with the seconds it lasted.
  Future<List<(String?, StepState?, bool, double)>> watch(Sim s, bool Function() end) async {
    final seen = <(String?, StepState?, bool, double)>[];
    var from = s.t;
    while (!end()) {
      final c = s.d.caption, now = (c?.text, s.d.front?.state, s.stage.shells.any((e) => e is StandingShell));
      if (seen.isEmpty || (seen.last.$1, seen.last.$2, seen.last.$3) != now) {
        seen.add((now.$1, now.$2, now.$3, 0));
        from = s.t;
      }
      await s.step();
      seen.last = (now.$1, now.$2, now.$3, s.t - from);
      if (s.t - from > 60) fail('nothing new after $now');
    }
    return seen;
  }

  double needs(Dica d) => 1 + d.texto.length / 18;

  test('na primeira pergunta do aparelho há uma ordem de cada vez, e tempo de ler cada uma', () async {
    final s = await seated(3, learnt: false), d = s.d;
    await s.fire(0);
    await s.until(() => s.m.houseTurn);
    final coming = await watch(s, () => d.front != null);
    // The silence comes alone: nothing on the table yet, and nobody has to do anything.
    final quiet = coming.indexWhere((e) => e.$1 == Dica.casaSilencio.texto);
    expect(quiet, isNonNegative, reason: '$coming');
    expect(coming[quiet].$3, false, reason: 'ainda não há cartucho na mesa');
    expect(coming[quiet].$4, greaterThan(needs(Dica.casaSilencio)));
    expect({for (final (text, _, shells, _) in coming.skip(quiet + 1)) (text, shells)}, {(null, false), (null, true)}, reason: 'o papel sai antes de os cartuchos descerem');

    // Then both have to hold, and that is all there is, however long they take.
    final idle = s.t;
    final waiting = await watch(s, () => s.t - idle > 12);
    expect({for (final e in waiting) (e.$1, e.$2)}, {(null, StepState.invite)});
    expect(d.whispers, isNull);

    d
      ..eyeDown(0)
      ..eyeDown(1);
    await s.until(() => d.front?.state == StepState.asking, within: 6);
    final f = d.front!, asked = await watch(s, () => f.beats > 0);
    // What they see, when they choose, and what it costs: nobody may ask, so all of it is
    // read before the first beat.
    expect([for (final e in asked) e.$1], [Dica.casaOlho.texto, Dica.casa.texto, Dica.casaLeva.texto, null]);
    for (final (i, rule) in const [Dica.casaOlho, Dica.casa, Dica.casaLeva].indexed) {
      expect(asked[i].$4, greaterThanOrEqualTo(needs(rule) - .04), reason: rule.name);
    }
    expect(asked.last.$4, greaterThan(1.5), reason: 'depois de ler, ainda dá tempo de pensar');
    expect(d.hints, containsAll([Dica.casaSilencio.name, Dica.casaOlho.name, Dica.casa.name, Dica.casaLeva.name]));

    // The second question is like any other.
    await s.until(() => f.state == StepState.shut, within: 4);
    s.hands = true;
    await s.until(() => d.front != null && d.front != f || s.m.roundOver, within: 90);
    expect((d.front!.bars, d.caption), (1, null));
  });

  test('se o jogo some da tela no meio da lição, ela recomeça e diz tudo de novo', () async {
    final s = await seated(3, learnt: false), d = s.d;
    await s.fire(0);
    await s.answer();
    await s.run(1);
    expect(d.caption?.text, Dica.casaOlho.texto);
    d.interrupted();
    await s.run(.3);
    d.resume();
    await s.run(1);
    expect(d.front?.state, StepState.invite);
    expect([d.caption?.rule ?? false, d.hints.contains(Dica.casa.name)], [false, false]);
    await s.answer();
    final again = await watch(s, () => d.front!.beats > 0);
    expect([for (final e in again) e.$1], [Dica.casaOlho.texto, Dica.casa.texto, Dica.casaLeva.texto, null]);
  });

  test('quem já conhecia a mesa lê a regra do silêncio uma vez, e nenhuma lição', () async {
    // What a phone with the last version knows: the hint of the third beat as it was then.
    final s = await seated(3, news: const [Dica.casaSilencio]), d = s.d;
    await s.fire(0);
    await s.until(() => s.m.houseTurn);
    final coming = await watch(s, () => d.front != null);
    expect(coming.map((e) => e.$1), contains(Dica.casaSilencio.texto));
    expect(d.front!.bars, 1);
    final f = await s.answer(), asked = await watch(s, () => f.state == StepState.shut);
    expect({for (final e in asked) e.$1}, {null}, reason: 'só os cochichos de sempre');
    s.hands = true;
    await s.until(() => d.front != null && d.front != f || s.m.roundOver, within: 90);
    expect(d.caption?.text, isNot(Dica.casaSilencio.texto));

    // Left to luck nobody sees anything, and there is nothing to keep quiet about.
    final l = await seated(3, news: const [Dica.casaSilencio], setup: const TableSetup(byLuck: true));
    await l.fire(0);
    l.hands = true;
    await l.until(() => l.m.asked == 1 && l.d.open || l.m.roundOver, within: 60);
    expect(l.d.hints, isNot(contains(Dica.casaSilencio.name)));
    expect(l.d.canTell, false);
  });

  test('na primeira pergunta espelhada o papel avisa, com tempo para ler e para ver', () async {
    final s = await seated(3, depth: Cellar.bottom, news: const [Dica.casaEspelho]), d = s.d;
    s.hands = true;
    await s.until(() => d.front != null);
    expect([s.m.mirrored, d.front!.first], [false, StepIn.beat], reason: 'a primeira nunca é espelhada, e no fundo há pressa');
    final first = d.front;
    await s.until(() => d.front != null && d.front != first && s.m.mirrored, within: 120);
    s.hands = false;
    final f = await s.answer();
    expect(f.first, StepIn.bar * 2, reason: 'ninguém tem pressa enquanto há o que ler');
    expect(d.knownBy(0).single.$2, s.stage.shells.whereType<StandingShell>().singleWhere((e) => e.pos == StandingShell.place(d.sideOf(0))).kind, reason: 'cada pessoa vê o seu');
    final asked = await watch(s, () => f.beats > 0);
    expect([for (final e in asked) e.$1], [Dica.casaEspelho.texto, null]);
    expect(asked.first.$4, greaterThan(needs(Dica.casaEspelho)));
    expect(d.whispers, isNull);
  });

  test('quem espera segura FALAMOS, a casa acende uma, e quem joga nem para de ler', () async {
    final s = await seated(3), d = s.d;
    expect([s.m.canTell, d.canTell], [false, false], reason: 'ninguém perguntou nada ainda');
    await s.past(1);
    final me = d.asked, other = 1 - me;
    s
      ..row(5)
      ..deal(me, 0, Item.coin);
    d.tapItem(d.sideOf(me), 0);
    expect(d.canTell, true);
    // Whoever has the turn has nothing of the kind on that pad.
    d.padDown(other, 0);
    await s.run(.85);
    expect(s.m.talked, 0);
    d.padUp(other);
    await s.run(.3);
    d.padDown(other, 0);
    await s.run(Core.holdSeconds + .05);
    expect([s.m.talked, s.m.flames, d.canTell, d.heard], [1, 6, false, null]);
    expect((d.phase, d.open, d.asked, d.seats[me].card), (Phase.turn, true, me, (me, 0)), reason: 'nada mudou para quem joga');
    expect(says(Fala.casaFalou, d.caption?.text, 'acende'), true, reason: d.caption?.text);
    s.check('assim que segurou');
    await s.run(3);
    expect(s.stage.cups.where((c) => c.lit).map((c) => c.power), everyElement(closeTo(1, .01)));
    // Once for each question.
    d.padDown(other, 0);
    await s.run(1.2);
    expect(s.m.talked, 1);
    // Now the shot goes as if nothing had been said.
    d.closeCard(me);
    s.load([Shell.live, Shell.live]);
    await s.fire(0);
    await s.until(() => d.front != null, within: 20);
    expect(s.m.flames, 5);
  });

  test('com a fileira cheia a casa anota, e cobra assim que couber', () async {
    final s = await seated(3), d = s.d;
    await s.past(1);
    s
      ..row(8)
      ..load([Shell.live, Shell.live, Shell.live]);
    d.padDown(1 - d.asked, 0);
    await s.run(1);
    expect([s.m.talked, s.m.flames, s.m.owedFlames, d.heard], [1, 8, 1, Rotulo.casaAnotou]);
    expect(s.ears.played, contains('house_hears'), reason: 'o gesto responde na hora');
    // What it was saying about the question can still be read.
    await s.until(() => says(Fala.casaFalou, d.caption?.text, 'anota'), within: 2.5);
    await s.until(() => d.heard == null, within: 2);
    s.check('anotada');
    final words = <String>[];
    d.addListener(() {
      if (d.caption?.text case final t? when words.lastOrNull != t) words.add(t);
    });
    await s.fire(0);
    expect([s.m.flames, s.m.owedFlames], [8, 0], reason: 'o tiro apagou uma, e a que estava anotada acendeu');
    await s.until(() => s.stage.cups.any((c) => !c.lit), within: 4);
    await s.until(() => s.stage.cups.every((c) => c.lit), within: 6);
    expect(words.any((t) => says(Fala.casaCobra, t)), true, reason: '$words');
    expect(s.ears.played.where((n) => n == 'house_hears'), hasLength(2));
  });

  test('o polegar que já segurava FALAMOS quando a outra pessoa atira conta; um toque não', () async {
    for (final (late, counts) in const [(.5, true), (.1, false)]) {
      final s = await seated(3), d = s.d;
      await s.past(1);
      final me = d.asked, other = 1 - me;
      s
        ..row(5)
        ..load([Shell.blank, Shell.blank]);
      d.padDown(me, 0);
      await s.run(Core.holdSeconds - late);
      d.padDown(other, 0);
      await s.until(() => d.phase != Phase.turn, within: 2);
      expect([s.m.talked, s.m.flames], counts ? [1, 6] : [0, 5]);
      expect(d.holds, [null, null]);
      // The gun is turning and the table keeps quiet: the plates say that it counted.
      expect([d.caption?.text, d.heard], [null, counts ? Rotulo.casaAcendeu : null]);
      await s.run(2.2);
      expect(d.heard, isNull);
      await s.until(() => d.front != null, within: 20);
      expect(s.stage.cups.where((c) => c.lit).length, s.m.flames);
    }
  });

  test('sem a voz da Mesa, são as placas que dizem que o FALAMOS valeu', () async {
    final s = await seated(3, setup: const TableSetup(voiceOn: false)), d = s.d;
    await s.past(1);
    s
      ..row(5)
      ..load([Shell.live, Shell.live]);
    d.padDown(1 - d.asked, 0);
    await s.run(Core.holdSeconds + .05);
    expect([s.m.flames, d.caption?.text, d.heard], [6, null, Rotulo.casaAcendeu]);
  });

  test('o bilhete do silêncio só conta como lido depois de dar tempo de ler', () async {
    final s = await seated(3, news: const [Dica.casaSilencio]), d = s.d, rule = Dica.casaSilencio;
    var saved = 0;
    d.onHint = () => saved++;
    await s.fire(0);
    await s.until(() => d.caption?.text == rule.texto, within: 20);
    await s.run(1);
    expect([d.hints.contains(rule.name), saved], [false, 0], reason: 'quem fecha o jogo agora lê de novo na volta');
    await s.until(() => d.front != null, within: 10);
    expect([d.hints.contains(rule.name), saved], [true, 1]);

    // Nor has whoever gets up from the table in the middle of the lesson.
    final l = await seated(3, learnt: false);
    await l.fire(0);
    await l.answer();
    await l.until(() => l.d.caption?.text == Dica.casaOlho.texto, within: 6);
    l.d
      ..interrupted()
      ..leaveDown(0);
    await l.run(Core.holdSeconds + .2);
    expect(l.d.closed, isTrue);
    expect(l.d.hints, isNot(anyOf(contains(Dica.casaOlho.name), contains(Dica.casa.name), contains(Dica.casaLeva.name))));
  });

  test('do sexto degrau em diante, o que a Mesa dizia sai da frente das batidas', () async {
    for (final depth in const [Cellar.mute, Cellar.hurry, Cellar.bottom]) {
      final s = await seated(3, depth: depth), d = s.d;
      await s.fire(0);
      await s.until(() => d.front?.state == StepState.invite, within: 20);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.ready, within: 6);
      d.speak(d.voice.dizer(Fala.casaCobra), hold: 6, now: true);
      expect(d.caption, isNotNull);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
      expect(d.caption, d.match.under(Cellar.hurry) ? isNull : isNotNull, reason: depth.name);
    }
  });

  test('o papel do FALAMOS é só de quem espera, sai com o gesto, e volta se ninguém pôde ler', () async {
    final s = await seated(3, news: const [Dica.casaFalamos]), d = s.d, rule = Dica.casaFalamos;
    // There is another one to be read first, and the shot does not wait for either.
    d.hints.remove(Dica.casaItens.name);
    s.load([Shell.blank, Shell.blank, Shell.blank]);
    await s.fire(0);
    await s.past(1);
    expect(d.caption?.text, Dica.casaItens.texto);
    await s.fire(0);
    await s.until(() => d.front != null, within: 20);
    expect([d.caption?.rule ?? false, d.hints.contains(rule.name)], [false, false], reason: 'não deu tempo de ler');
    await s.past(2);
    await s.until(() => d.caption?.text == rule.texto, within: 4);
    expect((d.caption!.to, d.caption!.rule), (1 - d.asked, true));
    d.padDown(1 - d.asked, 0);
    await s.run(1);
    expect(d.caption?.text, isNot(rule.texto));
    expect(d.hints, contains(rule.name));
    await s.past(3);
    await s.run(.3);
    expect(d.caption?.text, isNot(rule.texto), reason: 'uma vez só');
  });

  test('três certas seguidas em silêncio e a Mesa desconfia, no máximo duas vezes', () async {
    for (final honest in const [false, true]) {
      final s = await seated(3), d = s.d;
      // Two people who never misread each other.
      s.sharp = true;
      final wondered = <int>[];
      d.addListener(() {
        if (says(Fala.casaDesconfia, d.caption?.text) && wondered.lastOrNull != s.m.asked) wondered.add(s.m.asked);
      });
      for (var n = 1; !s.m.roundOver && n < 16; n++) {
        s.hands = true;
        await s.until(() => s.m.asked == n && d.phase == Phase.turn && d.open || s.m.roundOver, within: 200);
        // It is about reading each other, and not about how the match goes.
        if (!s.m.roundOver) s.row(8);
        s.m.lives.fillRange(0, 2, 3);
        for (final side in s.stage.candles) {
          side.forEach(s.stage.light);
        }
        if (honest && d.canTell) {
          s.hands = false;
          d.padDown(1 - d.asked, 0);
          await s.run(1);
        }
      }
      expect(s.m.inTune, greaterThan(8));
      expect(wondered, honest ? isEmpty : hasLength(2));
      if (!honest) expect(wondered.first, greaterThanOrEqualTo(3));
    }
  });

  test('sair do jogo no meio da pergunta volta ao convite, com os mesmos cartuchos', () async {
    final s = await seated(5);
    await s.fire(0);
    final f = await s.answer();
    await s.run(1.2);
    final seen = [s.d.knownBy(0), s.d.knownBy(1)].map((e) => '$e').toList();
    expect(s.d.knownBy(0).single.$2, isNot(null));
    s.d.interrupted();
    await s.run(.3);
    expect(s.d.paused, isTrue);
    s.d.resume();
    await s.run(1);
    expect(s.d.front, same(f));
    expect(f.state, StepState.invite);
    expect([s.d.knownBy(0), s.d.knownBy(1)].map((e) => '$e').toList(), seen);
    await s.answer();
    await s.until(() => f.state == StepState.shut, within: 8);
    expect(f.valid, isTrue);
  });

  test('a pausa pedida no convite vale na hora, e no meio da pergunta espera por ela', () async {
    final s = await seated(6);
    await s.fire(0);
    await s.until(() => s.d.front?.state == StepState.invite, within: 20);
    s.d.askPause();
    expect(s.d.paused, isTrue);
    s.d.resume();
    final f = await s.answer();
    s.d.askPause();
    expect(s.d.paused, isFalse);
    await s.until(() => s.d.paused, within: 40);
    expect(f.state, StepState.shut);
    s.d.resume();
  });

  test('valem as duas bandejas: o cartão abre no lado da bandeja, e o item sai dela', () async {
    final s = await seated(4), me = s.d.asked, other = 1 - me;
    expect(s.m.items[other].where((e) => e != null), isNotEmpty);
    s.m.items[other][0] = Item.coin;
    s.d.tapItem(s.d.sideOf(other), 0);
    await s.run(.5);
    expect(s.d.seats[other].card, (other, 0));
    expect(s.d.seats[me].card, isNull);
    s.d.useCard();
    await s.until(() => s.m.items[other][0] == null, within: 2);
    await s.until(() => s.d.open && s.d.phase == Phase.turn, within: 12);
    s.check('after an item of the other tray');
    expect(s.d.asked, me);
  });

  test('o papel da regra sai quando a Casa pergunta, e volta se ninguém pôde ler', () async {
    for (final hasty in const [true, false]) {
      // Somebody new, with one more rule to read before this one.
      final s = await seated(3, learnt: false), rule = Dica.casaItens;
      if (!hasty) await s.run(8);
      await s.fire(0);
      await s.until(() => s.d.front != null, within: 20);
      expect(s.d.caption?.text, isNot(rule.texto));
      expect(s.d.hints.contains(rule.name), !hasty);
      if (!hasty) continue;
      s.hands = true;
      await s.until(() => s.d.caption?.text == rule.texto, within: 40);
      expect(s.d.front, isNull);
    }
  });

  test('a Casa agradece a vela que alguém deu de graça', () async {
    final s = await seated(3), me = s.d.asked, words = <String>{};
    s.load([Shell.live, Shell.live, Shell.blank]);
    s.d.addListener(() {
      if (s.d.caption case final c? when !c.rule) words.add(c.text);
    });
    final lives = s.m.lives[me];
    await s.fire(1);
    await s.until(() => s.d.front != null, within: 20);
    expect(s.m.lives[me], lives - 1);
    final thanks = {for (final l in falas[Fala.casaAgradece]!) l.replaceAll('{vez}', s.d.names[me])};
    expect(words.intersection(thanks), hasLength(1), reason: '$words');
  });

  test('depois da primeira vela dada, um papel diz que vazio na Casa não custa nada', () async {
    for (final given in const [true, false]) {
      final s = await seated(3), rule = Dica.casaVela;
      s.d.hints.remove(rule.name);
      s.load([Shell.live, Shell.blank, Shell.blank]);
      expect(s.d.caption?.text, isNot(rule.texto));
      await s.fire(given ? 1 : 0);
      s.hands = true;
      await s.until(() => s.d.front != null, within: 20);
      expect(s.d.hints, isNot(contains(rule.name)), reason: 'é a vez da Casa');
      // Whoever plays next reads it before deciding, and both people can.
      await s.until(() => s.d.open && s.d.phase == Phase.turn, within: 40);
      expect((s.d.caption?.text, s.d.caption?.to), given ? (rule.texto, null) : isNot((rule.texto, null)));
    }
  });
}
