import 'dart:math';

import 'package:chumbo/stage/eyes_shut.dart';
import 'package:chumbo/stage/rope_tug.dart';
import 'package:chumbo/stage/sticks_duel.dart';
import 'package:flutter_test/flutter_test.dart';

const _spot = Offset(500, 1760);

class Sticks {
  final SticksDuel d;
  Duration now = const Duration(seconds: 100);
  final knocks = <int>[];
  Sticks({bool luck = false}) : d = SticksDuel(rng: Random(4), byLuck: luck) {
    d.onKnock = knocks.add;
  }

  void run(double seconds) {
    for (var i = 0; i < (seconds * 120).round(); i++) {
      now += const Duration(microseconds: 8333);
      d.tick(1 / 120, now);
    }
  }

  void until(SticksState s) {
    for (var i = 0; i < 2400 && d.state != s; i++) {
      run(1 / 120);
    }
    expect(d.state, s);
  }

  void put(int p, int id, [Offset at = _spot]) => d.down(p, id, at, now);

  /// To the moment of the signal, with the count still open for 40 ms.
  Duration signal() {
    until(SticksState.counting);
    return now;
  }
}

/// Taps a second that somebody tries for, along a tug.
typedef Hand = double Function(double t);
Hand steady(double rate) =>
    (_) => rate;

class Tug {
  final RopeTug r;
  final int hz;
  Duration now = const Duration(seconds: 100);
  int _id = 0;
  Tug(int seed, {this.hz = 60, bool luck = false, int user = 0}) : r = RopeTug(user: user, rng: Random(seed), byLuck: luck);

  void frame() {
    now += Duration(microseconds: (1e6 / hz).round());
    r.tick(1 / hz, now);
  }

  void until(RopeState s) {
    for (var i = 0; i < 12 * hz && r.state != s; i++) {
      frame();
    }
    expect(r.state, s);
  }

  void go() {
    r
      ..down(0, 900, _spot, now)
      ..down(1, 901, _spot, now);
    until(RopeState.pull);
    r
      ..up(900)
      ..up(901);
  }

  void tap(int p, Duration when) {
    r.down(p, ++_id, _spot, when);
    r.up(_id);
  }

  /// Seconds since the go.
  double get clock => (now - _go).inMicroseconds / 1e6;
  Duration _go = Duration.zero;

  /// Both tap like this, person 0 first, each by a clock of their own.
  void fight(Hand a, Hand b, int seed) {
    go();
    _go = now;
    final hands = [a, b], rngs = [Random(seed), Random(seed + 1)];
    final next = [for (final p in [0, 1]) rngs[p].nextDouble() / max(1, hands[p](0)) + .15];
    while (r.state == RopeState.pull) {
      for (final p in [0, 1]) {
        while (next[p] <= clock + 1 / hz) {
          final rate = hands[p](next[p]);
          if (rate <= 0) {
            next[p] += .02;
            continue;
          }
          tap(p, _go + Duration(microseconds: (next[p] * 1e6).round()));
          next[p] += (.75 + rngs[p].nextDouble() * .5) / rate;
        }
      }
      frame();
    }
  }
}

/// Shares of tugs won by the user, by the rival, and broken.
(double, double, double) shares(Hand user, Hand rival, {int n = 1500}) {
  final w = [0, 0, 0];
  for (var i = 0; i < n; i++) {
    final t = Tug(i)..fight(user, rival, 7000 + i);
    w[t.r.winner ?? 2]++;
  }
  return (w[0] / n, w[1] / n, w[2] / n);
}

void main() {
  group('sticks', () {
    test('one finger and two give the same sign, three give none', () {
      final s = Sticks()..until(SticksState.waiting);
      s.put(0, 1);
      s.run(.2);
      expect(s.d.ready(0), isFalse);
      s.run(.2);
      expect(s.d.ready(0), isTrue);
      s.put(0, 2);
      s.run(.05);
      expect((s.d.ready(0), s.d.tooMany(0)), (true, false));
      s.put(0, 3);
      s.run(.05);
      expect((s.d.ready(0), s.d.tooMany(0)), (false, true));
      expect(s.knocks, isEmpty);
    });

    test('three knocks once both are ready, and then nothing can be changed', () {
      final s = Sticks();
      s
        ..put(0, 1, const Offset(300, 1700))
        ..put(1, 2, const Offset(400, 1700))
        ..put(1, 3, const Offset(600, 1720));
      s.until(SticksState.knocking);
      final from = s.now;
      final at = s.signal();
      expect(s.knocks, [1, 2, 3]);
      expect((at - from).inMilliseconds, closeTo(1200, 20));
      s.d.up(3, s.now);
      s.put(0, 4);
      s.until(SticksState.done);
      expect(s.d.shown, [1, 2]);
      expect(s.d.tips, [
        [const Offset(300, 1700)],
        unorderedEquals([const Offset(400, 1700), const Offset(600, 1720)]),
      ]);
    });

    test('a finger that slipped 40 ms before the signal counts, at 100 ms it does not', () {
      for (final (ms, n) in const [(40, 2), (100, 1)]) {
        final s = Sticks()
          ..put(0, 1)
          ..put(1, 2)
          ..put(1, 3);
        final at = s.signal();
        s.d.up(3, at - Duration(milliseconds: ms));
        s.until(SticksState.done);
        expect(s.d.shown, [1, n], reason: '$ms ms');
        expect(s.d.tips[1], hasLength(n));
      }
    });

    test('changing in the last 40 ms is too late, however fast the event', () {
      final s = Sticks()
        ..put(0, 1)
        ..put(1, 2);
      final at = s.signal();
      s.d.down(0, 9, _spot, at - const Duration(milliseconds: 40));
      s.until(SticksState.done);
      expect(s.d.shown, [1, 1]);
    });

    test('three fingers at the signal are none', () {
      final s = Sticks()
        ..put(0, 1)
        ..put(1, 2);
      s.until(SticksState.knocking);
      s
        ..put(0, 3)
        ..put(0, 4);
      s.until(SticksState.done);
      expect(s.d.shown, [0, 1]);
    });

    test('whoever does not come shows nothing; without anybody there are no knocks', () {
      final s = Sticks()..put(1, 1);
      s.until(SticksState.knocking);
      s.until(SticksState.done);
      expect(s.d.shown, [0, 1]);
      final n = Sticks();
      n.until(SticksState.done);
      expect((n.knocks.length, n.d.shown[0], n.d.shown[1]), (0, 0, 0));
    });

    test('a system cancel starts it over, and the second time the table draws', () {
      final s = Sticks()
        ..put(0, 1)
        ..put(1, 2);
      s.until(SticksState.knocking);
      s.d.cancel(1);
      s.d.cancel(2);
      expect((s.d.state, s.d.restarts, s.d.cut), (SticksState.waiting, 1, true));
      s
        ..put(0, 1)
        ..put(1, 2);
      s.until(SticksState.knocking);
      s.run(.7);
      s.d.interrupted();
      // Whoever paused knows what happened.
      expect((s.d.state, s.d.cut), (SticksState.luck, false));
      s.until(SticksState.done);
      expect(s.d.shown, everyElement(isIn([1, 2])));
    });

    test('by luck nobody has to touch anything', () {
      final s = Sticks(luck: true)..until(SticksState.done);
      expect(s.knocks, isEmpty);
      expect(s.d.shown, everyElement(isIn([1, 2])));
    });
  });

  group('rope', () {
    test('starts with both hands on it for a moment, from zero if one slips', () {
      final t = Tug(1)..until(RopeState.grip);
      t.r.down(0, 1, _spot, t.now);
      t.r.down(1, 2, _spot, t.now);
      for (var i = 0; i < 18; i++) {
        t.frame();
      }
      expect(t.r.grip, closeTo(.75, .05));
      t.r.up(2);
      t.frame();
      expect((t.r.grip, t.r.state), (0, RopeState.grip));
      t.r.down(1, 3, _spot, t.now);
      t.until(RopeState.pull);
      expect(t.r.contested, isTrue);
    });

    test('alone at the rope wins without a fight, and nobody means no shot', () {
      final t = Tug(1);
      t.r.down(1, 1, _spot, t.now);
      t.until(RopeState.done);
      expect((t.r.winner, t.r.contested, t.r.broke), (1, false, false));
      final n = Tug(1)..until(RopeState.done);
      expect((n.r.winner, n.r.broke), (null, false));
    });

    test('the same tug at 60 and at 120 Hz', () {
      for (var i = 0; i < 40; i++) {
        final a = Tug(i)..fight(steady(5.5), steady(5), i), b = Tug(i, hz: 120)..fight(steady(5.5), steady(5), i);
        // A tap may fall into the next step, and that is all the difference.
        const least = RopeTug.kick * RopeTug.step * 1.2;
        expect(a.r.x, closeTo(b.r.x, least), reason: 'seed $i');
        expect(a.r.strands, 3);
        if (a.r.x.abs() > least + RopeTug.level) expect(a.r.winner, b.r.winner, reason: 'seed $i');
      }
    });

    test('equal hands: a fight for the middle, with a small edge for whoever brought the rope', () {
      for (final r in const [4.0, 5.5, 7.0]) {
        final (user, rival, broke) = shares(steady(r), steady(r));
        expect(user, inInclusiveRange(.47, .56), reason: '$r a second');
        expect(rival, inInclusiveRange(.41, .50), reason: '$r a second');
        expect(broke, inInclusiveRange(.01, .06), reason: '$r a second');
      }
      var crossed = 0, late = 0;
      for (var i = 0; i < 600; i++) {
        final t = Tug(i);
        double? last;
        t.r.onCross = () => last = t.clock;
        t.fight(steady(5.5), steady(5.5), 7000 + i);
        if (last == null) continue;
        crossed++;
        if (t.clock - last! < .8) late++;
      }
      expect(crossed / 600, greaterThan(.88));
      expect(late / 600, greaterThan(.6));
    });

    test('the faster hand has it, on either side, and is never quite sure', () {
      expect(shares(steady(6), steady(4)).$1, inInclusiveRange(.84, .92));
      expect(shares(steady(4), steady(6)).$2, inInclusiveRange(.78, .88));
      expect(shares(steady(5.5), steady(4.5)).$1, inInclusiveRange(.64, .74));
      expect(shares(steady(4.5), steady(5.5)).$2, inInclusiveRange(.57, .68));
      expect(shares(steady(6), steady(3)).$1, greaterThan(.95));
      expect(shares(steady(3), steady(6)).$2, greaterThan(.93));
      expect(shares(steady(5.5), steady(0)).$1, greaterThan(.98));
    });

    test('two fingers are worth one that keeps the rhythm', () {
      expect(shares(steady(13), steady(5.5)).$1, closeTo(shares(steady(6.5), steady(5.5)).$1, .04));
    });

    test('nobody gains by lagging behind on purpose, or by saving strength', () {
      const at = RopeTug.strandsAt;
      Hand pausing(double back) =>
          (t) => at.any((e) => t > e - .3 && t < e + back) ? 0 : 5.5;
      final even = shares(steady(5.5), steady(5.5)).$1;
      expect(shares(pausing(0), steady(5.5)).$1, lessThan(even - .08));
      expect(shares(pausing(.15), steady(5.5)).$1, lessThan(even - .2));
      final all = shares(steady(5.5), steady(6.5)).$2;
      expect(shares(steady(5.5), (t) => t < 2.2 ? 0 : 6.5).$2, lessThan(all - .05));
      expect(shares(steady(5.5), (t) => 7 - t).$2, lessThan(.38), reason: 'tired hands');
    });

    test('the edge follows whoever used it', () {
      var w = 0;
      for (var i = 0; i < 1500; i++) {
        final t = Tug(i, user: 1)..fight(steady(5.5), steady(5.5), 7000 + i);
        if (t.r.winner == 1) w++;
      }
      expect(w / 1500, inInclusiveRange(.47, .56));
    });

    test('three strands give way: the knot jumps in sight, blind to who is ahead', () {
      for (var i = 0; i < 60; i++) {
        final seen = <List<double>>[];
        for (final (a, b) in const [(6.0, 0.0), (0.0, 6.0), (5.0, 5.0)]) {
          final t = Tug(i), places = [RopeTug.edge], order = <int>[];
          double? last;
          t.r.onSlip = (n, by) {
            order.add(n);
            last = t.clock;
            places.add(t.r.place);
            // Where it says the gun will go is where it goes, hands aside.
            expect(t.r.x + by, inInclusiveRange(-1.6, 1.6));
          };
          t.fight(steady(a), steady(b), i);
          expect(order, [1, 2, 3]);
          expect(t.clock, inInclusiveRange(2.86, 3.76));
          expect(t.clock - last!, inInclusiveRange(.27, .94), reason: 'time to answer the last one');
          for (var k = 1; k < places.length; k++) {
            expect((places[k] - places[k - 1]).abs(), greaterThanOrEqualTo(RopeTug.least));
            expect(places[k], inInclusiveRange(RopeTug.edge - RopeTug.reach, RopeTug.edge + RopeTug.reach));
          }
          seen.add(places);
        }
        expect(seen[1], seen[0]);
        expect(seen[2], seen[0]);
        // And the same with nobody listening.
        expect((Tug(i)..fight(steady(5), steady(5), i)).r.place, seen[0].last);
      }
    });

    test('left alone, the gun follows the knot and stays there', () {
      final t = Tug(5);
      double? place, aim;
      t.r.onSlip = (n, by) {
        if (n > 1) return;
        place = t.r.place;
        aim = t.r.x + by;
      };
      t.go();
      while (place == null) {
        t.frame();
      }
      // It gets there within a quarter of a second, and swings a little past.
      var most = 0.0;
      final from = t.r.x, way = (aim! - from).sign;
      for (var i = 0; i < 24; i++) {
        t.frame();
        most = max(most, (t.r.x - from) * way);
        if (i == 15) expect((t.r.x - aim!).abs(), lessThan((aim! - from).abs() * .35));
      }
      expect(most, greaterThan((aim! - from).abs() * .9));
    });

    test('touches before the go move nothing, and past the reserve neither', () {
      final t = Tug(3);
      final hits = <bool>[];
      t.r.onTug = (_, strong, _) => hits.add(strong);
      t.go();
      t.tap(1, t.now - const Duration(milliseconds: 30));
      t.frame();
      expect(hits, isEmpty);
      for (var i = 0; i < 4; i++) {
        t.tap(1, t.now);
      }
      t.frame();
      expect(hits, [true, true, false, false]);
    });

    test('a system cancel starts it over, and the second time the gun spins', () {
      final t = Tug(2)..go();
      t.r.down(0, 50, _spot, t.now);
      t.r.cancel(50);
      expect((t.r.state, t.r.cut), (RopeState.grip, true));
      t.go();
      expect(t.r.cut, isFalse);
      t.r.interrupted();
      expect((t.r.state, t.r.cut), (RopeState.luck, false));
      t.until(RopeState.done);
      expect(t.r.winner, isNotNull);
      expect(t.r.broke, isFalse);
    });

    test('by luck it never breaks and leans to the rival', () {
      var w = 0;
      for (var i = 0; i < 3000; i++) {
        final r = RopeTug(user: 0, rng: Random(i), byLuck: true);
        r.tick(1, Duration.zero);
        expect(r.state, RopeState.luck);
        if (r.winner == 0) w++;
      }
      expect(w / 3000, closeTo(.55, .03));
    });
  });

  group('blindfold', () {
    void run(EyesShut e, double seconds, {bool holding = false, bool open = false}) {
      for (var i = 0; i < (seconds * 60).round(); i++) {
        e.tick(1 / 60, holding: holding, open: open && e.dark);
      }
    }

    EyesShut dark() {
      final e = EyesShut();
      run(e, .9);
      e.down();
      run(e, .6);
      expect((e.state, e.dark), (BlindState.shut, true));
      return e;
    }

    test('eyes are believed after half a second of finger', () {
      final e = EyesShut();
      run(e, .9);
      e.down();
      run(e, .3);
      e.up();
      run(e, .1);
      expect((e.state, e.progress), (BlindState.waiting, 0));
      e.down();
      run(e, .55);
      expect(e.dark, isTrue);
    });

    test('five seconds of box in all, with short breaks', () {
      final e = dark();
      run(e, 3, holding: true, open: true);
      run(e, .5);
      run(e, 1.9, holding: true, open: true);
      expect(e.state, BlindState.shut);
      run(e, .2, holding: true, open: true);
      expect(e.state, BlindState.over);
    });

    test('ends .8 s after the last look, and 8 s without any', () {
      final e = dark();
      run(e, 1, holding: true, open: true);
      run(e, .7);
      expect(e.state, BlindState.shut);
      run(e, .2);
      expect(e.state, BlindState.over);
      final n = dark();
      run(n, 7.8);
      expect(n.state, BlindState.shut);
      run(n, .4);
      expect(n.state, BlindState.over);
    });

    test('the finger away closes the box and stops the clock, twice', () {
      final e = dark();
      run(e, 1, holding: true, open: true);
      for (var i = 0; i < 2; i++) {
        e.up();
        expect(e.dark, isFalse);
        run(e, 2, holding: true, open: true);
        expect((e.state, e.seen < 1.05), (BlindState.shut, true));
        e.down();
        expect(e.dark, isTrue);
      }
      e.up();
      expect(e.dark, isTrue, reason: 'the third time it goes on without it');
    });

    test('being stubborn does not undo it, and nobody is left in the dark', () {
      final e = EyesShut();
      run(e, 9);
      expect(e.dark, isTrue);
      final n = dark()..up();
      run(n, 15.1);
      expect(n.state, BlindState.over);
    });

    test('back from another app: the finger again, and time for a glance', () {
      final e = dark();
      run(e, 4.6, holding: true, open: true);
      e.interrupted();
      expect((e.state, e.dark), (BlindState.waiting, false));
      e.down();
      run(e, .6);
      run(e, 1.4, holding: true, open: true);
      expect(e.state, BlindState.shut);
      run(e, .2, holding: true, open: true);
      expect(e.state, BlindState.over);
    });
  });
}
