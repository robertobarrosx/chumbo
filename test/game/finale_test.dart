import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

const people = [GameMode.quick, GameMode.classic, GameMode.chaos, GameMode.bluff, GameMode.wager];

/// The round that decides a match of [mode], with person 0 on the move.
Match last(
  GameMode mode,
  List<int> lives, {
  List<Shell> shells = const [],
  List<Item> mine = const [],
  List<Item> his = const [],
  int loads = 1,
  int seed = 1,
}) {
  final m = Match(mode, rng: Random(seed), gifts: all);
  m.wins.fillRange(0, 2, mode.winsNeeded - 1);
  m
    ..round = 2 * mode.winsNeeded - 2
    ..startRound(first: 0)
    ..loads = loads
    ..chamber.addAll(shells);
  m.lives.setAll(0, lives);
  m.items[0].setAll(0, mine);
  m.items[1].setAll(0, his);
  return m;
}

void main() {
  test('uma vela de cada lado vale em toda mesa de um contra o outro', () {
    for (final mode in people) {
      expect(last(mode, [1, 1]).finale, true, reason: mode.name);
      expect(last(mode, [2, 2]).finale, false, reason: mode.name);
    }
  });

  test('no Duelo basta uma pessoa na última vela; nas outras mesas, só as duas', () {
    for (final mode in people) {
      final full = mode.rounds.last.lives, duel = mode == GameMode.classic;
      expect([last(mode, [1, full]).finale, last(mode, [full, 1]).finale], [duel, duel], reason: mode.name);
    }
  });

  test('entra com um tiro, sai com uma cachaça e volta com outro tiro', () {
    final m = last(GameMode.quick, [1, 2], shells: [C, V, C, V], his: [Item.drink]);
    expect(m.finale, false);
    m.shoot(1);
    expect([m.lives, m.finale], [[1, 1], true]);
    m.use(1, 0);
    expect([m.lives, m.finale], [[1, 2], false]);
    m.shoot(0);
    expect((m.turn, m.finale), (0, false));
    m.shoot(1);
    expect([m.lives, m.finale], [[1, 1], true]);
  });

  test('uma carga também tira: A casa paga reacende os dois lados', () {
    final laws = <Law>{};
    for (var seed = 0; seed < 120; seed++) {
      final m = last(GameMode.chaos, [1, 1], seed: seed), law = m.load().law!;
      laws.add(law);
      expect(m.finale, law != Law.fartura, reason: law.name);
    }
    expect(laws, contains(Law.fartura));
  });

  test('de madrugada um cheio custa duas velas, e a carga que a começa já põe a mesa nela', () {
    for (final mode in people.where((mode) => mode.lateLoad > 0)) {
      final m = last(mode, [2, 2], loads: mode.lateLoad - 1);
      expect(m.finale, false, reason: mode.name);
      expect(m.load().lateStarted, true);
      m.lives.setAll(0, [2, 2]);
      expect(m.finale, true, reason: mode.name);
      m.lives[1] = 3;
      expect(m.finale, mode == GameMode.classic, reason: mode.name);
      m.lives[0] = 3;
      expect(m.finale, false, reason: mode.name);
    }
  });

  test('Serra e Dose dupla não contam: valem um tiro ou uma carga, não o resto da noite', () {
    final saw = last(GameMode.quick, [2, 2], shells: [V, C], mine: [Item.saw])..use(0, 0);
    expect((saw.doubled, saw.finale), (true, false));
    final law = last(GameMode.chaos, [2, 2], shells: [V, C])..law = Law.dobro;
    expect((law.doubled, law.finale), (true, false));
  });

  test('só na rodada que decide', () {
    for (final mode in const [GameMode.quick, GameMode.classic]) {
      final m = last(mode, [1, 1]);
      for (final wins in const [[0, 0], [1, 0], [0, 1]]) {
        m.wins.setAll(0, wins);
        expect((m.deciding, m.finale), (false, false), reason: '${mode.name} $wins');
      }
      m.wins.setAll(0, [1, 1]);
      expect((m.deciding, m.finale), (true, true), reason: mode.name);
    }
  });

  test('onde uma rodada basta, ela decide desde o começo', () {
    for (final mode in const [GameMode.chaos, GameMode.bluff, GameMode.wager]) {
      final m = Match(mode, rng: Random(1))..startRound(first: 0);
      expect((m.deciding, m.finale), (true, false), reason: mode.name);
      m.lives.setAll(0, [1, 1]);
      expect(m.finale, true, reason: mode.name);
    }
  });

  test('contra a Casa, nunca', () {
    for (var seed = 0; seed < 60; seed++) {
      randomMatch(Match(GameMode.house, rng: Random(seed), gifts: all), Random(seed), (m) {
        expect((m.deciding, m.finale), (false, false), reason: 'velas ${m.lives}');
      });
    }
  });

  test('um santinho segura o cheio, e ela continua', () {
    final m = last(GameMode.quick, [1, 1], shells: [C, V, C])..saints[1] = true;
    expect((m.shoot(1).saint, m.finale), (Saint.held, true));
  });

  test('acaba junto com a partida, com tiro ou sem', () {
    final shot = last(GameMode.classic, [4, 1], shells: [C, V])..shoot(1);
    expect((shot.roundOver, shot.finale), (true, false));
    shot.finishRound();
    expect((shot.matchOver, shot.finale), (true, false));

    final fear = last(GameMode.bluff, [1, 1])..bluffBegin();
    if (fear.secretFor(0) == C) fear.bluffToggle();
    fear.bluffSay(C);
    expect(fear.finale, true);
    final r = fear.bluffAnswer(face: false);
    expect((r.byFear, r.killed, fear.finale), (true, true, false));
  });

  test('enquanto ela vale, um cheio em quem está nessa conta acaba a partida', () {
    for (final mode in people) {
      var met = 0;
      for (var seed = 0; seed < 200; seed++) {
        ({List<int> lives, int cost, int loads})? before;
        randomMatch(Match(mode, rng: Random(seed), gifts: all), Random(seed), (m) {
          // A load may swap the candles, and in Mão firme a tremor takes one.
          if (before case final b? when b.loads == m.loads && m.law != Law.firme) {
            for (var p = 0; p < 2; p++) {
              if (m.lives[p] < b.lives[p] && b.lives[p] <= b.cost) {
                expect(m.roundOver, true, reason: '${mode.name} $seed: de ${b.lives} para ${m.lives}');
              }
            }
          }
          if (m.finale) met++;
          before = m.finale ? (lives: [...m.lives], cost: m.late ? 2 : 1, loads: m.loads) : null;
        });
      }
      expect(met, greaterThan(40), reason: mode.name);
    }
  });
}
