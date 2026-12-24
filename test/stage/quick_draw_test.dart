import 'dart:math';

import 'package:chumbo/stage/quick_draw.dart';
import 'package:flutter_test/flutter_test.dart';

class Sim {
  final QuickDraw d;
  Duration now = const Duration(seconds: 100);
  Sim({int seed = 1, bool luck = false, bool short = false}) : d = QuickDraw(rng: Random(seed), byLuck: luck, short: short);

  void run(double seconds) {
    for (var i = 0; i < (seconds * 120).round(); i++) {
      now += const Duration(microseconds: 8333);
      d.tick(1 / 120, now);
    }
  }

  void until(DrawState s) {
    for (var i = 0; i < 4000 && d.state != s; i++) {
      run(1 / 120);
    }
    expect(d.state, s);
  }

  void both() {
    d.down(0);
    d.down(1);
  }

  /// Releases with an exact reaction, as the hardware would stamp it.
  void release(int p, Duration signal, int ms) => d.up(p, signal + Duration(milliseconds: ms));
}

void main() {
  test('needs both thumbs, and lifting early costs nothing', () {
    final s = Sim();
    s.d.down(0);
    s.run(3);
    expect(s.d.state, DrawState.waiting);
    s.d.down(1);
    s.run(.5);
    expect(s.d.state, DrawState.lighting);
    s.d.up(1, s.now);
    s.run(.1);
    expect(s.d.state, DrawState.waiting);
    s.d.down(1);
    s.until(DrawState.steady);
    s.run(.2);
    s.d.up(0, s.now);
    expect((s.d.state, s.d.burnt), (DrawState.waiting, null));
  });

  test('fastest after the flash wins, whatever order the events come in', () {
    final s = Sim()..both();
    s.until(DrawState.signal);
    final at = s.now;
    s.run(.3);
    s.release(1, at, 260);
    s.release(0, at, 231);
    s.run(.1);
    expect(s.d.winner, 0);
    expect(s.d.reaction, [231, 260]);
  });

  test('a lone release still waits for the other, then wins', () {
    final s = Sim()..both();
    s.until(DrawState.signal);
    final at = s.now;
    s.run(.25);
    s.release(1, at, 250);
    s.run(.02);
    expect(s.d.state, DrawState.signal);
    s.run(.05);
    expect((s.d.state, s.d.winner), (DrawState.done, 1));
  });

  test('before the flash, or humanly too fast, is a false start', () {
    final s = Sim()..both();
    s.until(DrawState.steady);
    s.run(.8);
    s.d.up(0, s.now);
    s.run(.06);
    expect((s.d.state, s.d.burnt, s.d.winner), (DrawState.falseStart, 0, 1));
    final f = Sim(seed: 3)..both();
    f.until(DrawState.signal);
    f.release(1, f.now, 60);
    f.run(.15);
    expect((f.d.burnt, f.d.winner), (1, 0));
  });

  test('both false starts: the earlier one loses', () {
    final s = Sim()..both();
    s.until(DrawState.steady);
    s.run(.9);
    s.d.up(1, s.now - const Duration(milliseconds: 5));
    s.d.up(0, s.now);
    s.run(.06);
    expect(s.d.winner, 0);
  });

  test('ties replay, the third goes to chance', () {
    final s = Sim()..both();
    for (var i = 0; i < 3; i++) {
      s.until(DrawState.signal);
      final at = s.now;
      s.run(.3);
      s.release(0, at, 240);
      s.release(1, at, 247);
      s.run(.02);
      if (i < 2) {
        expect(s.d.state, DrawState.tie);
        s.both();
      }
    }
    expect(s.d.state, DrawState.luck);
    s.run(2.6);
    expect(s.d.winner, isNotNull);
  });

  test('the flash holds good until somebody lets go: slow is not early', () {
    final s = Sim()..both();
    var reminded = 0;
    s.d.onRemind = () => reminded++;
    s.until(DrawState.signal);
    final at = s.now;
    s.run(2.5);
    expect((s.d.state, reminded), (DrawState.signal, 1));
    s.run(4.5);
    expect((s.d.state, reminded), (DrawState.signal, 3));
    s.release(1, at, 7000);
    s.run(.08);
    expect((s.d.state, s.d.burnt, s.d.winner), (DrawState.done, null, 1));
    expect(s.d.reaction, [null, 7000]);
  });

  test('a system cancel never punishes', () {
    for (final state in [DrawState.steady, DrawState.signal]) {
      final s = Sim()..both();
      s.until(state);
      s.run(.7);
      s.d.cancel(0);
      expect((s.d.state, s.d.burnt), (DrawState.waiting, null));
    }
  });

  test('chance mode skips the reflex and is fair', () {
    var zero = 0;
    for (var seed = 0; seed < 400; seed++) {
      final s = Sim(seed: seed, luck: true)..both();
      s.until(DrawState.done);
      if (s.d.winner == 0) zero++;
    }
    expect(zero, inInclusiveRange(160, 240));
  });
}
