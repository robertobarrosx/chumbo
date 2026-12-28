import 'package:chumbo/content/falas.dart';
import 'package:chumbo/content/linhas.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sim.dart';

/// Someone at the table of the house who knows its rules, up to the first turn.
Future<Sim> seated(int seed, {bool learnt = true}) async {
  final s = Sim(GameMode.house, seed);
  if (learnt) s.d.hints.addAll([for (final d in Dica.values) d.name]);
  s.d.play(first: 0);
  await s.until(() => s.d.phase == Phase.turn && s.d.open);
  s.hands = false;
  return s;
}

extension on Sim {
  /// What is in the gun, from the next shell on.
  void load(List<Shell> shells) => m.chamber
    ..clear()
    ..addAll(shells);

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

  test('na primeira pergunta, o que o olho mostra vem antes do que o polegar decide', () async {
    final s = await seated(3, learnt: false), d = s.d;
    await s.fire(0);
    await s.until(() => d.front?.state == StepState.invite, within: 40);
    await s.until(() => d.caption?.text == Dica.casaOlho.texto, within: 3);
    final said = <String>{};
    for (var i = 0; i < 12; i++) {
      await s.run(.5);
      if (d.caption case final c? when c.rule) said.add(c.text);
    }
    expect(said, {Dica.casaOlho.texto}, reason: 'antes de ver, não há o que escolher');
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await s.until(() => d.front?.state == StepState.asking, within: 6);
    await s.until(() => d.caption?.text == Dica.casa.texto, within: 2);
    // Se o jogo some da tela no meio, a lição recomeça e diz de novo.
    d.interrupted();
    await s.run(.3);
    d.resume();
    await s.run(1);
    expect(d.front?.state, StepState.invite);
    expect(d.caption?.text, isNot(Dica.casa.texto));
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await s.until(() => d.front?.state == StepState.asking, within: 6);
    await s.until(() => d.caption?.text == Dica.casa.texto, within: 2);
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
