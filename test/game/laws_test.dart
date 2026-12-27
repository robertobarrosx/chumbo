import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

Match law(Law l, List<Shell> shells, {List<Item> mine = const [], List<Item> his = const [], int seed = 1}) =>
    table(GameMode.chaos, shells, law: l, mine: mine, his: his, seed: seed);

/// Loads until [wanted] comes up, preparing the table with [before] each time.
(Match, LoadInfo) loadUntil(Law wanted, void Function(Match m) before) {
  for (var seed = 0; seed < 400; seed++) {
    final m = Match(GameMode.chaos, rng: Random(seed))..startRound(first: 0);
    for (var i = 0; i < 10; i++) {
      m.chamber.clear();
      before(m);
      final l = m.load();
      if (l.law == wanted) return (m, l);
    }
  }
  throw StateError('$wanted never came');
}

void main() {
  group('baralho', () {
    test('a primeira lei sai entre as três que se entendem na hora', () {
      final first = <Law>{};
      for (var s = 0; s < 100; s++) {
        final m = Match(GameMode.chaos, rng: Random(s))..startRound(first: 0);
        first.add(m.load().law!);
      }
      expect(first, {Law.dobro, Law.garrafa, Law.indenizacao});
    });

    // From the 8th load on, every card left may be one that cannot be played.
    test('nenhuma lei se repete antes de acabar o baralho', () {
      for (var s = 0; s < 2000; s++) {
        final m = Match(GameMode.chaos, rng: Random(s))..startRound(first: 0);
        final seen = <Law>[];
        for (var i = 0; i < 7; i++) {
          m.chamber.clear();
          m.lives[0] = 5 - i % 2;
          m.lives[1] = 3;
          seen.add(m.load().law!);
        }
        expect(seen.toSet().length, 7, reason: '$s: $seen');
      }
    });

    test('vira só da 3ª carga em diante e com velas diferentes; saque e firme nunca seguidas; dobro nunca na madrugada', () {
      final rng = Random(5);
      for (var g = 0; g < 400; g++) {
        final m = Match(GameMode.chaos, rng: rng)..startRound(first: 0);
        Law? before;
        for (var i = 1; i <= 24; i++) {
          m.chamber.clear();
          m.lives[1] = 1 + rng.nextInt(3);
          m.lives[0] = 1 + rng.nextInt(3);
          final tied = m.lives[0] == m.lives[1];
          final l = m.load().law!;
          if (l == Law.vira) expect(i >= 3 && !tied, true);
          if (l == Law.dobro) expect(m.late, false);
          expect({before, l}, isNot({Law.saque, Law.firme}));
          before = l;
        }
      }
    });

    test('a lei acaba junto com o round', () {
      final m = law(Law.dobro, [C])..lives[1] = 1;
      m
        ..shoot(1)
        ..finishRound()
        ..startRound(first: 0);
      expect((m.law, m.doubled), (null, false));
    });
  });

  test('dobro: cheio vale dois, serra não entra, e nada soma', () {
    final m = law(Law.dobro, [C, C], mine: [Item.saw]);
    expect(m.blocked(Item.saw), 'Já vale por dois');
    m.loads = GameMode.chaos.lateLoad;
    final r = m.shoot(1);
    expect((r.damage, r.wasSawed, m.lives[1]), (2, true, 4));
  });

  test('fartura: uma vela até o teto e dois itens além dos normais', () {
    final (m, l) = loadUntil(Law.fartura, (m) {
      m.lives.setAll(0, [6, 3]);
      m.items[0].fillRange(0, 8, null);
      m.items[1].fillRange(0, 8, Item.pliers);
      m.items[1].fillRange(0, 3, null);
    });
    expect([l.relit, m.lives], [[0, 1], [6, 4]]);
    expect((l.dealt[0].length, l.dealt[1].length, held(m, 1)), (4, 3, 8));
  });

  test('garrafa: a arma escolhe, os itens travam, e quem levou decide a vez', () {
    final sides = <int>{};
    for (var seed = 0; seed < 30; seed++) {
      final m = law(Law.garrafa, [V, C], mine: [Item.coin], seed: seed);
      expect(m.blocked(Item.coin), isNull);
      final t = m.spin();
      sides.add(t);
      expect(m.blocked(Item.coin), 'A arma já girou');
      final r = m.shoot(t);
      expect((r.target, r.turnPassed, m.spun), (t, t == 1, null));
      expect(m.blocked(Item.coin), isNull);
    }
    expect(sides, {0, 1});
    final (_, l) = loadUntil(Law.garrafa, (_) {});
    expect(l.shown.length, inInclusiveRange(3, 4));
  });

  test('garrafa: no estouro a arma não gira, vai em quem demorou', () {
    final r = law(Law.garrafa, [C, V]).timeout();
    expect((r.target, r.damage), (0, 1));
  });

  test('apagão só esconde a contagem', () {
    final (m, l) = loadUntil(Law.apagao, (_) {});
    expect((l.hidden, l.ordered), (true, false));
    expect(l.shown.length, m.chamber.length);
  });

  test('de cor: 6 a 8 cartuchos, 2 ou 4 cheios, na ordem real', () {
    final lives = <int>{};
    for (var i = 0; i < 40; i++) {
      final rng = Random(i);
      final m = Match(GameMode.chaos, rng: rng)..startRound(first: 0);
      for (var k = 0; k < 10; k++) {
        m.chamber.clear();
        final l = m.load();
        expect(l.ordered, l.law == Law.decor);
        if (l.law != Law.decor) continue;
        expect(l.shown, m.chamber);
        expect(l.shown.length, inInclusiveRange(6, 8));
        lives.add(l.live);
      }
    }
    expect(lives, {2, 4});
  });

  test('indenização: quem perde vela por tiro ganha 2 itens, o que couber, se seguir vivo', () {
    final m = law(Law.indenizacao, [C, C, V, C], his: List.filled(7, Item.pliers));
    expect(m.shoot(1).dealt.length, 1);
    final self = m.shoot(1);
    expect((self.target, self.dealt.length), (1, 0));
    final n = law(Law.indenizacao, [V, C, C])..lives[1] = 1;
    expect(n.shoot(1).dealt, isEmpty);
    expect(n.shoot(0).dealt.length, 2);
    final dead = n.shoot(1);
    expect([dead.killed, dead.dealt], [true, isEmpty]);
  });

  test('mão trocada: só os itens do outro lado, com efeito para quem usa', () {
    final m = law(Law.trocada, [C, V], mine: [Item.saw], his: [Item.aspirin, Item.pliers])..lives[0] = 3;
    expect(m.blocked(Item.saw), 'Hoje só valem os itens do outro lado');
    m.use(1, 0);
    expect([m.lives[0], held(m, 0), held(m, 1), m.itemsUsed], [4, 1, 1, [1, 0]]);
    m.shoot(1);
    expect(m.blocked(Item.saw, stolen: true), isNull);
  });

  test('mão trocada: palitinho não entra; a corda é da outra bandeja, mas quem usa é quem está na vez', () {
    final m = law(Law.trocada, [C, V], mine: [Item.saw], his: [Item.sticks, Item.rope]);
    expect(m.blocked(Item.sticks, stolen: true), 'As bandejas já estão trocadas');
    m.use(1, 1);
    final r = m.settleRope(0)!;
    expect((r.target, r.damage, m.turn, held(m, 1)), (1, 1, 0, 1));
  });

  group('corda sob uma lei', () {
    test('dose dupla: tira duas', () {
      final m = law(Law.dobro, [C], mine: [Item.rope])..use(0, 0);
      expect((m.settleRope(0)!.damage, m.lives[1]), (2, 4));
    });
    test('indenização: quem perdeu a vela ganha dois itens', () {
      final m = law(Law.indenizacao, [C, V], mine: [Item.rope, Item.rope])..use(0, 0);
      expect((m.settleRope(1)!.dealt.length, held(m, 0)), (2, 3));
      m.use(0, m.items[0].indexOf(Item.rope));
      expect(m.settleRope(1)!.dealt, isEmpty, reason: 'vazio não paga');
    });
    test('saque: a vez não passa, então não há saque', () {
      final m = law(Law.saque, [V, V, V], mine: [Item.rope])..use(0, 0);
      expect((m.settleRope(1)!.draw, m.drawPending, m.turn), (false, false, 0));
    });
    test('garrafa: só antes de girar', () {
      final m = law(Law.garrafa, [V, C], mine: [Item.rope]);
      expect(m.blocked(Item.rope), isNull);
      m.spin();
      expect(m.blocked(Item.rope), 'A arma já girou');
    });
  });

  group('saque', () {
    test('abre a carga e volta sempre que a vez passaria, menos no último cartucho', () {
      final (m, l) = loadUntil(Law.saque, (_) {});
      expect((l.draw, m.drawPending), (true, true));
      expect(l.shown.length, inInclusiveRange(3, 5));
      m.takeTurn(1);
      expect((m.turn, m.drawPending), (1, false));
      m.chamber
        ..clear()
        ..addAll([V, V, V, V]);
      expect(m.shoot(1).draw, false, reason: 'vazio em si joga de novo');
      expect(m.shoot(0).draw, true);
      m.takeTurn(1);
      expect(m.timeout().draw, true, reason: 'estouro também passa a vez');
      m.takeTurn(0);
      final last = m.shoot(1);
      expect((last.draw, last.turnPassed, m.turn), (false, true, 1));
    });

    test('sem chamar takeTurn vale a ordem normal', () {
      final m = law(Law.saque, [V, V, V]);
      expect(m.shoot(1).draw, true);
      m.shoot(1);
      expect(m.turn, 1);
    });

    test('não aceita algemas; quem já estava preso perde o primeiro saque e se solta', () {
      final (m, l) = loadUntil(Law.saque, (m) {
        m
          ..turn = 0
          ..cuffed[1] = true;
      });
      expect([l.freed, l.draw, m.turn, m.cuffed[1]], [[1], false, 0, false]);
      expect(m.blocked(Item.cuffs), isNotNull);
    });
  });

  test('firme: tremer custa uma vela, nunca a última, nunca depois do fim', () {
    final m = law(Law.firme, [V, C])..lives.setAll(0, [2, 1]);
    m.shoot(0);
    expect((m.flinch(0), m.flinch(0), m.flinch(1)), (1, 0, 0));
    expect(m.lives, [1, 1]);
    m.shoot(1);
    expect((m.roundOver, m.flinch(0)), (true, 0));
  });

  test('vira: velas, itens e algemas trocam de pessoa; a soma e a vez ficam', () {
    final (m, l) = loadUntil(Law.vira, (m) {
      m
        ..turn = 0
        ..lives.setAll(0, [2, 5])
        ..cuffed.setAll(0, [false, true])
        ..immune.setAll(0, [false, false]);
      m.items[0].setAll(0, [Item.saw, Item.coin, ...List.filled(6, null)]);
      m.items[1].setAll(0, List.filled(8, null));
    });
    expect([l.turned, m.lives, m.cuffed, m.turn], [true, [5, 2], [true, false], 0]);
    expect(m.items[1].sublist(0, 2), [Item.saw, Item.coin]);
    expect((l.dealt[0].length, l.dealt[1].length, held(m, 0), held(m, 1)), (2, 2, 2, 4));
    // Who holds the turn and wears the cuffs only misses the one after this.
    m.chamber
      ..clear()
      ..addAll([V, V, V]);
    m.shoot(1);
    expect(m.turn, 1);
    final r = m.shoot(0);
    expect((r.cuffsBroke, m.turn), (true, 1));
  });
}
