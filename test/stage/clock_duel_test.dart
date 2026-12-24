import 'dart:math';

import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/clock_duel.dart';
import 'package:flutter_test/flutter_test.dart';

class Clock {
  final ClockDuel d;
  final int hz;
  Duration now = const Duration(seconds: 100);

  /// When the signal came, and what was heard since, in seconds after it.
  late Duration signal;
  final states = <ClockState>[];
  final ticks = <double>[], counts = <double>[];
  Clock({int seed = 1, this.hz = 120, bool luck = false, bool taps = false}) : d = ClockDuel(rng: Random(seed), byLuck: luck, tapHolds: taps) {
    d
      ..onState = (s) {
        states.add(s);
        if (s == ClockState.counting) signal = now;
      }
      ..onTick = ((_) => ticks.add(since))
      ..onCount = () => counts.add(since);
  }

  double get since => (now - signal).inMicroseconds / 1e6;

  void frame() {
    now += Duration(microseconds: (1e6 / hz).round());
    d.tick(1 / hz, now);
  }

  void run(double seconds) {
    for (var i = 0; i < (seconds * hz).round(); i++) {
      frame();
    }
  }

  void until(ClockState s) {
    for (var i = 0; i < 40 * hz && d.state != s; i++) {
      frame();
    }
    expect(d.state, s);
  }

  void both() {
    until(ClockState.grip);
    d
      ..down(0, 1, now)
      ..down(1, 2, now);
  }

  /// To the signal, with both thumbs down.
  void go() {
    both();
    until(ClockState.counting);
  }

  /// The hardware stamps the release [ms] after the signal, whenever the news
  /// comes.
  void release(int p, int ms) => d.up(p + 1, signal + Duration(milliseconds: ms));
}

void main() {
  test('os dois seguram, silêncio curto de duração sorteada, e o sinal', () {
    final pauses = <int>{};
    for (var seed = 0; seed < 60; seed++) {
      final c = Clock(seed: seed)..until(ClockState.grip);
      c.d.down(0, 1, c.now);
      c.run(2);
      expect(c.d.state, ClockState.grip);
      c.d.down(1, 2, c.now);
      final from = c.now;
      c.until(ClockState.steady);
      expect((c.now - from).inMilliseconds, closeTo(500, 20));
      final steady = c.now;
      c.until(ClockState.counting);
      final pause = (c.now - steady).inMilliseconds;
      expect(pause, inInclusiveRange(490, 1110));
      pauses.add(pause);
    }
    expect(pauses.length, greaterThan(20));
  });

  test('soltar antes do sinal não custa nada, mas não dá para enrolar', () {
    final c = Clock()..both();
    for (var i = 0; i < 3; i++) {
      c.until(ClockState.steady);
      c.d.up(1, c.now);
      c.run(.1);
      expect((c.d.state, c.d.restarts, c.d.slipped), (ClockState.grip, 0, false));
      c.d.down(0, 1, c.now);
    }
    c.d.up(1, c.now);
    expect(c.d.waited, greaterThan(1.5));
    c.until(ClockState.done);
    // All the waiting adds up, and only person 1 is there at the end of it.
    expect(c.d.waited, closeTo(ClockDuel.patience, .02));
    expect([c.d.let, c.d.contested], [
      [null, 0],
      false,
    ]);
  });

  test('vale a hora do toque, não a do quadro nem a da notícia', () {
    for (final hz in const [60, 90, 120]) {
      final c = Clock(hz: hz)..go();
      c.run(8.2);
      // The news comes late and in the wrong order.
      c
        ..release(1, 8020)
        ..release(0, 6410)
        ..frame();
      expect([c.d.state, c.d.let, c.d.contested], [
        ClockState.done,
        [6410, 8020],
        true,
      ]);
    }
  });

  test('quem solta primeiro não deixa sinal nenhum', () {
    for (var seed = 0; seed < 40; seed++) {
      final quiet = Clock(seed: seed)..go(), left = Clock(seed: seed)..go();
      left.run(2);
      quiet.run(2);
      left.release(0, 2000);
      final told = left.states.length;
      for (var i = 0; i < 11 * 120; i++) {
        quiet.frame();
        left.frame();
        expect((left.d.held(0), left.d.held(1), left.d.state), (true, true, ClockState.counting));
      }
      expect(left.states.length, told);
      expect([left.ticks, left.counts], [quiet.ticks, quiet.counts]);
    }
  });

  test('soltar logo depois do sinal recomeça uma vez, para os dois', () {
    final c = Clock()..go();
    c.run(1);
    c
      ..release(0, 900)
      ..frame();
    expect((c.d.state, c.d.slipped, c.d.restarts), (ClockState.grip, true, 0));
    c.d.down(0, 1, c.now);
    c.until(ClockState.counting);
    expect(c.d.slipped, false);
    // The other person does not get one of their own.
    c.run(1);
    c
      ..release(1, 950)
      ..frame();
    expect(c.d.state, ClockState.counting);
    c.run(6);
    c
      ..release(0, 6900)
      ..frame();
    expect(c.d.let, [6900, 950]);
  });

  test('a mão que saiu antes do sinal, com notícia atrasada, volta ao começo', () {
    final c = Clock()..go();
    c.release(0, -5);
    expect((c.d.state, c.d.slipped), (ClockState.grip, false));
  });

  test('catorze segundos é o fim, e a notícia atrasada ainda vale', () {
    final c = Clock()..go();
    c.run(14.01);
    expect(c.d.state, ClockState.counting);
    c.release(1, 13990);
    c.run(.1);
    expect([c.d.state, c.d.let], [
      ClockState.done,
      [null, 13990],
    ]);
    final d = Clock()..go();
    d.run(14.1);
    expect([d.d.let, d.d.contested], [
      [null, null],
      true,
    ]);
  });

  test('quem não vem em oito segundos perde; se ninguém vem, ninguém perde', () {
    for (final came in const [0, 1, null]) {
      final c = Clock()..until(ClockState.grip);
      if (came != null) c.d.down(came, 1, c.now);
      final from = c.now;
      c.until(ClockState.done);
      expect((c.now - from).inMilliseconds, closeTo(8000, 30));
      expect(c.d.contested, false);
      final m = Match(GameMode.classic, rng: Random(1))..startRound(first: 0);
      m
        ..chamber.addAll([Shell.live, Shell.blank])
        ..phase = MatchPhase.watch;
      expect(m.settleWatch(c.d.let[0], c.d.let[1]).loser, came == null ? null : 1 - came);
    }
  });

  group('um dedo só', () {
    test('dois dedos da mesma pessoa não começam', () {
      final c = Clock()..until(ClockState.grip);
      c.d
        ..down(0, 1, c.now)
        ..down(0, 9, c.now)
        ..down(1, 2, c.now);
      c.run(2);
      expect((c.d.state, c.d.crowded(0), c.d.crowded(1), c.d.held(0)), (ClockState.grip, true, false, false));
      c.d.up(9, c.now);
      c.until(ClockState.counting);
    });

    test('a mão que tapa e encosta no vidro não esconde quem soltou', () {
      final c = Clock()..go();
      c.run(3);
      c.d.down(0, 9, c.now);
      c.run(3.8);
      c.release(0, 6800);
      c
        ..run(.5)
        ..release(1, 7300)
        ..frame();
      expect([c.d.state, c.d.let], [
        ClockState.done,
        [6800, 7300],
      ]);
    });
  });

  group('o sistema tira o dedo', () {
    test('uma vez recomeça, duas a Mesa sorteia', () {
      final c = Clock()..go();
      c.run(5);
      c.release(1, 4900);
      c.d.cancel(1);
      expect([c.d.state, c.d.cut, c.d.restarts, c.d.let], [
        ClockState.grip,
        true,
        1,
        [null, null],
      ]);
      c.both();
      c.until(ClockState.counting);
      expect(c.d.cut, false);
      c.d.cancel(2);
      expect(c.d.state, ClockState.luck);
      c.until(ClockState.done);
      expect(c.d.let[c.d.drawn!], null);
      expect(c.d.let[1 - c.d.drawn!], 0);
    });

    test('mas não de quem já soltou', () {
      final c = Clock()..go();
      c.run(7);
      c.release(0, 6950);
      c.d
        ..down(0, 1, c.now)
        ..cancel(1);
      expect((c.d.state, c.d.let[0]), (ClockState.counting, 6950));
    });

    test('sair do jogo vale o mesmo', () {
      final c = Clock()..both();
      c.until(ClockState.steady);
      c.d.interrupted();
      c.frame();
      expect((c.d.state, c.d.restarts), (ClockState.grip, 0));
      c.go();
      c.d.interrupted();
      expect((c.d.state, c.d.restarts), (ClockState.grip, 1));
    });
  });

  test('com toque no lugar de segurar, o segundo toque solta', () {
    final c = Clock(taps: true)..until(ClockState.grip);
    for (final p in const [0, 1]) {
      c.d
        ..down(p, p, c.now)
        ..up(p, c.now);
    }
    c.until(ClockState.counting);
    c.run(7.5);
    c.d
      ..down(1, 5, c.signal + const Duration(milliseconds: 7100))
      ..up(5, c.now)
      ..down(0, 6, c.signal + const Duration(milliseconds: 7450));
    c.frame();
    expect([c.d.state, c.d.let], [
      ClockState.done,
      [7450, 7100],
    ]);
  });

  test('na sorte a Mesa escolhe quem perde, sem lado preferido', () {
    var first = 0;
    for (var seed = 0; seed < 400; seed++) {
      final c = Clock(seed: seed, luck: true)..until(ClockState.luck);
      if (c.d.drawn == 0) first++;
      if (seed > 5) continue;
      c.until(ClockState.done);
      expect(c.d.let[c.d.drawn!], null);
    }
    expect(first, inInclusiveRange(165, 235));
  });

  test('as distrações não servem de relógio', () {
    final last = <double>[];
    for (var seed = 0; seed < 300; seed++) {
      final c = Clock(seed: seed)..go();
      c.run(13);
      last.add([...c.ticks, ...c.counts].reduce(max));
      expect(c.counts.length, inInclusiveRange(1, 2));
      expect(c.counts.first, greaterThan(.65));
      expect(c.counts.last, lessThan(3.95));
      if (c.counts.length == 2) expect(c.counts[1] - c.counts[0], greaterThan(1.35));
      // Quiet at the end, whoever is still counting.
      expect(last.last, lessThan(6.05));
      if (c.ticks.length < 3) continue;
      final pace = (c.ticks.last - c.ticks.first) / (c.ticks.length - 1);
      expect((pace - 1).abs(), greaterThan(.02), reason: 'an honest second, seed $seed');
    }
    final mean = last.reduce((a, b) => a + b) / last.length;
    final spread = sqrt(last.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / last.length);
    // Counting two or three seconds from the last thing heard has to be worse
    // than counting all seven alone, which people miss by some .6 s.
    expect(spread, greaterThan(.7));
  });
}
