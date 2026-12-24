import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

/// An auction about to receive bids, with the live shell at [live] (from 1).
Match auction(int live, {int seed = 1}) {
  final m = Match(GameMode.wager, rng: Random(seed))..startRound(first: 0);
  m.load();
  for (var i = 0; i < m.chamber.length; i++) {
    m.chamber[i] = i == live - 1 ? C : V;
  }
  return m..wagerOpen();
}

void main() {
  test('6, 7 e depois sempre 8 cartuchos, com 1 cheio', () {
    final m = Match(GameMode.wager, rng: Random(1))..startRound(first: 0);
    final sizes = <int>[];
    for (var i = 0; i < 5; i++) {
      final l = m.load();
      sizes.add(l.shown.length);
      expect((l.live, m.chamber.where((s) => s == C).length), (1, 1));
    }
    expect(sizes, [6, 7, 8, 8, 8]);
  });

  test('cada pessoa espia uma posição diferente e verdadeira', () {
    final spots = <int>{};
    for (var s = 0; s < 200; s++) {
      final m = Match(GameMode.wager, rng: Random(s))..startRound(first: 0);
      m.load();
      final (a, sa) = m.spotFor(0);
      final (b, sb) = m.spotFor(1);
      expect(a, isNot(b));
      expect((m.chamber[a - 1], m.chamber[b - 1]), (sa, sb));
      expect(m.knownBy(0), [(a, sa)]);
      spots.addAll([a, b]);
    }
    expect(spots, {1, 2, 3, 4, 5, 6});
  });

  test('os lances só sobem, alternam, e param no total menos 1', () {
    final m = auction(6);
    expect((m.phase, m.turn, m.minBid, m.maxBid, m.fuseSeconds), (MatchPhase.bid, 0, 1, 5, 20));
    m.raise(2);
    expect((m.turn, m.bid, m.bidder, m.minBid), (1, 2, 0, 3));
    m.raise(5);
    expect([m.turn, m.minBid > m.maxBid, m.bids], [0, true, [(0, 2), (1, 5)]]);
    m.doubt();
    expect((m.phase, m.turn, m.pullsLeft, m.fuseSeconds), (MatchPhase.pull, 1, 5, 8));
  });

  test('cheio no meio: quem deu o lance perde a vela, a carga acaba e essa pessoa abre', () {
    final m = auction(3)
      ..raise(4)
      ..doubt();
    expect((m.pull().shell, m.pull().shell, m.pullsLeft), (V, V, 2));
    final r = m.pull();
    expect((r.shell, r.target, r.damage, r.killed), (C, 0, 1, false));
    expect([m.lives, m.phase, m.chamber, m.turn], [[2, 3], MatchPhase.idle, isEmpty, 0]);
    m.load();
    expect((m.turn, m.phase), (0, MatchPhase.peek));
  });

  test('aguentou tudo: cospe os vazios que faltam e o cheio vai em quem duvidou', () {
    final m = auction(5)
      ..raise(1)
      ..raise(2)
      ..doubt();
    expect((m.pull().damage, m.phase), (0, MatchPhase.pull));
    m.pull();
    expect((m.phase, m.fuseSeconds), (MatchPhase.payback, 0));
    final r = m.payback();
    expect((r.shell, r.shooter, r.target, r.skipped, r.damage), (C, 1, 0, 2, 1));
    expect([m.lives, m.chamber, m.turn, m.phase], [[2, 3], isEmpty, 0, MatchPhase.idle]);
  });

  test('cada carga custa exatamente uma vela a uma pessoa', () {
    final rng = Random(4);
    for (var g = 0; g < 500; g++) {
      final m = Match(GameMode.wager, rng: rng, record: false)..startRound(first: rng.nextInt(2));
      var loads = 0;
      while (!m.roundOver) {
        final before = m.lives[0] + m.lives[1];
        m
          ..load()
          ..wagerOpen()
          ..raise(1 + rng.nextInt(m.maxBid));
        while (m.minBid <= m.maxBid && rng.nextBool()) {
          m.raise(m.minBid + rng.nextInt(m.maxBid - m.bid));
        }
        m.doubt();
        while (m.phase == MatchPhase.pull) {
          m.pull();
        }
        if (m.phase == MatchPhase.payback) m.payback();
        expect((m.lives[0] + m.lives[1], m.chamber.isEmpty), (before - 1, true));
        loads++;
      }
      expect(loads, inInclusiveRange(3, 5));
    }
  });

  test('risco de cada gatilho entra na conta de quem escapou por pouco', () {
    final m = auction(6)
      ..lives[0] = 1
      ..raise(5)
      ..doubt();
    // Whatever was peeked, the last trigger is one chance in two or known.
    for (var i = 0; i < 5; i++) {
      m.pull();
    }
    m.payback();
    final s = MatchStats.of(m.log)[0];
    expect(s.closestCall == .5 || m.spotFor(0).$1 >= 5, true);
    expect((s.selfBlanks, s.bestStreak, s.damage), (5, 6, 1));
  });
}
