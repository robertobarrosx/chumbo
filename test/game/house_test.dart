import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

/// The house has just put these shells on the table, by who they are meant for.
Match asking(
  List<Shell> shells, {
  List<int> lives = const [3, 3],
  int row = 0,
  int? flames,
  List<bool> vests = const [false, false],
  Cellar depth = Cellar.door,
}) {
  for (var seed = 0; ; seed++) {
    final m = table(GameMode.house, [C, V], seed: seed, gifts: all, depth: depth)
      ..row = row
      ..houseTurn = true;
    m
      ..flames = flames ?? m.mode.flames
      ..lives.setAll(0, lives)
      ..vests.setAll(0, vests);
    if ('${m.houseAsks()}' == '$shells') return m;
  }
}

/// Plays a whole match, where [steps] says who steps in front each time.
Match played(int seed, List<bool> Function(Match m, List<Shell> shells) steps, {double items = .4}) {
  final m = Match(GameMode.house, rng: Random(seed), gifts: all)..startRound(first: seed.isEven ? 0 : 1);
  final rng = Random(seed);
  while (!m.roundOver) {
    if (m.houseTurn) {
      final [a, b] = steps(m, m.houseAsks());
      m.houseFront(a, b);
    } else if (m.chamber.isEmpty) {
      m.load();
    } else {
      final mine = [
        for (var i = 0; i < Match.slots; i++)
          if (m.items[m.turn][i] case final it? when m.blocked(it) == null) i,
      ];
      mine.isNotEmpty && rng.nextDouble() < items ? m.use(m.turn, mine.first) : m.shoot(Match.house);
    }
  }
  return m..finishRound();
}

/// What two people who read each other perfectly do: with equal shells, whoever
/// has more candles steps in.
List<bool> perfect(Match m, List<Shell> s) {
  final lead = m.lives[0] >= m.lives[1];
  return s[0] == s[1] ? [lead, !lead] : [s[0] == V, s[1] == V];
}

void main() {
  group('uma pessoa entra na frente', () {
    test('com o vazio, ninguém se machuca e o cheio da outra apaga uma chama', () {
      final m = asking([V, C]), r = m.houseFront(true, false);
      expect([r.alone, r.inTune, r.damage, r.flames, r.lit, r.back], [0, true, [0, 0], 1, 0, C]);
      expect([m.flames, m.lives, m.inTune, m.asked], [7, [3, 3], 1, 1]);
    });

    test('com o cheio, perde uma vela e o vazio da outra não faz nada', () {
      final m = asking([C, V]), r = m.houseFront(true, false);
      expect([r.alone, r.inTune, r.damage, r.flames, r.lit, r.back], [0, false, [1, 0], 0, 0, V]);
      expect([m.flames, m.lives], [8, [2, 3]]);
    });

    test('com dois cartuchos iguais, qualquer uma das duas serve', () {
      for (final s in const [C, V]) {
        for (final p in const [0, 1]) {
          final m = asking([s, s]), r = m.houseFront(p == 0, p == 1);
          expect((r.alone, r.inTune, r.back), (p, true, s));
          expect((r.damage[p], r.damage[1 - p], r.flames), s == C ? (1, 0, 1) : (0, 0, 0));
        }
      }
    });

    test('com o cheio e uma só vela, a partida acaba antes do segundo tiro', () {
      final m = asking([C, C], lives: [1, 3]), r = m.houseFront(true, false);
      expect([r.killed, r.damage, r.flames, r.back], [true, [1, 0], 0, null]);
      m.finishRound();
      expect((m.flames, m.roundWinner, m.summary().house!.won), (8, 1, false));
    });

    test('o cheio que apaga a última chama aparece no resultado', () {
      final m = asking([V, C], row: 1, flames: 1), r = m.houseFront(true, false);
      expect((r.killed, r.flames, r.back, r.relit), (true, 1, C, false));
      m.finishRound();
      final b = m.summary().house!;
      expect((b.won, b.flames, m.roundWinner), (true, 0, 0));
    });

    test('e vence mesmo quando também custou uma vela', () {
      final m = asking([C, C], row: 1, flames: 1), r = m.houseFront(false, true);
      expect([r.killed, r.damage, r.flames, r.back], [true, [0, 1], 1, C]);
    });
  });

  group('as duas entram, ou ninguém', () {
    for (final both in const [true, false]) {
      test(both ? 'as duas' : 'ninguém', () {
        for (final s in const [
          [C, C],
          [C, V],
          [V, C],
          [V, V],
        ]) {
          final m = asking(s, flames: 5), r = m.houseFront(both, both);
          expect((r.alone, r.back, r.inTune, r.flames, r.lit), (null, null, false, 0, 1));
          expect(r.damage, [for (final x in s) x == C ? 1 : 0]);
          expect((m.flames, m.crashes, m.blanks), (6, both ? 1 : 0, both ? 0 : 1));
        }
      });
    }

    test('a Casa nunca tem mais chamas do que uma fileira', () {
      final m = asking([V, V]), r = m.houseFront(true, true);
      expect((r.lit, m.flames), (0, m.mode.flames));
    });

    test('as duas podem cair juntas, e a Casa vence', () {
      final m = asking([C, C], lives: [1, 1], flames: 3), r = m.houseFront(false, false);
      expect([r.killed, r.damage, r.lit, m.flames, m.lives], [true, [1, 1], 0, 3, [0, 0]]);
      expect(m.finishRound(), 1);
    });
  });

  test('o Colete toma o cartucho de quem recebe, e só o dessa pessoa', () {
    var m = asking([C, V], vests: [true, true]), r = m.houseFront(true, false);
    expect([r.damage, r.vests, m.vests], [[0, 0], [Vest.held, null], [false, true]]);
    m = asking([V, C], vests: [true, true]);
    r = m.houseFront(false, false);
    expect([r.damage, r.vests, m.vests], [[0, 0], [Vest.fell, Vest.held], [false, false]]);
  });

  group('as duas fileiras', () {
    test('a pergunta que apaga a primeira acende a segunda, com carga nova', () {
      final m = asking([V, C], flames: 1), r = m.houseFront(true, false);
      expect([r.relit, r.killed, m.row, m.flames, m.chamber, m.houseTurn], [true, false, 1, m.mode.flames, <Shell>[], false]);
      m.load();
      expect([held(m, 0), held(m, 1)], [1, 1]);
    });

    test('o tiro que apaga a primeira passa a vez sem pergunta', () {
      final m = table(GameMode.house, [C, V])..flames = 1, r = m.shoot(Match.house);
      expect((r.damage, r.killed, r.turnPassed), (1, false, true));
      expect([m.relit, m.houseTurn, m.turn, m.row, m.flames, m.chamber], [true, false, 1, 1, m.mode.flames, <Shell>[]]);
    });

    test('o tiro que apaga a última vence', () {
      final m = table(GameMode.house, [C, V])
        ..row = 1
        ..flames = 1;
      expect((m.shoot(Match.house).killed, m.finishRound()), (true, 0));
    });

    test('a serra apaga duas, nunca mais do que há', () {
      final m = table(GameMode.house, [C, V])..sawed = true;
      expect((m.shoot(Match.house).damage, m.flames), (2, 6));
      final n = table(GameMode.house, [C, V])
        ..sawed = true
        ..flames = 1;
      expect((n.shoot(Match.house).damage, n.row, n.flames), (1, 1, 8));
    });

    test('itens só na primeira carga de cada uma: dois, depois um', () {
      final m = Match(GameMode.house, rng: Random(3), gifts: all)..startRound(first: 0);
      expect([for (final d in m.load().dealt) d.length], [2, 2]);
      m.chamber.clear();
      expect([for (final d in m.load().dealt) d.length], [0, 0]);
      m
        ..chamber.clear()
        ..chamber.add(C)
        ..flames = 1
        ..shoot(Match.house);
      expect([for (final d in m.load().dealt) d.length], [1, 1]);
      m.chamber.clear();
      expect([for (final d in m.load().dealt) d.length], [0, 0]);
    });
  });

  group('a vez de cada pessoa', () {
    test('um tiro nas chamas chama a pergunta, e a outra pessoa joga depois', () {
      for (final s in const [C, V]) {
        final m = table(GameMode.house, [s, C, V]), r = m.shoot(Match.house);
        expect((r.target, r.turnPassed, m.houseTurn, m.turn), (Match.house, true, true, 1));
      }
    });

    test('um vazio em si mantém a vez, sem pergunta', () {
      final m = table(GameMode.house, [V, C, V]), r = m.shoot(0);
      expect((r.turnPassed, m.houseTurn, m.turn), (false, false, 0));
    });

    test('não há Algemas nem itens de duas pessoas', () {
      for (var seed = 0; seed < 300; seed++) {
        final m = Match(GameMode.house, rng: Random(seed), gifts: all)..startRound(first: 0);
        final dealt = m.load().dealt.expand((d) => d).map((d) => d.$2);
        expect(dealt.where((it) => it == Item.cuffs || it.duo), isEmpty);
      }
    });
  });

  group('quando alguém solta antes da hora', () {
    test('a Casa recolhe uma vez por partida, e dá outros dois', () {
      final m = asking([C, V]);
      expect(m.houseTakesBack(), true);
      expect((m.phase, m.houseTurn, m.asked), (MatchPhase.idle, true, 0));
      m.houseAsks();
      expect((m.houseTakesBack(), m.phase), (false, MatchPhase.front));
      m.houseFront(false, false);
      expect((m.asked, m.blanks), (1, 1));
      m.startRound(first: 0);
      m
        ..houseTurn = true
        ..houseAsks();
      expect(m.houseTakesBack(), true);
    });

    test('quem ainda aprende não gasta essa vez', () {
      final m = asking([C, V]);
      for (var i = 0; i < 3; i++) {
        expect(m.houseTakesBack(lesson: true), true);
        m.houseAsks();
      }
      expect(m.houseTakesBack(), true);
    });
  });

  group('quem falou e diz que falou', () {
    test('uma vez por pergunta, na vez logo depois dela', () {
      final m = table(GameMode.house, [C, V, C, V]);
      expect(m.canTell, false, reason: 'ainda não houve pergunta');
      m.shoot(Match.house);
      expect(m.canTell, false, reason: 'a Casa vai perguntar');
      m.houseAsks();
      expect(m.canTell, false);
      m.houseFront(true, false);
      expect(m.canTell, true);
      expect(m.houseHears(), 1);
      expect([m.canTell, m.talked, m.owedFlames], [false, 1, 0]);
      m
        ..shoot(Match.house)
        ..houseAsks()
        ..houseFront(false, true)
        ..chamber.setAll(0, [V, C]);
      expect(m.canTell, true);
      m.shoot(m.turn);
      expect(m.canTell, true, reason: 'com o vazio em si a vez continua');
      m
        ..chamber.add(V)
        ..shoot(Match.house);
      expect(m.canTell, false);
      expect(m.houseBill.talked, 1);
    });

    test('a pergunta que a Casa recolheu não conta', () {
      final m = asking([C, V])..houseTakesBack();
      expect(m.canTell, false);
    });

    test('com a fileira cheia a Casa anota, e acende assim que couber', () {
      final m = asking([V, V])..houseFront(true, false);
      expect([m.houseHears(), m.owedFlames, m.flames], [0, 1, 8]);
      expect([m.houseCollects(), m.flames], [0, 8]);
      m.shoot(Match.house);
      expect(m.flames, 7);
      expect([m.houseCollects(), m.flames, m.owedFlames], [1, 8, 0]);
      expect(m.houseCollects(), 0);
    });

    test('ela acende de uma vez tudo o que couber', () {
      final m = table(GameMode.house, [C, V])
        ..owedFlames = 3
        ..sawed = true
        ..shoot(Match.house);
      expect([m.flames, m.houseCollects(), m.flames, m.owedFlames], [6, 2, 8, 1]);
    });

    test('a dívida passa para a segunda fileira', () {
      final m = asking([V, C], flames: 1)..houseFront(true, false);
      expect([m.relit, m.houseHears(), m.owedFlames, m.flames], [true, 0, 1, 8]);
      m
        ..load()
        ..chamber.first = C
        ..shoot(Match.house);
      expect([m.houseCollects(), m.flames], [1, 8]);

      final n = table(GameMode.house, [C, V])
        ..flames = 1
        ..owedFlames = 1
        ..shoot(Match.house);
      expect([n.row, n.houseCollects(), n.owedFlames, n.flames], [1, 0, 1, 8]);
    });

    test('e a última chama perdoa a dívida', () {
      final m = table(GameMode.house, [C, V])
        ..row = 1
        ..flames = 1
        ..owedFlames = 2
        ..shoot(Match.house);
      expect([m.houseCollects(), m.flames, m.roundOver, m.houseBill.won], [0, 0, true, true]);
      expect((asking([C, C], lives: [1, 3])..houseFront(true, false)).canTell, false);
    });
  });

  group('o porão', () {
    test('cada degrau soma uma regra às de cima, e só na mesa da Casa', () {
      for (final d in Cellar.values) {
        final m = Match(GameMode.house, depth: d), duel = Match(GameMode.classic, depth: d);
        expect([for (final rule in Cellar.values) if (m.under(rule)) rule], Cellar.values.take(d.index + 1));
        expect(Cellar.values.where(duel.under), isEmpty);
        expect([duel.config.lives, duel.config.itemsPerLoad, duel.untold], [2, 0, false]);
      }
      expect([for (final d in Cellar.values) d.next], [...Cellar.values.skip(1), null]);
    });

    test('um item a menos para cada pessoa, e no fundo dois por fileira', () {
      for (final d in Cellar.values) {
        final m = Match(GameMode.house, rng: Random(3), gifts: all, depth: d)..startRound(first: 0);
        List<int> served() => [for (final d in m.load().dealt) d.length];
        final first = served();
        m.chamber.clear();
        expect(served(), [0, 0]);
        m
          ..chamber.clear()
          ..chamber.add(C)
          ..flames = 1
          ..shoot(Match.house);
        final (one, two) = d == Cellar.bottom ? (2, 2) : (d.under(Cellar.lean) ? (1, 1) : (2, 1));
        expect([first, served()], [[one, one], [two, two]], reason: d.name);
      }
    });

    test('uma pergunta sim, uma não, cada pessoa vê o seu', () {
      final m = asking([V, V], depth: Cellar.mirror), seen = [m.mirrored];
      for (var i = 0; i < 3; i++) {
        m
          ..houseFront(true, false)
          ..houseTurn = true
          ..houseAsks();
        seen.add(m.mirrored);
      }
      expect(seen, [false, true, false, true]);
      expect((asking([V, V], depth: Cellar.lean)..houseFront(true, false)).mirrored, false);
    });

    test('a conta da carga não é dita', () {
      for (final d in Cellar.values) {
        final m = Match(GameMode.house, rng: Random(1), depth: d)..startRound(first: 0);
        expect([m.load().hidden, m.untold], List.filled(2, d.under(Cellar.mute)));
      }
    });

    test('sem segunda chance para quem solta antes da hora, a não ser que ainda aprenda', () {
      final m = asking([C, V], depth: Cellar.hurry);
      expect([m.houseTakesBack(), m.phase], [false, MatchPhase.front]);
      expect([m.houseTakesBack(lesson: true), m.phase], [true, MatchPhase.idle]);
    });

    test('cada desencontro acende duas chamas, se houver lugar', () {
      for (final (flames, lit) in const [(5, 2), (7, 1), (8, 0)]) {
        final m = asking([V, V], flames: flames, depth: Cellar.greed), r = m.houseFront(true, true);
        expect([r.lit, m.flames], [lit, flames + lit]);
      }
      expect(asking([V, V], flames: 5, depth: Cellar.hurry).houseFront(true, true).lit, 1);
    });

    test('duas velas para cada pessoa, e a Aspirine não passa disso', () {
      final m = Match(GameMode.house, depth: Cellar.bottom)..startRound(first: 0);
      expect([m.lives, m.maxLives, m.blocked(Item.aspirin)], [[2, 2], 2, isNotNull]);
      expect((Match(GameMode.house, depth: Cellar.greed)..startRound(first: 0)).lives, [3, 3]);
    });
  });

  group('por conta da casa', () {
    Match treat(int seed) => Match(GameMode.house, rng: Random(seed), treat: true)..startRound(first: seed % 2);

    test('uma vela para cada pessoa, uma chama, nada na bandeja, e a pergunta já vem', () {
      for (var i = 0; i < 20; i++) {
        final m = treat(i);
        expect([m.lives, m.maxLives, m.flames, m.rowFlames, m.flamesLeft, m.rows], [[1, 1], 1, 1, 1, 1, 1]);
        expect([m.houseTurn, m.roundOver, m.canTell, m.mirrored, held(m, 0) + held(m, 1), m.mark], [true, false, false, false, 0, null]);
      }
    });

    test('sempre um cheio e um vazio, metade das vezes de cada jeito', () {
      var left = 0;
      for (var i = 0; i < 2000; i++) {
        final s = treat(i).houseAsks();
        expect({...s}, {C, V});
        if (s[0] == C) left++;
      }
      expect(left / 2000, closeTo(.5, .04));
    });

    test('qualquer resposta acaba com ela, e só uma está certa', () {
      final seen = <String>{};
      for (var i = 0; i < 60; i++) {
        for (final steps in const [[true, false], [false, true], [true, true], [false, false]]) {
          for (final slips in const [0, 1]) {
            final m = treat(i);
            var s = m.houseAsks();
            if (slips == 1) {
              expect(m.houseTakesBack(), true);
              s = m.houseAsks();
              expect(m.houseTakesBack(), false, reason: 'uma vez só');
              expect({...s}, {C, V}, reason: 'outros dois, e ainda um de cada');
            }
            final right = steps[0] != steps[1] && s[steps.indexOf(true)] == V, r = m.houseFront(steps[0], steps[1]);
            expect((r.killed, m.roundOver, r.inTune, m.flames), (true, true, right, right ? 0 : 1));
            expect(m.finishRound(), right ? 0 : 1);
            expect((m.matchOver, m.houseBill.won, m.summary().leaf), (true, right, null));
            seen.add('$s $steps $slips');
          }
        }
      }
      expect(seen, hasLength(16));
    });

    test('quem ainda aprende pode soltar quantas vezes for', () {
      final m = treat(3);
      for (var i = 0; i < 5; i++) {
        expect({...m.houseAsks()}, {C, V});
        expect(m.houseTakesBack(lesson: true), true);
      }
      m.houseAsks();
      expect(m.houseFront(false, false).killed, true);
    });
  });

  test('a conta diz onde ficou cada vela', () {
    List<Object> lost(Match m) => [for (final (:self, :wrong, :fated) in m.houseBill.lost) [self, wrong, fated]];
    expect(lost(table(GameMode.house, [C, V])..shoot(0)), [[1, 0, 0], [0, 0, 0]]);
    expect(lost(asking([C, V])..houseFront(true, false)), [[0, 1, 0], [0, 0, 0]]);
    expect(lost(asking([C, V])..houseFront(false, true)), [[0, 0, 0], [0, 0, 0]]);
    expect(lost(asking([C, C])..houseFront(false, true)), [[0, 0, 0], [0, 0, 1]]);
    expect(lost(asking([C, C])..houseFront(true, true)), [[0, 1, 0], [0, 1, 0]]);
    expect(lost(asking([C, C], vests: [true, false])..houseFront(true, true)), [[0, 0, 0], [0, 1, 0]]);
    for (var i = 0; i < 200; i++) {
      final m = Match(GameMode.house, rng: Random(i), gifts: all, depth: Cellar.values[i % 8]);
      randomMatch(m, Random(i), (_) {});
      for (final p in const [0, 1]) {
        final hurt = m.log.where((e) => e.target == p && (e.deed == Deed.shot || e.deed == Deed.house)).fold(0, (n, e) => n + e.amount);
        final (:self, :wrong, :fated) = m.houseBill.lost[p];
        expect(self + wrong + fated, hurt);
      }
    }
  });

  test('na sorte entra uma pessoa só, quase sempre a certa', () {
    var right = 0, mixed = 0;
    for (var i = 0; i < 4000; i++) {
      final m = table(GameMode.house, [C, V], seed: i)
        ..houseTurn = true
        ..lives.setAll(0, [2, 3]);
      final s = m.houseAsks(), steps = m.houseDraws();
      expect(steps.where((e) => e).length, 1);
      if (s[0] == s[1]) {
        expect(steps, [false, true], reason: 'com cartuchos iguais, vai quem tem mais velas');
      } else {
        mixed++;
        if (s[steps.indexOf(true)] == V) right++;
      }
    }
    expect(right / mixed, closeTo(houseLuck, .03));
  });

  test('os cartuchos vêm da gaveta da Casa: metade cheios, depois dois em três', () {
    for (final row in const [0, 1]) {
      var live = 0, same = 0;
      const n = 6000;
      for (var i = 0; i < n; i++) {
        final m = table(GameMode.house, [V, V], seed: i)
          ..row = row
          ..houseTurn = true;
        final s = m.houseAsks();
        live += s.where((e) => e == C).length;
        if (s[0] == s[1]) same++;
      }
      final p = houseDrawer[row];
      expect(live / n / 2, closeTo(p, .02));
      expect(same / n, closeTo(p * p + (1 - p) * (1 - p), .03));
    }
  });

  test('o resumo dá a cada pessoa as chamas que ela apagou', () {
    for (var i = 0; i < 200; i++) {
      final m = played(i, (_, _) => [i % 3 == 0, i % 2 == 0]), stats = m.summary().stats;
      expect([stats[0].damage, stats[1].damage], m.damageDealt);
    }
  });

  test('duas moedas acertam o que a conta diz de duas pessoas estranhas', () {
    final rng = Random(8);
    var asked = 0, tuned = 0, strangers = 0.0;
    for (var i = 0; i < 1500; i++) {
      final m = played(i, (_, _) => [rng.nextBool(), rng.nextBool()]);
      asked += m.asked;
      tuned += m.inTune;
      strangers += m.strangers;
    }
    expect(tuned / asked, closeTo(strangers / asked, .015));
  });

  group('a frase da conta', () {
    /// How often each verdict goes to a kind of pair.
    Map<Tune, double> verdicts(List<bool> Function(Match m, List<Shell> s, Random rng) steps) {
      final n = <Tune, double>{}, rng = Random(4);
      const games = 600;
      for (var i = 0; i < games; i++) {
        n.update(played(i, (m, s) => steps(m, s, rng)).tune, (v) => v + 1 / games, ifAbsent: () => 1 / games);
      }
      return n;
    }

    test('conhece quem se lê, quem combinou e quem não combinou nada', () {
      expect(verdicts((m, s, _) => perfect(m, s))[Tune.breath], greaterThan(.98));
      expect(verdicts((_, _, _) => [true, true])[Tune.heroes], closeTo(1, 1e-9));
      expect(verdicts((_, _, _) => [false, false])[Tune.polite], closeTo(1, 1e-9));
      expect(verdicts((_, _, _) => [true, false])[Tune.shield], greaterThan(.5));
      expect(verdicts((m, _, _) => [m.asked.isEven, m.asked.isOdd])[Tune.turns], greaterThan(.6));
      final coins = verdicts((_, _, rng) => [rng.nextBool(), rng.nextBool()]);
      expect((coins[Tune.breath] ?? 0) + (coins[Tune.tuned] ?? 0), lessThan(.06));
    });

    test('o vazio que podia ter salvo a última pergunta', () {
      var m = asking([V, C], lives: [2, 1])..houseFront(false, true);
      expect(m.houseBill.missed, 0);
      m = asking([C, V], lives: [1, 1])..houseFront(true, true);
      expect(m.houseBill.missed, 1);
      // With two live shells there was nothing to get right.
      m = asking([C, C], lives: [1, 1])..houseFront(true, true);
      expect(m.houseBill.missed, isNull);
      m = asking([V, C], row: 1, flames: 1)..houseFront(true, false);
      expect(m.houseBill.missed, isNull);
    });
  });

  test('ler vence combinar', () {
    double wins(double read) {
      final rng = Random(2);
      var won = 0;
      const games = 1500;
      for (var i = 0; i < games; i++) {
        final m = played(i, (m, s) {
          final lead = m.lives[0] >= m.lives[1] ? 0 : 1;
          // Each is told the shell of the other, and reads their own on them.
          bool enters(int p) {
            final his = s[1 - p] == C, blank = (s[p] == V) == rng.nextDouble() < read;
            return p == lead ? his || blank : his && blank;
          }

          return [enters(0), enters(1)];
        });
        if (m.flames <= 0) won++;
      }
      return won / games;
    }

    final (well, badly) = (wins(.95), wins(.6));
    expect(well, greaterThan(.55));
    expect(badly, lessThan(.2));
  });
}
