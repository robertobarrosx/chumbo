import 'dart:math';

import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import 'table.dart';

void main() {
  test('primeira carga da partida tem 3 ou 4 cartuchos em todo modo de câmara', () {
    for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
      final sizes = <int>{};
      for (var s = 0; s < 80; s++) {
        final m = Match(mode, rng: Random(s))..startRound(first: 0);
        sizes.add(m.load().shown.length);
      }
      expect(sizes, {3, 4}, reason: mode.name);
    }
  });

  test('as outras ficam na faixa do modo, sempre com cheio e vazio', () {
    for (final mode in [GameMode.quick, GameMode.classic]) {
      final sizes = <int>{}, rng = Random(3);
      for (var s = 0; s < 400; s++) {
        final m = Match(mode, rng: rng)..startRound(first: 0);
        m
          ..load()
          ..chamber.clear();
        final l = m.load();
        sizes.add(l.shown.length);
        expect(l.live > 0 && l.blank > 0, true);
        expect((l.live - l.blank).abs(), lessThanOrEqualTo(3));
        expect(m.chamber.where((s) => s == C).length, l.live);
      }
      final (lo, hi) = mode.shells;
      expect(sizes, {for (var i = lo; i <= hi; i++) i}, reason: mode.name);
    }
  });

  test('a lição abre sempre com 1 cheio e 2 vazios', () {
    for (var s = 0; s < 30; s++) {
      final m = Match(GameMode.classic, rng: Random(s), lesson: true)..startRound(first: 0);
      final l = m.load();
      expect((l.live, l.blank), (1, 2));
    }
  });

  test('madrugada: da carga lateLoad em diante todo cheio vale dois', () {
    final m = table(GameMode.quick, [V], mine: [Item.saw]);
    for (var i = 2; i <= 6; i++) {
      m.chamber.clear();
      final l = m.load();
      expect(l.lateStarted, i == GameMode.quick.lateLoad);
      expect((m.loads, m.late, m.doubled), (i, i >= GameMode.quick.lateLoad, i >= GameMode.quick.lateLoad));
    }
    expect(m.blocked(Item.saw), 'Já vale por dois');
    m.chamber
      ..clear()
      ..addAll([C, C]);
    final r = m.shoot(1);
    expect((r.damage, r.wasSawed), (2, true));
    m.startRound(first: 0);
    expect((m.loads, m.late), (0, false));
  });

  test('quem perdeu abre o round seguinte e leva 1 alicate a mais, uma vez', () {
    for (var seed = 0; seed < 200; seed++) {
      final m = Match(GameMode.classic, rng: Random(seed));
      expect(m.nextStarter, isNull);
      m
        ..startRound(first: 0)
        ..load();
      m.lives[0] = 0;
      m.finishRound();
      expect(m.nextStarter, 0);
      m.startRound(first: m.nextStarter!);
      final l = m.load();
      expect((l.consoled, l.dealt[0].length, l.dealt[1].length), (0, 3, 2));
      expect(l.dealt[0].last.$2, Item.pliers);
      expect(m.items[0].where((e) => e == Item.pliers).length, lessThanOrEqualTo(2));
      for (final (slot, item) in l.dealt[0]) {
        expect(m.items[0][slot], item);
      }
      m.chamber.clear();
      final next = m.load();
      expect((next.consoled, next.dealt[0].length), (null, 2));
    }
  });

  test('com o placar empatado ninguém ganha alicate, mas quem perdeu ainda abre', () {
    for (final mode in [GameMode.quick, GameMode.classic]) {
      final m = Match(mode, rng: Random(8)), openings = <(int, int?)>[];
      for (final loser in [1, 0, 1]) {
        m.startRound(first: m.nextStarter ?? 0);
        final l = m.load();
        openings.add((m.turn, l.consoled));
        if (l.consoled == null) expect(l.dealt[0].length, l.dealt[1].length);
        m.lives[loser] = 0;
        m.finishRound();
      }
      expect(openings, [(0, null), (1, 1), (0, null)], reason: mode.name);
    }
  });

  test('round sem itens não consola ninguém', () {
    final m = Match(GameMode.classic, rng: Random(2))
      ..startRound(first: 0)
      ..load();
    expect(m.load().consoled, isNull);
  });

  test('pavio curto aperta a cada carga', () {
    final m = Match(GameMode.quick, rng: Random(4))..startRound(first: 0);
    expect(m.fuseSeconds, 0);
    final fuses = <int>[];
    for (var i = 0; i < 6; i++) {
      m.chamber.clear();
      m.load();
      fuses.add(m.fuseSeconds);
    }
    expect(fuses, [7, 6, 5, 4, 4, 4]);
  });

  // Limits make an item for two a little rarer in `quick`.
  test('os itens da vez saem em todo modo de câmara, com chance parecida, e os lacrados nunca', () {
    for (final (mode, gifts, sealed) in [
      for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) ...[
        (mode, const <Gift>{}, const {Item.vest, Item.watch}),
        (mode, all, const <Item>{}),
      ],
    ]) {
      final m = Match(mode, rng: Random(4), gifts: gifts)
        ..round = 1
        ..startRound(first: 0);
      final dealt = <Item, int>{};
      var n = 0;
      for (var i = 0; i < 3000; i++) {
        m
          ..loads = 1
          ..chamber.clear();
        m.items[0].fillRange(0, 8, null);
        m.items[1].fillRange(0, 8, null);
        for (final (_, item) in m.load().dealt.expand((d) => d)) {
          dealt.update(item, (n) => n + 1, ifAbsent: () => 1);
          n++;
        }
      }
      for (final item in Item.values) {
        final share = (dealt[item] ?? 0) / n;
        if (sealed.contains(item)) {
          expect(share, 0, reason: '${mode.name}, ${item.name}');
        } else {
          expect(share, closeTo(1 / (Item.values.length - sealed.length), .025), reason: '${mode.name}, ${item.name}');
        }
      }
    }
  });

  test('carga ímpar, que favorece quem está na vez, é minoria', () {
    for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
      final m = Match(mode, rng: Random(3))..startRound(first: 0);
      final (lo, hi) = mode.shells;
      final totals = <int, int>{};
      for (var i = 0; i < 6000; i++) {
        m.chamber.clear();
        m.law = null;
        final l = m.load();
        if (i == 0) {
          expect(l.shown.length, inInclusiveRange(3, 4));
        } else if (l.law == null) {
          totals.update(l.shown.length, (n) => n + 1, ifAbsent: () => 1);
        }
        if (l.live == 0 || l.blank == 0) fail('nothing to guess: ${l.shown}, ${l.law}');
      }
      if (mode.laws) continue;
      expect(totals.keys.toSet(), {for (var n = lo; n <= hi; n++) n});
      final odd = totals.entries.where((e) => e.key.isOdd).fold(0, (a, e) => a + e.value) / 6000;
      expect(odd, closeTo(mode == GameMode.classic ? 3 / 14 : 1 / 4, .03));
    }
  });

  test('duelo não tem pavio', () {
    final m = Match(GameMode.classic, rng: Random(4))
      ..startRound(first: 0)
      ..load();
    expect(m.fuseSeconds, 0);
  });

  test('entrega: até 8 na bandeja, 2 cópias, 1 de cada item para dois e só 1 deles em quick', () {
    for (final (mode, duos) in [(GameMode.quick, 1), (GameMode.classic, 3), (GameMode.chaos, 3)]) {
      var most = 0;
      for (var seed = 0; seed < 80; seed++) {
        final m = Match(mode, rng: Random(seed), gifts: seed.isEven ? const {} : all)
          ..round = mode.rounds.length - 1
          ..startRound(first: 0);
        for (var i = 0; i < 6; i++) {
          m.chamber.clear();
          m.load();
          for (final tray in m.items) {
            expect(tray.length, Match.slots);
            for (final it in Item.values) {
              expect(tray.where((e) => e == it).length, lessThanOrEqualTo(it.duo ? 1 : 2));
            }
            most = max(most, tray.nonNulls.where((e) => e.duo).length);
          }
        }
      }
      expect(most, duos, reason: mode.name);
    }
  });

  group('os primeiros itens da partida', () {
    bool hands(Iterable<Dealt> d) => d.any((d) => d.$2 == Item.sticks || d.$2 == Item.rope);

    /// Plays on until a load brings items. Classic has none in its first round.
    LoadInfo served(Match m) {
      while (true) {
        m.startRound(first: 0);
        final l = m.load();
        if (l.dealt.any((d) => d.isNotEmpty)) return l;
        m
          ..lives[m.round.isEven ? 1 : 0] = 0
          ..finishRound();
      }
    }

    test('trazem Palitinho ou Corda a uma bandeja, pelo menos, e os seguintes são só sorte', () {
      for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
        for (final gifts in [const <Gift>{}, all]) {
          var left = 0, right = 0, sticks = 0, rope = 0, later = 0;
          const n = 1500;
          for (var seed = 0; seed < n; seed++) {
            final m = Match(mode, rng: Random(seed), gifts: gifts), l = served(m);
            expect(hands(l.dealt.expand((d) => d)), true, reason: '${mode.name}, semente $seed');
            for (var p = 0; p < 2; p++) {
              expect(l.dealt[p], hasLength(m.config.itemsPerLoad + (l.consoled == p ? 1 : 0) + (l.tasted == p ? 1 : 0)));
              expect([for (final (slot, _) in l.dealt[p]) m.items[p][slot]], [for (final (_, item) in l.dealt[p]) item]);
              final duos = m.items[p].nonNulls.where((e) => e.duo).toList();
              expect([duos.length <= mode.duos, duos.toSet().length], [true, duos.length]);
            }
            if (hands(l.dealt[0])) left++;
            if (hands(l.dealt[1])) right++;
            sticks += l.dealt.expand((d) => d).where((d) => d.$2 == Item.sticks).length;
            rope += l.dealt.expand((d) => d).where((d) => d.$2 == Item.rope).length;
            m.chamber.clear();
            for (final tray in m.items) {
              tray.fillRange(0, Match.slots, null);
            }
            if (hands(m.load().dealt.expand((d) => d))) later++;
          }
          expect(left / right, closeTo(1, .1), reason: mode.name);
          expect(sticks / rope, closeTo(1, .1), reason: mode.name);
          expect(later / n, lessThan(.8), reason: mode.name);
        }
      }
    });

    test('nem por isso mexem no presente de uma carta', () {
      for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
        for (final (gift, item) in const [(Gift.vest, Item.vest), (Gift.watch, Item.watch)]) {
          for (var seed = 0; seed < 200; seed++) {
            final m = Match(mode, rng: Random(seed))
              ..receive(gift)
              ..round = min(1, mode.rounds.length - 1);
            final l = served(m);
            expect([for (final d in l.dealt) d.first], [(0, item), (0, item)]);
            // The watch is all the room there is for two in `quick`.
            expect(hands(l.dealt.expand((d) => d)), mode != GameMode.quick || gift != Gift.watch, reason: '${mode.name}, semente $seed');
          }
        }
      }
    });
  });

  test('um item para dois ganho no palitinho não conta para o limite, que é da entrega', () {
    final m = table(GameMode.quick, [V], mine: [Item.sticks, Item.rope], his: [Item.rope])
      ..use(0, 0)
      ..settleSticks(1, 1)
      ..take(0);
    expect(m.items[0].take(3), [Item.rope, Item.rope, null]);
  });

  test('de madrugada a casa não dá mais serra', () {
    for (final mode in [GameMode.quick, GameMode.classic, GameMode.chaos]) {
      final m = Match(mode, rng: Random(6))
        ..round = mode.rounds.length - 1
        ..startRound(first: 0);
      var before = 0;
      for (var i = 0; i < 400; i++) {
        m.chamber.clear();
        m.items[0].fillRange(0, 8, null);
        m.items[1].fillRange(0, 8, null);
        m.loads = i.isEven ? 1 : mode.lateLoad;
        final saws = m.load().dealt.expand((d) => d).where((d) => d.$2 == Item.saw).length;
        m.late ? expect(saws, 0) : before += saws;
      }
      expect(before, greaterThan(20), reason: mode.name);
    }
  });

  test('melhor de 3 acaba na segunda vitória, com resumo', () {
    final m = Match(GameMode.quick, rng: Random(1));
    for (final loser in [1, 0, 1]) {
      expect(m.matchOver, false);
      m.startRound(first: m.nextStarter ?? 0);
      m
        ..chamber.clear()
        ..chamber.add(C)
        ..lives[loser] = 1
        ..turn = 1 - loser
        ..shoot(loser)
        ..finishRound();
    }
    final s = m.summary();
    expect([m.matchOver, s.winner, s.rounds, s.wins, s.blow, s.mode], [true, 0, 3, [2, 1], FinalBlow.rival, GameMode.quick]);
  });

  for (final mode in GameMode.values) {
    test('5000 partidas aleatórias de ${mode.name}, com e sem cartas, terminam com estado válido', () {
      final rng = Random(7);
      for (var g = 0; g < 5000; g++) {
        final open = g.isOdd;
        final m = Match(mode, rng: rng, record: g % 50 < 2, gifts: open ? all : const {}, lawful: open && g % 4 == 1);
        randomMatch(m, rng, (m) {
          for (var p = 0; p < 2; p++) {
            if (m.lives[p] < 0 || m.lives[p] > m.maxLives) fail('lives ${m.lives}');
          }
          if (m.flames < 0 || m.flames > mode.flames) fail('flames ${m.flames}');
          // Only the house may take the last candle of both at once.
          if (m.lives[0] == 0 && m.lives[1] == 0 && mode != GameMode.house) fail('both out');
          if (!open && (m.vests.contains(true) || m.law == Law.troco || m.law == Law.silencio)) fail('sealed');
          if (m.law != null && !m.lawful) fail('law ${m.law} in ${mode.name}');
        });
        expect(m.wins[m.matchWinner], mode.winsNeeded);
        if (m.record) {
          final json = [for (final e in m.log) GameEvent.fromJson(e.toJson())];
          expect(MatchStats.of(json).toJson(), m.summary().stats.toJson());
          for (var p = 0; p < 2; p++) {
            final s = m.summary().stats[p];
            expect((s.shots, s.selfBlanks, s.itemsUsed), (m.shotsFired[p], m.selfBlanks[p], m.itemsUsed[p]));
            expect(s.damage, m.damageDealt[p]);
          }
        }
      }
    });
  }
}
