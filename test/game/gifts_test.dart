import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

/// Person 0 on the move, everything out of the drawer.
Match open(List<Shell> shells, {Law? law, List<Item> mine = const [], List<Item> his = const [], int seed = 1}) =>
    table(GameMode.chaos, shells, law: law, mine: mine, his: his, seed: seed, gifts: all);

void main() {
  group('santinho', () {
    test('segura um cheio de rival, e a vez passa como sempre', () {
      final m = open([C, V, C])..saints[1] = true;
      final r = m.shoot(1);
      expect((r.shell, r.damage, r.saint, r.killed, r.turnPassed), (C, 0, Saint.held, false, true));
      expect([m.lives, m.saints, m.turn], [[6, 6], [false, false], 1]);
      expect(m.damageDealt, [0, 0]);
    });

    test('um vazio também gasta, e rival pode queimar o seu de propósito', () {
      final m = open([V, C, V])..saints[1] = true;
      expect((m.shoot(1).saint, m.saints[1]), (Saint.fell, false));
      m.turn = 0;
      expect((m.shoot(1).damage, m.lives[1]), (1, 5), reason: 'o seguinte já não acha santinho');
    });

    test('vale para o tiro em si: o cheio não apaga vela mas passa a vez; o vazio joga de novo', () {
      final live = open([C, V], mine: [Item.saint])..use(0, 0);
      expect(live.saints, [true, false]);
      final a = live.shoot(0);
      expect((a.damage, a.saint, a.turnPassed, live.lives[0]), (0, Saint.held, true, 6));
      final blank = open([V, C], mine: [Item.saint])..use(0, 0);
      final b = blank.shoot(0);
      expect((b.saint, b.turnPassed, blank.turn, blank.saints[0]), (Saint.fell, false, 0, false));
    });

    test('segura também a corda, a garrafa, o pavio estourado e o troco', () {
      final rope = open([C, V], mine: [Item.rope])
        ..saints[1] = true
        ..use(0, 0);
      expect((rope.settleRope(0)!.saint, rope.lives[1]), (Saint.held, 6));

      final bottle = open([C, V], law: Law.garrafa)..saints.setAll(0, [true, true]);
      final at = bottle.spin(), b = bottle.shoot(at);
      expect((b.saint, b.damage, bottle.saints[at], bottle.saints[1 - at]), (Saint.held, 0, false, true));

      final fuse = open([C, V])..saints[0] = true;
      final f = fuse.timeout();
      expect((f.saint, f.damage, f.turnPassed), (Saint.held, 0, true));

      final troco = open([C, C, V], law: Law.troco)..saints[0] = true;
      final t = troco.shoot(1);
      expect((t.damage, t.back!.saint, t.back!.damage), (1, Saint.held, 0));
      expect([troco.lives, troco.saints], [[6, 5], [false, false]]);
    });

    test('segura o cano serrado inteiro, e a serra se gasta com ele', () {
      final m = open([C, V], mine: [Item.saw])
        ..saints[1] = true
        ..use(0, 0);
      final r = m.shoot(1);
      expect((r.wasSawed, r.damage, r.saint, m.lives[1], m.sawed), (true, 0, Saint.held, 6, false));
    });

    test('salva a última vela', () {
      final m = open([C, V])
        ..saints[1] = true
        ..lives[1] = 1;
      final r = m.shoot(1);
      expect((r.killed, m.roundOver, m.lives[1], m.chamber.length), (false, false, 1, 1));
    });

    test('um em pé por pessoa, e o segundo espera na bandeja', () {
      final m = open([V, V, C], mine: [Item.saint, Item.saint])..use(0, 0);
      expect(m.blocked(Item.saint), 'Você já tem um santinho em pé');
      m.shoot(0);
      expect(m.blocked(Item.saint), null);
    });

    test('o que não é tiro não gasta: alicate, tremida na Mão firme, medo de perder a vez', () {
      final m = open([C, V, V], law: Law.firme, mine: [Item.pliers, Item.cuffs])
        ..saints.setAll(0, [true, true])
        ..use(0, 0)
        ..use(0, 1);
      expect(m.flinch(0), 1);
      expect([m.saints, m.lives], [[true, true], [5, 6]]);
    });

    test('perder vela é o que paga Indenização: com santinho, nada', () {
      final m = open([C, V], law: Law.indenizacao)..saints[1] = true;
      expect([m.shoot(1).dealt, held(m, 1)], [isEmpty, 0]);
    });

    test('Mão trocada: o santinho do outro lado protege quem usou', () {
      final m = open([C, V], law: Law.trocada, his: [Item.saint])..use(1, 0);
      expect(m.saints, [true, false]);
    });

    test('Vira a mesa leva o santinho junto com as velas', () {
      for (var seed = 0; seed < 400; seed++) {
        final m = Match(GameMode.chaos, rng: Random(seed), gifts: all)..startRound(first: 0);
        for (var i = 0; i < 8; i++) {
          m.chamber.clear();
          m.lives.setAll(0, [3, 5]);
          m.saints.setAll(0, [true, false]);
          if (m.load().law != Law.vira) continue;
          expect([m.lives, m.saints], [[5, 3], [false, true]]);
          return;
        }
      }
      fail('vira never came');
    });

    test('atravessa a carga, mas não a rodada', () {
      final m = open([C])..saints[0] = true;
      m.shoot(1);
      m.load();
      expect(m.saints[0], true);
      m.startRound(first: 0);
      expect(m.saints, [false, false]);
    });

    test('a conta final sabe quantos seguraram e quantos caíram, e ninguém escapou por sorte atrás de um', () {
      final m = open([C, V, V])
        ..lives[1] = 1
        ..saints[1] = true;
      m.shoot(1);
      m
        ..turn = 0
        ..saints[1] = true
        ..shoot(1)
        ..lives[1] = 0;
      final s = MatchStats.of(m.log)[1];
      expect((s.saintsHeld, s.saintsFell, s.closestCall), (1, 1, 0));
      expect(s.toJson(), containsPair('saintsHeld', 1));
    });
  });

  group('relógio', () {
    /// Person 0 used the watch, and both let go at [a] and [b].
    (Match, WatchResult) count(int? a, int? b, {List<Item> mine = const []}) {
      final m = open([V, V, V, C], mine: [Item.watch, ...mine])..use(0, 0);
      expect((m.phase, m.duel, m.fuseSeconds), (MatchPhase.watch, true, 0));
      return (m, m.settleWatch(a, b));
    }

    test('ganha quem chega mais perto de sete segundos, por cima ou por baixo', () {
      for (final (a, b, loser) in [
        (7000, 9000, 1),
        (6410, 8020, 1),
        (8020, 6410, 0),
        (0, 13900, 0),
        (13900, 0, 1),
        (6900, 7110, null),
        (6900, 7050, null),
        (7000, 7050, null),
        (7000, 7060, 1),
        (6940, 7000, 0),
      ]) {
        expect(count(a, b).$2.loser, loser, reason: '$a, $b');
      }
    });

    test('conta o que aparece na mesa, em centésimos', () {
      final (_, r) = count(6414, 8016);
      expect(r.times, [6410, 8020]);
      // 0,59 and 0,64 on the table: a tie, though 54 ms apart.
      expect(count(6414, 7640).$2.loser, null);
    });

    test('quem não solta perde; se ninguém solta, empata', () {
      for (final late in [null, watchLimit, watchLimit + 500]) {
        expect(count(late, 0).$2.loser, 0, reason: '$late');
        expect(count(0, late).$2.times, [0, null]);
        expect(count(late, late).$2.loser, null);
      }
    });

    test('quem perde fica como quem foi algemado: rival perde a próxima vez', () {
      final (m, r) = count(7000, 9000);
      expect([r.loser, m.cuffed, m.turn, m.phase], [1, [false, true], 0, MatchPhase.idle]);
      final shot = m.shoot(1);
      expect((shot.cuffsBroke, shot.turnPassed, m.turn), (true, false, 0));
      expect(m.immune, [false, true]);
    });

    test('quem usou e perdeu joga esta vez até o fim, e perde a próxima', () {
      final (m, _) = count(9000, 7000);
      expect([m.cuffed, m.turn], [[true, false], 0]);
      expect(m.shoot(1).turnPassed, true);
      final shot = m.shoot(0);
      expect((shot.cuffsBroke, m.turn), (true, 1));
      expect(m.shoot(0).turnPassed, true);
      expect(m.turn, 0);
    });

    test('empate não mexe em ninguém', () {
      final (m, _) = count(7100, 6900);
      expect(m.cuffed, [false, false]);
    });

    test('não se usa com alguém já preso, recém-solto, nem no Saque', () {
      final m = open([V, C], mine: [Item.watch]);
      expect(m.blocked(Item.watch), null);
      m.cuffed[1] = true;
      expect(m.blocked(Item.watch), 'Rival já está nas algemas');
      m.cuffed.setAll(0, [true, false]);
      expect(m.blocked(Item.watch), 'Você já perde a próxima vez');
      m.cuffed[0] = false;
      m.immune[1] = true;
      expect(m.blocked(Item.watch), 'Rival acabou de se soltar');
      m
        ..immune[1] = false
        ..law = Law.saque;
      expect(m.blocked(Item.watch), 'No saque, só vale o reflexo');
    });

    test('durante a disputa nada mais se usa', () {
      final m = open([V, C], mine: [Item.watch, Item.saw])..use(0, 0);
      expect(m.blocked(Item.saw), 'A disputa ainda não acabou');
    });

    test('a conta final guarda a disputa ganha e a melhor contagem de cada pessoa', () {
      final m = open([V, V, C], mine: [Item.watch, Item.watch])
        ..use(0, 0)
        ..settleWatch(9000, 7000)
        ..cuffed.fillRange(0, 2, false)
        ..use(0, 1)
        ..settleWatch(6800, null);
      final s = MatchStats.of(m.log);
      expect([s[0].duelsWon, s[1].duelsWon], [1, 1]);
      expect([s[0].closestCount, s[1].closestCount], [200, 0]);
      expect(m.itemsUsed, [2, 0]);
    });
  });

  group('chumbo trocado', () {
    Match troco(List<Shell> shells, {List<Item> mine = const []}) => open(shells, law: Law.troco, mine: mine);

    test('um cheio em rival volta na hora com o cartucho seguinte, cheio ou vazio', () {
      final m = troco([C, C, V]);
      final r = m.shoot(1), back = r.back!;
      expect((r.damage, back.shell, back.shooter, back.target, back.damage), (1, C, 1, 0, 1));
      expect((back.turnPassed, back.back, r.turnPassed, m.turn), (false, null, true, 1));
      expect([m.lives, m.chamber], [[5, 5], [V]]);
      final blank = troco([C, V, V]);
      expect((blank.shoot(1).back!.damage, blank.lives[0], blank.chamber.length), (0, 6, 1));
    });

    test('vazio em rival, tiro em si, pavio estourado e corda não têm volta', () {
      expect(troco([V, C]).shoot(1).back, null);
      expect(troco([C, C]).shoot(0).back, null);
      expect(troco([C, C]).timeout().back, null);
      final rope = troco([C, C], mine: [Item.rope])..use(0, 0);
      expect(rope.settleRope(0)!.back, null);
      expect(rope.chamber, [C]);
    });

    test('acabou ali se não há mais cartucho ou se alguém ficou sem velas', () {
      expect(troco([C]).shoot(1).back, null);
      final out = troco([C, C])..lives[1] = 1;
      final r = out.shoot(1);
      expect((r.killed, r.back, out.lives[0], out.roundWinner), (true, null, 6, 0));
    });

    test('a volta pode levar a última vela de quem atirou, e quem devolveu ganha', () {
      final m = troco([C, C, V])..lives[0] = 1;
      final r = m.shoot(1);
      expect((r.killed, r.back!.killed, r.turnPassed, m.roundOver, m.roundWinner), (false, true, false, true, 1));
      m.finishRound();
      final s = m.summary();
      expect((s.winner, s.blow, s.stats[1].damage, s.stats[0].damage), (1, FinalBlow.rival, 1, 1));
      expect((s.stats[0].shots, s.stats[1].shots), (1, 0), reason: 'quem devolve é a arma');
    });

    test('a serra vale só para o tiro que se deu', () {
      final m = troco([C, C, V], mine: [Item.saw])..use(0, 0);
      final r = m.shoot(1);
      expect((r.damage, r.wasSawed, r.back!.damage, r.back!.wasSawed), (2, true, 1, false));
    });

    test('de madrugada a volta também vale por dois', () {
      final m = troco([C, C, V])..loads = GameMode.chaos.lateLoad;
      final r = m.shoot(1);
      expect([r.back!.damage, m.lives], [2, [4, 4]]);
    });

    test('cheio que o santinho de rival segurou também volta', () {
      final m = troco([C, C, V])..saints[1] = true;
      final r = m.shoot(1);
      expect((r.saint, r.back!.damage, m.lives[0]), (Saint.held, 1, 5));
    });

    test('as algemas só decidem a vez depois da volta', () {
      final m = troco([C, V, V])..cuffed[1] = true;
      final r = m.shoot(1);
      expect((r.back!.shell, r.cuffsBroke, r.turnPassed, m.turn), (V, true, false, 0));
    });

    test('o que alguém espiou anda dois lugares', () {
      final m = troco([C, V, C, V], mine: [Item.blindfold])..use(0, 0);
      expect(m.knownBy(0), [(1, C), (2, V)]);
      m.shoot(1);
      expect(m.knownBy(0), isEmpty);
    });
  });

  group('silêncio', () {
    Match hush(List<Shell> shells, {List<Item> mine = const []}) => open(shells, law: Law.silencio, mine: mine);

    test('quem espera acusa e a vez é sua', () {
      final m = hush([V, C]);
      expect([m.canAccuse(0), m.canAccuse(1)], [false, true]);
      expect(m.accuse(1), (by: 1, turnPassed: true, cuffsBroke: false));
      expect((m.turn, m.chamber.length), (1, 2));
    });

    test('uma vez por carga para cada pessoa', () {
      final m = hush([V, V, C])..accuse(1);
      expect([m.canAccuse(0), m.canAccuse(1)], [true, false]);
      m.accuse(0);
      expect([m.turn, m.canAccuse(0), m.canAccuse(1)], [0, false, false]);
      m.chamber.clear();
      m.load();
      m.law = Law.silencio;
      expect(m.canAccuse(1), true);
    });

    test('só vale com essa lei, com cartucho na arma, fora das disputas e com a rodada aberta', () {
      expect(open([V, C]).canAccuse(1), false);
      expect(hush([]).canAccuse(1), false);
      final m = hush([V, C], mine: [Item.watch])..use(0, 0);
      expect(m.canAccuse(1), false);
      m.settleWatch(null, null);
      expect(m.canAccuse(1), true);
      m.lives[0] = 0;
      expect(m.canAccuse(1), false);
    });

    test('quem acusa com as algemas só se livra delas', () {
      final m = hush([V, C])..cuffed[1] = true;
      expect(m.accuse(1), (by: 1, turnPassed: false, cuffsBroke: true));
      expect([m.turn, m.cuffed[1], m.immune[1], m.canAccuse(1)], [0, false, true, false]);
    });

    test('a arma fica como está: serrada e com o cartucho virado', () {
      final m = hush([V, C], mine: [Item.saw, Item.coin])
        ..use(0, 0)
        ..use(0, 1)
        ..accuse(1);
      final r = m.shoot(0);
      expect((r.shell, r.damage), (C, 2));
    });

    test('quem perdeu a vez nas algemas e não chegou a jogar continua sem poder ser preso', () {
      final m = hush([V, V, C])
        ..cuffed[1] = true
        ..shoot(1)
        ..shoot(1);
      expect([m.turn, m.immune[1]], [1, true]);
      m.accuse(0);
      expect([m.turn, m.immune[1], m.blocked(Item.cuffs)], [0, true, 'Rival acabou de se soltar']);
    });
  });

  group('com leis', () {
    test('cada carga traz uma lei em Duelo e Pavio Curto, e nenhuma mata de cara', () {
      for (final mode in [GameMode.quick, GameMode.classic]) {
        final seen = <Law>{};
        for (var seed = 0; seed < 300; seed++) {
          final rng = Random(seed), m = Match(mode, rng: rng, gifts: all, lawful: true);
          for (var r = 0; r < mode.rounds.length; r++) {
            m
              ..round = r
              ..startRound(first: 0);
            for (var i = 0; i < 6; i++) {
              m.chamber.clear();
              for (var p = 0; p < 2; p++) {
                m.lives[p] = 1 + rng.nextInt(m.maxLives);
              }
              final bare = m.items.every((t) => t.nonNulls.isEmpty), first = r == 0 && i == 0;
              if (first) m.lives.fillRange(0, 2, m.maxLives);
              final info = m.load(), law = info.law!, few = min(m.lives[0], m.lives[1]);
              seen.add(law);
              if (first) expect(const [Law.garrafa, Law.indenizacao, Law.apagao], contains(law));
              if (law == Law.fartura) expect(info.relit, contains(1), reason: 'nenhuma vela para reacender');
              if (law == Law.dobro) expect(few > 3 && !m.late, true, reason: '${mode.name} $seed');
              if (law == Law.vira) expect(few, greaterThan(m.late ? 2 : 1), reason: '${mode.name} $seed');
              if (law == Law.trocada) expect(bare && m.config.itemsPerLoad == 0, false, reason: 'nada nas bandejas');
            }
          }
        }
        // With three candles at most, those two would always come too close.
        expect(seen, {...Law.values}..removeAll(mode == GameMode.quick ? const [Law.dobro, Law.vira] : const []), reason: mode.name);
      }
    });

    test('com a ordem à vista, ninguém perde o round só por estar fora da vez', () {
      for (final mode in [GameMode.quick, GameMode.classic]) {
        final live = <int>{};
        for (var seed = 0; seed < 4000; seed++) {
          final rng = Random(seed), m = Match(mode, rng: rng, gifts: all, lawful: true)..round = seed % mode.rounds.length;
          m.startRound(first: 0);
          for (var p = 0; p < 2; p++) {
            m.lives[p] = 1 + rng.nextInt(m.maxLives);
          }
          m.loads = 1 + rng.nextInt(5);
          final info = m.load();
          if (info.law != Law.decor) continue;
          live.add(info.live);
          // Who knows the order takes every blank and gives every live shell.
          while (m.chamber.isNotEmpty) {
            m.shoot(m.chamber.first == C ? Match.other(m.turn) : m.turn);
          }
          expect(m.roundOver, false, reason: '${mode.name} $seed: ${info.shown}, ${m.lives}, late ${m.late}');
        }
        expect(live, {2, 4}, reason: mode.name);
      }
    });

    test('Lei da Casa continua com o baralho dela, e as novas entram quando a carta se abre', () {
      Set<Law> drawn(Set<Gift> gifts) {
        final seen = <Law>{};
        for (var seed = 0; seed < 200; seed++) {
          final m = Match(GameMode.chaos, rng: Random(seed), gifts: gifts)..startRound(first: 0);
          for (var i = 0; i < 6; i++) {
            m.chamber.clear();
            m.lives[0] = 6 - i % 3;
            seen.add(m.load().law!);
          }
        }
        return seen;
      }

      expect(drawn(const {}), {...Law.values}..removeAll([Law.troco, Law.silencio]));
      expect(drawn({Gift.laws}), {...Law.values});
    });
  });
}
