import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/sun_cord.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cord of the blind: what two hands can do with it, and what happens without them.
void main() {
  late SunCord c;
  late List<int> slats;
  late List<(int, bool)> taut;
  var opened = 0;
  setUp(() => c = SunCord());

  void listen() {
    slats = [];
    taut = [];
    opened = 0;
    c
      ..onSlat = slats.add
      ..onTaut = ((p, on) => taut.add((p, on)))
      ..onOpen = () => opened++;
  }

  double runs(double seconds, {double dt = 1 / 60, void Function()? each}) {
    var t = 0.0;
    while (t < seconds && !c.done) {
      c.tick(dt);
      each?.call();
      t += dt;
    }
    return t;
  }

  const low = Offset(0, SunCord.travel);

  test('a hand may catch it in the air: what it does there counts from when the cord lies', () {
    c = SunCord(falling: SunCord.falls);
    listen();
    expect(c.lies, false);
    runs(.2);
    c
      ..down(0, 1, bigMark)
      ..move(1, bigMark + low * .5)
      ..down(1, 2, bigMark)
      ..up(2);
    expect([c.pulled[0], c.held(0), c.held(1)], [closeTo(.5, .001), true, false]);
    expect(taut, isEmpty, reason: 'nothing hangs from it yet');
    runs(.3);
    expect([c.open, c.still, c.speed, slats], [0, 0, 0, isEmpty]);
    runs(.1);
    expect(c.lies, true);
    expect(taut, [(0, true)], reason: 'whoever let go of it in the air has never had it');
    expect(c.speed, 0, reason: 'nothing runs through it at once');
    c
      ..move(1, bigMark + low)
      ..down(1, 3, bigMark)
      ..move(3, bigMark + low);
    runs(3);
    expect((c.done, opened), (true, 1));

    // Whom nobody helps waits as long as ever, from when it lies there.
    c = SunCord(falling: SunCord.falls);
    listen();
    expect(runs(20), closeTo(SunCord.falls + SunCord.alone + 1 / SunCord.fastest, .05));
  });

  test('it opens as far as whoever has pulled less, one slat at a time, and what was pulled stays', () {
    listen();
    runs(.2);
    c
      ..down(0, 1, bigMark)
      ..move(1, bigMark + low * .5);
    runs(1);
    expect([c.pulled[0], c.open], [closeTo(.5, .001), 0], reason: 'nobody opens it alone');
    c
      ..down(1, 2, bigMark)
      ..move(2, bigMark + low * .3);
    runs(1);
    expect(c.open, closeTo(.3, .001));
    c
      ..move(2, bigMark)
      ..up(2);
    runs(.5);
    expect([c.pulled[1], c.open], [closeTo(.3, .001), closeTo(.3, .001)], reason: 'it does not go back');
    // It is taken again wherever a thumb finds it, and goes on from there.
    c
      ..down(1, 3, bigMark + low)
      ..move(3, bigMark + low * 1.7)
      ..move(1, bigMark + low * .95);
    expect([c.pulled[0], c.pulled[1]], [1, 1], reason: 'nearly all of it is all of it');
    expect(c.done, false, reason: 'no blind goes as fast as a thumb');
    final took = runs(2);
    expect(took, closeTo(.7 / SunCord.fastest, .05));
    expect((c.open, opened), (1, 1));
    expect(slats, [for (var i = 1; i <= SunCord.slats; i++) i], reason: 'each of them once');
    expect(taut, [(0, true), (1, true), (1, false), (1, true), (0, false), (1, false)]);
  });

  test('without anybody it goes by itself, and so it does without the other one', () {
    listen();
    expect(runs(20), closeTo(SunCord.alone + 1 / SunCord.fastest, .08));
    expect((opened, c.byItself), (1, true));

    c = SunCord();
    listen();
    runs(2);
    c
      ..down(0, 1, bigMark)
      ..move(1, bigMark + low);
    expect(c.missing, 1);
    expect(runs(20), closeTo(SunCord.late + 1 / SunCord.fastest, .08));
    expect((opened, c.missing), (1, null));

    // Whoever comes at the last moment is still in time: it waits for a hand that moves.
    c = SunCord();
    listen();
    runs(SunCord.alone - .2);
    c.down(1, 1, bigMark);
    for (var i = 1; i <= 8; i++) {
      c.move(1, bigMark + low * (.1 * i));
      runs(.6);
    }
    expect((c.byItself, c.open), (false, 0));
  });

  test('whoever comes back to it is waited for as long as at first', () {
    listen();
    runs(SunCord.alone - .3);
    c.interrupted();
    expect(runs(20), closeTo(SunCord.alone + 1 / SunCord.fastest, .08));

    c = SunCord();
    listen();
    runs(1);
    c
      ..down(0, 1, bigMark)
      ..move(1, bigMark + low);
    runs(SunCord.late - .3);
    c.interrupted();
    expect([c.held(0), c.pulled[0]], [false, 1], reason: 'what was pulled stays pulled');
    expect(runs(20), closeTo(SunCord.late + 1 / SunCord.fastest, .08));
  });

  test('a tap is all of it for whoever plays by tapping, and so is a key', () {
    c = SunCord(tapHolds: true);
    listen();
    runs(.2);
    c
      ..down(0, 1, bigMark)
      ..up(1)
      ..down(1, 2, bigMark)
      ..up(2);
    expect(runs(3), closeTo(1 / SunCord.fastest, .05));

    c = SunCord();
    listen();
    runs(.2);
    c
      ..down(0, -1, bigMark)
      ..down(1, -5, bigMark);
    expect(runs(3), closeTo(1 / SunCord.fastest, .05));
  });

  test('there is nothing left to be pulled once it is open', () {
    listen();
    runs(20);
    c
      ..down(0, 2, bigMark)
      ..move(2, bigMark + low);
    expect([taut, opened, c.held(0)], [isEmpty, 1, false]);
  });

  test('a phone that rings takes the fingers, and not what they did', () {
    listen();
    runs(1);
    c
      ..down(0, 1, bigMark)
      ..move(1, bigMark + low * .6)
      ..interrupted();
    expect([c.held(0), c.pulled[0]], [false, closeTo(.6, .001)]);
    expect(taut, [(0, true), (0, false)]);
  });
}
