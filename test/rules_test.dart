import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game/table.dart';

Match duel(List<Shell> shells, {List<Item> mine = const [], List<Item> his = const []}) =>
    table(GameMode.classic, shells, mine: mine, his: his);

void main() {
  group('a vez', () {
    test('vazio em si mantém a vez', () {
      final m = duel([V, C]);
      final r = m.shoot(0);
      expect((r.turnPassed, m.turn, m.lives[0], m.selfBlanks[0]), (false, 0, 2, 1));
    });
    test('cheio em si fere e passa', () {
      final m = duel([C, C])..shoot(0);
      expect((m.turn, m.lives[0]), (1, 1));
    });
    test('vazio em rival passa', () {
      final m = duel([V, C])..shoot(1);
      expect((m.turn, m.lives[1]), (1, 2));
    });
    test('o round acaba na última vela e o resto da câmara é descartado', () {
      final m = duel([C, V, C, C, V])
        ..shoot(1)
        ..shoot(0);
      final r = m.shoot(1);
      expect((r.killed, r.turnPassed, m.roundOver, m.roundWinner), (true, false, true, 0));
      expect(m.chamber, isEmpty);
    });
    test('nova carga não muda a vez, nem depois do alicate tirar o último', () {
      final m = duel([C], mine: [Item.pliers])..use(0, 0);
      expect(m.chamber, isEmpty);
      m.load();
      expect(m.turn, 0);
    });
  });

  group('estouro', () {
    test('vazio passa a vez, ao contrário do tiro em si', () {
      final m = duel([V, C]);
      final r = m.timeout();
      expect((r.forced, r.target, r.damage, r.turnPassed, m.turn), (true, 0, 0, true, 1));
      expect(m.selfBlanks[0], 0);
    });
    test('com serra vale dois em você, e conta como golpe final', () {
      final m = duel([C], mine: [Item.saw])..use(0, 0);
      final r = m.timeout();
      expect((r.damage, r.killed, r.wasSawed), (2, true, true));
      m.finishRound();
      expect(m.summary().blow, FinalBlow.timeout);
    });
    test('com rival nas algemas elas quebram e a vez volta', () {
      final m = duel([V, C], mine: [Item.cuffs])..use(0, 0);
      final r = m.timeout();
      expect((r.cuffsBroke, r.turnPassed, m.turn, m.cuffed[1]), (true, false, 0, false));
    });
  });

  group('itens', () {
    test('serra dobra um tiro só, cheio ou vazio', () {
      final m = duel([C, V, C], mine: [Item.saw, Item.saw])..use(0, 0);
      expect(m.blocked(Item.saw), isNotNull);
      expect(m.shoot(1).killed, true);
      final n = duel([V, C], mine: [Item.saw])..use(0, 0);
      expect(n.shoot(1).wasSawed, true);
      expect((n.sawed, n.shoot(0).damage), (false, 1));
    });
    test('serra sem tiro se perde na nova carga, e o resultado conta', () {
      final m = duel([V], mine: [Item.saw, Item.pliers])
        ..use(0, 0)
        ..use(0, 1);
      expect(m.sawed, true);
      expect(m.load().mended, true);
      expect(m.sawed, false);
    });
    test('algemas pulam uma vez só, e imunizam até a pessoa jogar', () {
      final m = duel([V, V, V, V, V], mine: [Item.cuffs])..use(0, 0);
      final r = m.shoot(1);
      expect((r.cuffsBroke, r.turnPassed, m.turn), (true, false, 0));
      expect(m.blocked(Item.cuffs), 'Rival acabou de se soltar');
      m.shoot(1);
      expect(m.turn, 1);
      m.shoot(0);
      expect((m.turn, m.blocked(Item.cuffs)), (0, null));
    });
    test('moeda inverte e alicate ejeta', () {
      final m = duel([V, C, C], mine: [Item.coin, Item.pliers])..use(0, 0);
      expect((m.chamber.first, m.flipped), (C, true));
      expect(m.use(0, 1).shell, C);
      expect((m.chamber.length, m.flipped), (2, false));
    });
    test('a Aspirine precisa de vela apagada', () {
      final m = duel([C], mine: [Item.aspirin]);
      expect(m.blocked(Item.aspirin), isNotNull);
      m.lives[0] = 1;
      expect(m.blocked(Item.aspirin), isNull);
      expect((m.use(0, 0).delta, m.lives[0]), (1, 2));
    });
  });

  group('palitinho', () {
    test('soma par é de quem usou; quem não mostrou perde', () {
      for (final me in [0, 1]) {
        for (final (mine, his, won) in [
          (1, 1, true),
          (2, 2, true),
          (1, 2, false),
          (2, 1, false),
          (1, 0, true),
          (2, 0, true),
          (0, 1, false),
          (0, 2, false),
          (0, 0, false),
        ]) {
          final m = duel([V, C])..turn = me;
          m.items[me][0] = Item.sticks;
          m.items[1 - me][3] = Item.saw;
          m.use(me, 0);
          final hands = me == 0 ? [mine, his] : [his, mine];
          final r = m.settleSticks(hands[0], hands[1]);
          expect([r.fingers, r.winner], [hands, won ? me : 1 - me]);
          expect((m.phase, m.turn), (won ? MatchPhase.take : MatchPhase.idle, me));
          if (!won) expect((held(m, me), held(m, 1 - me)), (0, 1), reason: 'só o palitinho se perde');
        }
      }
    });
    test('quem ganha leva o item que escolher, e já pode usar', () {
      final m = duel([V, C], mine: [Item.coin, Item.sticks], his: [Item.saw, Item.cuffs])
        ..use(0, 1)
        ..settleSticks(2, 2);
      expect(m.take(1), (item: Item.cuffs, from: 1, to: 1));
      expect(m.items[0].take(2), [Item.coin, Item.cuffs]);
      expect(m.items[1].take(2), [Item.saw, null]);
      expect(m.phase, MatchPhase.idle);
      m.use(0, 1);
      expect(m.cuffed[1], true);
    });
    test('sem escolha, sai um qualquer do outro lado', () {
      final seen = <Item>{};
      for (var seed = 0; seed < 40; seed++) {
        final m = table(GameMode.classic, [V], mine: [Item.sticks], his: [Item.saw, Item.cuffs, Item.coin], seed: seed)
          ..use(0, 0)
          ..settleSticks(1, 1);
        seen.add(m.take(null).item);
        expect((held(m, 0), held(m, 1)), (1, 2));
      }
      expect(seen, {Item.saw, Item.cuffs, Item.coin});
    });
    test('não sai com a bandeja do outro lado vazia', () {
      final m = duel([V, C], mine: [Item.sticks]);
      expect(m.blocked(Item.sticks), 'Nada para ganhar do outro lado');
      m.items[1][5] = Item.aspirin;
      expect(m.blocked(Item.sticks), isNull);
    });
    test('enquanto a disputa não acaba, nada mais vale', () {
      final m = duel([V, C], mine: [Item.sticks, Item.coin], his: [Item.saw])..use(0, 0);
      void stuck() {
        expect((m.duel, m.blocked(Item.coin)), (true, 'A disputa ainda não acabou'));
        expect(() => m.shoot(0), throwsAssertionError);
        expect(() => m.use(0, 1), throwsAssertionError);
        expect(() => m.timeout(), throwsAssertionError);
      }

      stuck();
      m.settleSticks(1, 1);
      stuck();
      expect(m.fuseSeconds, 8, reason: 'a escolha tem prazo');
      m.take(0);
      expect((m.duel, m.blocked(Item.coin)), (false, null));
    });
  });

  group('corda', () {
    test('o cartucho vai em quem perdeu, e a vez fica com quem usou', () {
      for (final me in [0, 1]) {
        for (final winner in [0, 1]) {
          for (final shell in [C, V]) {
            final m = duel([shell, V, C])..turn = me;
            m.items[me][0] = Item.rope;
            m.use(me, 0);
            expect((m.duel, m.chamber.length), (true, 3));
            final r = m.settleRope(winner)!, hurt = shell == C ? 1 : 0;
            expect((r.shell, r.shooter, r.target, r.damage, r.rope), (shell, winner, 1 - winner, hurt, true));
            expect((r.turnPassed, m.turn, m.chamber.length, m.duel), (false, me, 2, false));
            expect((m.lives[winner], m.lives[1 - winner], m.damageDealt[winner]), (2, 2 - hurt, hurt));
          }
        }
      }
    });
    test('arrebentou: nada dispara, só a corda se perde', () {
      final m = duel([C, V], mine: [Item.saw, Item.rope])
        ..use(0, 0)
        ..use(0, 1);
      expect(m.settleRope(null), isNull);
      expect((m.chamber.length, m.sawed, m.turn, held(m, 0), m.duel), (2, true, 0, 0, false));
    });
    test('serra e madrugada valem dois, e a serra se gasta', () {
      final m = duel([V, C, C], mine: [Item.saw, Item.rope, Item.rope])
        ..use(0, 0)
        ..use(0, 1);
      expect((m.settleRope(0)!.wasSawed, m.sawed), (true, false));
      m.loads = GameMode.classic.lateLoad;
      m.use(0, 2);
      final r = m.settleRope(1)!;
      expect((r.damage, r.killed, m.roundOver, m.roundWinner), (2, true, true, 1));
      m.finishRound();
      expect(m.summary().blow, FinalBlow.rope);
    });
    test('algemas não impedem a disputa, nem se gastam nela', () {
      final m = duel([V, V, V], mine: [Item.cuffs, Item.rope])
        ..use(0, 0)
        ..use(0, 1)
        ..settleRope(1);
      expect(m.cuffed[1], true);
      expect((m.shoot(1).cuffsBroke, m.turn), (true, 0));
    });
    test('na última vela acaba o round, para qualquer lado', () {
      for (final me in [0, 1]) {
        for (final winner in [0, 1]) {
          final m = duel([C, V])
            ..turn = me
            ..lives.setAll(0, [1, 1]);
          m.items[me][0] = Item.rope;
          m.use(me, 0);
          final r = m.settleRope(winner)!;
          expect((r.killed, r.target, m.roundOver, m.roundWinner), (true, 1 - winner, true, winner));
          expect(m.chamber, isEmpty);
          m.finishRound();
          expect((m.summary().blow, m.wins[winner], m.nextStarter), (FinalBlow.rope, 1, 1 - winner));
        }
      }
    });
    test('no último cartucho vem carga nova, com a mesma pessoa', () {
      final m = duel([V], mine: [Item.rope])
        ..use(0, 0)
        ..settleRope(1);
      expect(m.chamber, isEmpty);
      m.load();
      expect(m.turn, 0);
    });
  });

  group('espiada', () {
    test('conhecido por quem espiou anda com a câmara e segue a moeda', () {
      final m = duel([V, C, V], mine: [Item.magnifier, Item.coin])..use(0, 0);
      expect([m.knownBy(0), m.knownBy(1)], [[(1, V)], []]);
      m.use(0, 1);
      expect(m.knownBy(0), [(1, C)]);
      m.shoot(1);
      expect(m.knownBy(0), isEmpty);
    });
    test('a venda mostra os próximos cartuchos em ordem, só a quem usou', () {
      final m = duel([V, C, V, C], mine: [Item.blindfold]);
      expect(m.use(0, 0).seen, [(1, V), (2, C)]);
      expect([m.knownBy(0), m.knownBy(1)], [[(1, V), (2, C)], []]);
      m.shoot(0);
      expect(m.knownBy(0), [(1, C)]);
    });
    test('a venda mostra os que houver: 1 de 1, e o limite de 8', () {
      expect(duel([C], mine: [Item.blindfold]).use(0, 0).seen, [(1, C)]);
      final all = [V, C, C, V, V, C, V, C];
      final m = duel(all, mine: [Item.blindfold]);
      expect(m.use(0, 0).seen, [for (var i = 0; i < blindfoldShells; i++) (i + 1, all[i])]);
      expect(m.knownBy(0).length, blindfoldShells);
    });
    test('venda e moeda: antes ou depois, vale o que a arma tem agora', () {
      final after = duel([V, C, V], mine: [Item.blindfold, Item.coin])
        ..use(0, 0)
        ..use(0, 1);
      expect(after.knownBy(0), [(1, C), (2, C)]);
      final before = duel([V, C, V], mine: [Item.coin, Item.blindfold])..use(0, 0);
      expect(before.use(0, 1).seen, [(1, C), (2, C)]);
    });
    test('a contagem da mesa não entrega o que a moeda fez', () {
      final m = duel([V, C, V, V], mine: [Item.coin]);
      expect((m.liveLeft, m.odds), (1, .25));
      m.use(0, 0);
      expect((m.liveLeft, m.odds, m.flipped), (1, .75, true));
      m.shoot(1);
      expect((m.liveLeft, m.chamber.length, m.flipped), (1, 3, false));
    });
  });
}
