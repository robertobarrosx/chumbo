import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/cellar.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:flutter_test/flutter_test.dart';

/// Nobody waits for a picture here, whether or not the test was given any.
class _Drawn extends GameAssets {
  @override
  Future<void> holdWell(Object who) => Future.value();
}

/// The scenes nobody plays through: how long they take, and what they leave behind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Stage s;
  late Choreography show;
  setUp(() {
    s = Stage(_Drawn(), rng: Random(3));
    show = Choreography(s, GameAudio(), Haptics());
  });

  Future<void> run(double seconds, [void Function()? each]) async {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      s.tick(1 / 60);
      for (var i = 0; i < 4; i++) {
        await Future<void>.value();
      }
      each?.call();
    }
  }

  /// Seconds until [scene] is over.
  Future<double> time(Future<void> scene, [void Function()? each]) async {
    var over = false;
    scene.then((_) => over = true);
    final from = s.time;
    while (!over) {
      await run(1 / 60, each);
      if (s.time - from > 20) fail('it never ends');
    }
    return s.time - from;
  }

  group('the way down', () {
    test('is over in five seconds, however deep, and leaves nothing behind', () async {
      for (final (from, to) in [for (final c in Cellar.values) ...[(c, c), if (c.next case final n?) (c, n)], (Cellar.door, Cellar.bottom), (Cellar.hurry, Cellar.blink)]) {
        final read = <(bool, double)>[], heights = <double>[], from0 = s.time;
        var open = 0.0;
        final t = await time(show.descends(from, to, card: (on) => read.add((on, s.time - from0))), () {
          open = max(open, s.well);
          if (s.well > .99) heights.add(s.wellAt);
        });
        expect(t, lessThanOrEqualTo(5), reason: '$from to $to');
        expect(open, 1);
        expect((heights.first, heights.last), (from.index, to.index), reason: '$from to $to');
        expect([for (final (on, _) in read) on], [true, false]);
        expect(read[1].$2 - read[0].$2, greaterThan(2.95), reason: 'time to read what the step asks');
        expect(t - (read[1].$2), greaterThan(.33), reason: 'the paper is gone, and the table bare for a moment, before there are marks on it');
        expect((s.well, s.wellFire, s.wellGlow), (0, 0, 0));
        await run(1.2);
        expect(s.fill, closeTo(1, .001));
        expect(s.gun.pos.dx, closeTo(500, .5));
      }
    });

    test('the flame never goes back up on its way down, and every step it leaves keeps an ember', () async {
      var last = 1.0;
      await time(show.descends(Cellar.blink, Cellar.mute), () {
        expect(s.wellAt, greaterThanOrEqualTo(last));
        last = s.wellAt;
        if (s.well < 1) return;
        for (var i = 0; i < 8; i++) {
          // It bends when the cellar breathes, and does not go out.
          expect(s.wellFlames[i], i < s.wellAt.floor() ? inInclusiveRange(.149, .3) : (i > s.wellAt ? 0 : lessThanOrEqualTo(.3)));
        }
      });
    });

    test('its light goes down with it, and the leather keeps it in', () {
      s
        ..well = 1
        ..wellFire = 1;
      final up = [
        for (var i = 0; i < 8; i++) (s..wellAt = i + 0.0).wellGlow,
      ];
      for (var i = 1; i < 8; i++) {
        expect(up[i], lessThan(up[i - 1]));
      }
      s.wellAt = 2.5;
      expect([s.wellLight(1), s.wellLight(2), s.wellLight(3)], [0, .5, .5]);
      expect((s..well = 0).wellGlow, 0);
    });
  });

  test('the day gives the edge of the table back what the night took, and no more', () {
    s.lamp = .1;
    final night = s.edgeLight(0), day = (s..daylight = 1).edgeLight(0);
    expect(day, greaterThan(night));
    expect(day, lessThan(1));
    s
      ..daylight = 1
      ..black = 1;
    expect(s.edgeLight(0), closeTo(.16, .001), reason: 'nobody sees through a black screen');
  });

  test('the table shows itself until both hold, and candles are lit in the dark', () async {
    s
      ..lamp = .02
      ..fill = .5;
    show.waitsForThumbs();
    await run(1.2);
    final waiting = s.lamp;
    expect(waiting, greaterThan(1));
    final lit = show.lightCandles(3);
    await run(.45);
    expect(s.lamp, closeTo(.2, .01));
    await time(lit);
    expect(s.fill, closeTo(1, .001));
    // Somebody lets go: a moment in the dark, and there it is again.
    show.blowAll();
    await run(.4);
    expect(s.lamp, lessThan(.05));
    await run(1.5);
    expect(s.lamp, waiting);
  });

  group('broken glass', () {
    List<Crack> glass() => s.decals.whereType<Crack>().toList();

    test('steps back once it has been seen, and further when more of it breaks', () async {
      s.impact(0, heavy: false);
      await run(.9);
      expect(glass().single.alpha, 1);
      await run(2);
      final settled = glass().single.alpha;
      expect(settled, closeTo(.45, .001));
      s.impact(0, heavy: false);
      await run(.5);
      expect(glass().first.alpha, lessThan(settled));
      expect(glass().last.alpha, 1);
    });

    test('goes with the winner, even when it is still new', () async {
      s
        ..setCandles(2)
        ..impact(0, heavy: false);
      await run(1.4);
      await time(show.sweep(0));
      await run(2);
      expect(glass().single.alpha, 0);
    });

    test('what a vest takes leaves its middle to be seen', () {
      for (final side in const [0, 1]) {
        s.decals.clear();
        final at = Offset(500, side == 0 ? 1896 : 326);
        s.impact(side, heavy: true, vest: at);
        for (final d in s.decals) {
          expect((d.pos.dx - at.dx).abs(), greaterThan(140), reason: d.sprite);
        }
        expect([for (final d in s.decals) d.sprite].where((n) => n.startsWith('decal_blood')), isEmpty);
      }
    });
  });

  test('a vest stands guard before the candles, whole, for as long as the barrel looks at who wears it', () async {
    for (final side in const [0, 1]) {
      final at = vestPos(side), vest = s.vests[side] = PropActor('vest_up', vestSize, at);
      show.vestGuards(side);
      await run(1);
      expect((vest.pos, vest.scale), (vestGuard(side), vestGuardScale));
      // The finger leaves, and comes back before it got home. Then it leaves for good.
      show.vestGuards(null);
      await run(.1);
      show.vestGuards(side);
      await run(.1);
      show.vestGuards(null);
      await run(1);
      expect((vest.pos, vest.scale), (at, 1));
      expect(vest.lift, closeTo(0, 1e-9));
      s.vests[side] = null;
    }
  });

  test('a vest that nobody shot at goes away with the rest of the table', () async {
    s.props.add(s.vests[1] = PropActor('vest_up', vestSize, vestPos(1)));
    await time(show.sweep(1));
    expect(s.vests, [null, null], reason: 'the barrel would find it there, and make it ring');
    expect(s.props, isEmpty);
  });

  group('the house hears', () {
    Future<void> sit(int lit) async {
      await time(show.houseSits(8));
      for (final c in s.cups.skip(lit)) {
        c
          ..lit = false
          ..power = 0;
      }
    }

    test('a flame counts at once, and burns once it has got there', () async {
      for (final lit in const [1, 4, 7]) {
        await sit(lit);
        final over = show.houseHears(1);
        expect(s.cups.where((c) => c.lit), hasLength(lit + 1));
        final c = s.cups[lit];
        var most = 0.0;
        await run(.5, () => most = max(most, c.power));
        expect(most, 0);
        await time(over, () => most = max(most, c.power));
        await run(1.2, () => most = max(most, c.power));
        expect(c.power, closeTo(1, .001));
        expect(most, closeTo(1, .001), reason: 'it never flares up: that is how the other one comes');
        expect(s.cups, hasLength(8));
      }
    });

    test('shot at before it got there, it stays out', () async {
      await sit(1);
      show.houseHears(1).ignore();
      await run(.2);
      s.cups[1].lit = false;
      await run(3);
      expect(s.cups[1].power, 0);
    });

    test('with no cup left for it the row only nods', () async {
      await sit(8);
      var low = 1.0;
      await time(show.houseHears(0), () => low = min(low, s.cups.first.power));
      await run(1);
      expect(low, lessThan(.7));
      expect([for (final c in s.cups) c.power], everyElement(closeTo(1, .001)));
    });
  });
}
