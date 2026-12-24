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

  /// Both tap at these rates, by a clock of their own.
  void fight(double user, double rival, int seed) {
    go();
    final rates = [user, rival], start = now, hands = [Random(seed), Random(seed + 1)];
    final next = [for (final p in [0, 1]) rates[p] == 0 ? 99.0 : hands[p].nextDouble() / rates[p] + .15];
    while (r.state == RopeState.pull) {
      final t = (now - start).inMicroseconds / 1e6 + 1 / hz;
      for (final p in [0, 1]) {
        while (next[p] <= t) {
          tap(p, start + Duration(microseconds: (next[p] * 1e6).round()));
          next[p] += (.75 + hands[p].nextDouble() * .5) / rates[p];
        }
      }
      frame();
    }
  }
}

/// Shares of tugs won by the user, by the rival, and broken.
(double, double, double) shares(double user, double rival, {int n = 1500}) {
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
        final a = Tug(i)..fight(5.5, 5, i), b = Tug(i, hz: 120)..fight(5.5, 5, i);
        expect(a.r.winner, b.r.winner, reason: 'seed $i');
        expect(a.r.x, closeTo(b.r.x, .02), reason: 'seed $i');
      }
    });

    test('equal people: a small edge for whoever brought the rope', () {
      final (user, rival, broke) = shares(5.5, 5.5);
      expect(user, inInclusiveRange(.50, .60));
      expect(rival, inInclusiveRange(.36, .46));
      expect(broke, inInclusiveRange(.01, .07));
    });

    test('hammering is not enough', () {
      expect(shares(13, 5).$1, lessThanOrEqualTo(.70));
      expect(shares(6, 3).$1, lessThanOrEqualTo(.78));
      expect(shares(5.5, 0).$1, greaterThan(.90));
    });

    test('the edge follows whoever used it', () {
      var w = 0;
      for (var i = 0; i < 1200; i++) {
        final t = Tug(i, user: 1)..fight(5.5, 5.5, 7000 + i);
        if (t.r.winner == 1) w++;
      }
      expect(w / 1200, inInclusiveRange(.50, .60));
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

    test('strands give way in sight, and it lasts from 2.6 to 3.8 s', () {
      for (var i = 0; i < 30; i++) {
        final t = Tug(i), seen = <int>[];
        t.r.onStrand = seen.add;
        t.go();
        final from = t.now;
        t.until(RopeState.done);
        expect(seen, [1, 2, 3]);
        expect((t.now - from).inMilliseconds, inInclusiveRange(2590, 3830));
      }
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
