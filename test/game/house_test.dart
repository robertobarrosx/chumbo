import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

/// The house has just put these shells on the table, by who they are meant for.
Match asking(List<Shell> shells, {List<int> lives = const [3, 3], int row = 0, int? flames, List<bool> saints = const [false, false]}) {
  for (var seed = 0; ; seed++) {
    final m = table(GameMode.house, [C, V], seed: seed, gifts: all)
      ..row = row
      ..houseTurn = true;
    m
      ..flames = flames ?? m.mode.flames
      ..lives.setAll(0, lives)
      ..saints.setAll(0, saints);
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

  test('o Santinho toma o cartucho de quem recebe, e só o dessa pessoa', () {
    var m = asking([C, V], saints: [true, true]), r = m.houseFront(true, false);
    expect([r.damage, r.saints, m.saints], [[0, 0], [Saint.held, null], [false, true]]);
    m = asking([V, C], saints: [true, true]);
    r = m.houseFront(false, false);
    expect([r.damage, r.saints, m.saints], [[0, 0], [Saint.fell, Saint.held], [false, false]]);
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
