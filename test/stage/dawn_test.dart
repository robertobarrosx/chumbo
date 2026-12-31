import 'dart:async';
import 'dart:math';
import 'dart:ui' show Canvas, Color, PictureRecorder, Size;

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/cellar.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/backdrop.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/in_the_sun.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/mood.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/stage/stage_painter.dart';
import 'package:chumbo/stage/sun_cord.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary, ShaderMaskLayer;
import 'package:flutter/widgets.dart' show ColoredBox, Directionality, FittedBox, GlobalKey, Positioned, RepaintBoundary, SizedBox, Stack, TextDirection, Transform;
import 'package:flutter_soloud/flutter_soloud.dart' show SoundHandle;
import 'package:flutter_test/flutter_test.dart';

/// Nobody waits for a picture here, and who holds them is counted.
class _Drawn extends GameAssets {
  final stairs = <Object>{}, mornings = <Object>{};
  @override
  Future<void> holdWell(Object who) async => stairs.add(who);
  @override
  void dropWell(Object who) => stairs.remove(who);
  @override
  Future<void> holdDay(Object who) async => mornings.add(who);
  @override
  void dropDay(Object who) => mornings.remove(who);
}

class _Ears extends GameAudio {
  late Stage stage;
  final heard = <(String, double)>[], beds = <String, double>{};
  double from = 0;
  bool stilled = false, hushed = false;
  @override
  SoundHandle? play(String name, {double vol = 1, double pan = 0, double rate = 1, double jitter = .03, double skip = 0}) {
    heard.add((name, stage.time - from));
    return null;
  }

  @override
  void bed(String name, double level, {double t = .2}) => beds[name] = level;
  @override
  void still(bool on, {double? within}) => stilled = on;
  @override
  void hush(bool on) => hushed = on;
}

/// The night ends (`docs/FOLHINHA.md`, section 2), and the way back from the one question
/// on the house (section 1): how long they take, what burns when, and what is left behind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Stage s;
  late _Drawn a;
  late _Ears ears;
  late Choreography show;
  setUp(() {
    a = _Drawn();
    s = Stage(a, rng: Random(3))
      ..mood = Mood.house
      ..setCandles(2);
    ears = _Ears()..stage = s;
    show = Choreography(s, ears, Haptics());
    for (final c in s.candles.expand((side) => side)) {
      c.power = 1;
    }
    for (var i = 0; i < 4; i++) {
      s.cups.add(CupActor(cupPos(i), .1)..lit = i == 0);
    }
  });

  /// The two hands on the cord, for as long as it lies there: how far each of them has pulled
  /// after so many seconds. Without them there is nobody.
  SunCord? cord;
  double Function(int p, double t)? hands;
  double? opened;
  setUp(() {
    cord = null;
    opened = null;
    hands = (p, t) => (t - .3) / .5;
  });

  Future<void> tick([double dt = 1 / 60]) async {
    s.tick(dt);
    if (cord case final c? when !s.paused) {
      for (final p in const [0, 1]) {
        if (hands?.call(p, c.t) case final far? when far > 0) {
          if (!c.held(p)) c.down(p, p, bigMark);
          c.move(p, bigMark + Offset(0, SunCord.travel * far));
        }
      }
      c.tick(dt);
      show.cordPulled(c, c.pulled, dt);
    }
    for (var i = 0; i < 6; i++) {
      await Future<void>.value();
    }
  }

  /// The whole of it, as `House.daybreak` has it.
  Future<void> daybreak() async {
    final open = Completer<void>(), c = SunCord(falling: SunCord.falls);
    c
      ..onSlat = show.slatTurns
      ..onTaut = show.cordTaken
      ..onOpen = open.complete;
    await show.dawnBreaks(() => cord = c);
    await open.future;
    cord = null;
    opened = s.time;
    await show.dayComes();
  }

  /// Everything that gives any light, as the painter would add it up.
  double light() => s.lamp + s.fill + s.wellGlow + s.spotPower + s.white + s.dawn + s.candles.expand((side) => side).fold(0.0, (v, c) => v + c.power);

  /// Plays the scene to the end, and tells how long it took. [each] gets the seconds since
  /// it began.
  Future<double> plays(Future<void> Function() scene, [Future<void> Function(double t)? each, double dt = 1 / 60]) async {
    var over = false;
    final from = ears.from = s.time;
    scene().then((_) => over = true);
    while (!over) {
      await tick(dt);
      await each?.call(s.time - from);
      if (s.time - from > 20) fail('it never ends');
    }
    return s.time - from;
  }

  group('the night ends', () {
    test('in six seconds and a half it is up to them, and every time of the score is kept, at any pace', () async {
      for (final dt in const [1 / 60, 1 / 30, 1 / 120]) {
        ears.heard.clear();
        s.wellAt = 0;
        final landed = <double>[];
        double? open, shut, over, dark;
        final took = await plays(show.dawnBreaks, (t) async {
          if (t > .6 && t < .99) dark = max(dark ?? 0, light());
          if (s.well > .01) open ??= t;
          for (var i = 7 - landed.length; i >= 0 && s.wellFlames[i] > 0; i--) {
            landed.add(t);
          }
          if (landed.length == 8 && s.well <= 0) shut ??= t;
          if (t > 5 && s.lamp > .9) over ??= t;
        }, dt);
        expect(took, closeTo(DawnScenes.falls + SunCord.falls, dt * 1.6));
        expect(dark, lessThan(.01), reason: 'tudo escuro');
        expect(open, closeTo(DawnScenes.opens, dt * 4));
        for (final (i, t) in DawnScenes.notes.indexed) {
          expect(landed[i], closeTo(t, dt * 2.6), reason: 'note ${i + 1}');
        }
        expect(over, inInclusiveRange(DawnScenes.bursts, DawnScenes.bursts + .15));
        expect(shut, inInclusiveRange(5.7, DawnScenes.snaps), reason: 'the leather is shut before the lamp goes');
        double at(String name) => ears.heard.singleWhere((e) => e.$1 == name).$2;
        for (final (name, t) in const [('dawn_hush', 0.0), ('well_open', 1.0), ('dawn_climb', 1.6), ('dawn_burst', 5.4), ('cord_falls', 6.1)]) {
          expect(at(name), closeTo(t, dt * 1.6), reason: name);
        }
        s.clearTable();
        for (final c in s.candles.expand((side) => side)) {
          c.power = 1;
        }
      }
    });

    test('one light at a time: the blue, none, the golden one, the lamp, and then the sun', () async {
      final sky = <double>[], stripes = <double>[], suns = <double>[], birds = <double>[];
      var drawn = false;
      final from = s.time;
      await plays(daybreak, (t) async {
        if (t > .5) expect(s.cups.where((c) => !c.bare), isEmpty, reason: 'the house has left, $t');
        if (t > 1 && t < 5.3) expect((s.gold, s.lamp, s.dawn < .01), (1, 0, true), reason: '$t');
        if (t > 1.1 && t < 5.9) expect(ears.beds['dawn_bed'] ?? 0, 0);
        if (t > 6.1) expect(s.lamp, lessThan(.03), reason: 'the cord of the lamp has snapped, $t');
        if (t > 5.6) expect((s.litCount(0), s.litCount(1)), (2, 2), reason: 'everybody has their candles, $t');
        if (opened == null) expect(s.mood, Mood.house, reason: 'its colours are the sun\'s to give, $t');
        // It is drawn once in the dark, where nobody can see that it is.
        if (t < DawnScenes.gaps) expect([s.sunlight, s.sunAt(const Offset(900, 1900)), s.dawn], [0, 0, lessThanOrEqualTo(Stage.unseen)], reason: '$t');
        if (t < DawnScenes.opens) drawn |= s.dawn > 0;
        if (s.bird > 0) birds.add(t);
        if (t > DawnScenes.gaps + .05) {
          sky.add(s.dawn);
          stripes.add(s.slats);
          suns.add(s.sun);
        }
      });
      expect(drawn, true, reason: 'or it is drawn for the first time as the sun comes in, and that costs a frame');
      for (final way in [sky, stripes, suns]) {
        for (var i = 1; i < way.length; i++) {
          expect(way[i], greaterThanOrEqualTo(way[i - 1]));
        }
      }
      expect((s.dawn, s.slats, s.mood, s.bird), (1, 1, Mood.classic, 0));
      expect(birds.first, greaterThan(opened! - from + DawnScenes.passes), reason: 'it needs the stripes to be seen in');
      expect(birds.last, lessThan(opened! - from + DawnScenes.passes + .9));
      expect(suns.last - suns.first, inInclusiveRange(.8, 2.5), reason: 'the stripes climb, and take their time');
      expect(ears.beds['dawn_bed'], greaterThan(0));
      expect(ears.stilled, true, reason: 'the bill lets the music back in, not the scene');
      expect(s.shells.where((e) => e.spent && e.tumble == null).length, greaterThan(3), reason: 'something for the sun to find');
      expect((s.gun.pos - const Offset(500, 1111)).distance, lessThan(90), reason: 'the gun is back in the middle, lying');
      expect(s.gun.lift, closeTo(0, .01));
      expect(s.gun.aim, 0);
      expect(a.stairs, isEmpty);
      expect(a.mornings, {s}, reason: 'the stairs are let go, and the morning is not');
    });

    test('for a moment there is nothing but light, and it leaves the edges before the middle', () async {
      final over = <double>[], edge = <double>[];
      await plays(show.dawnBreaks, (t) async {
        if (t < DawnScenes.bursts - .02) expect((s.burnt, s.white), (0, 0), reason: '$t');
        if (t < DawnScenes.bursts || t > DawnScenes.snaps) return;
        if (s.burnt > 0) over.add(t);
        // `overlay.frag`, on the plate of a name.
        if (s.white - s.heart * .97 > .02) edge.add(t);
      });
      expect(over.first, closeTo(DawnScenes.bursts, .03), reason: 'the plates are gone in the same frame, and not dark in front of it');
      expect(over.length, greaterThan(edge.length), reason: 'they come back into what is there to be seen');
      expect(over.last - over.first, inInclusiveRange(.15, .35));
      expect((s.white, s.heart, s.burnt), (0, 0, 0), reason: 'the next shot is a shot');

      // For whoever has turned the flashes off none of it happens.
      s
        ..clearTable()
        ..calmFlashes = true;
      await plays(show.dawnBreaks, (t) async => expect((s.white, s.heart, s.burnt), (0, 0, 0), reason: '$t'));
    });

    test('they let it in: the stripes go with whoever pulls less, one slat at a time, and nobody is kept waiting for ever', () async {
      // One of them is there at once, and the other one takes a while.
      hands = (p, t) => p == 0 ? t * 2 : (t - 2) / 2;
      var alone = 0.0;
      final slats = <double>[], light = <double>[];
      var took = await plays(daybreak, (t) async {
        final c = cord;
        if (c == null || !c.lies) return;
        if (c.pulled[0] == 1 && c.pulled[1] == 0) alone = max(alone, s.slats);
        if (c.pulled[1] > 0) {
          slats.add(s.slats);
          light.add(s.dawn);
        }
        for (final side in const [0, 1]) {
          expect(seat(side, s.rope!.ends[side]).dy, inInclusiveRange(cordEnd.dy - 1, cordEnd.dy + SunCord.travel + 1));
        }
      });
      expect(alone, lessThan(DawnScenes.ajar + .05), reason: 'it shivers, and that is all one of them can do');
      expect(slats.last, greaterThan(.95));
      expect(light.last, greaterThan(.95));
      expect(ears.heard.where((e) => e.$1 == 'slat').length, SunCord.slats);
      expect(ears.heard.where((e) => e.$1 == 'blind_up').length, 1);
      expect(took, closeTo(DawnScenes.falls + SunCord.falls + 4 + DawnScenes.day, .25));
      for (var i = 0; i < 60; i++) {
        await tick();
      }
      expect(s.rope, null, reason: 'nobody needs it any more');

      // Nobody is there: what they see is no less than that.
      s
        ..clearTable()
        ..setCandles(2);
      hands = null;
      took = await plays(daybreak);
      expect(took, closeTo(DawnScenes.falls + SunCord.falls + SunCord.alone + 1 / SunCord.fastest + DawnScenes.day, .1));
      expect((s.dawn, s.slats, s.mood), (1, 1, Mood.classic));
    });

    test('then the candles turn to smoke, one by one, and the sun goes on without anybody', () async {
      await plays(daybreak);
      expect(s.litCount(0) + s.litCount(1), 4);
      final sun = s.sun, left = <int>[];
      for (var t = 0.0; t < 2; t += 1 / 60) {
        await tick();
        final n = s.candles.expand((side) => side).where((c) => c.power > .5).length;
        if (left.lastOrNull != n) left.add(n);
      }
      expect(left, [4, 3, 2, 1, 0]);
      expect(s.candles.expand((side) => side).every((c) => c.smoke > 0), true);
      await tick();
      expect(s.sun, greaterThan(sun));
      for (var t = 0.0; t < 900; t += 1) {
        s.tick(.05);
      }
      expect(s.sun, lessThanOrEqualTo(Stage.noon));
    });

    test('a pause holds all of it, light and leather, and it goes on from there', () async {
      var held = false;
      double? before;
      final took = await plays(show.dawnBreaks, (t) async {
        if (held || t < 3) return;
        held = true;
        List<double> state() => [s.time, s.well, s.wellAt, s.wellFire, ...s.wellFlames, s.fill, s.zoom];
        final was = state();
        s.paused = true;
        for (var i = 0; i < 600; i++) {
          await tick();
        }
        expect(state(), was);
        before = ears.heard.length.toDouble();
        s.paused = false;
      });
      expect(took, closeTo(DawnScenes.falls + SunCord.falls, .03), reason: 'on the clock of the stage nothing has happened');
      expect(before, 3);
      expect([for (final (name, _) in ears.heard) name], containsAllInOrder(['dawn_hush', 'well_open', 'dawn_climb', 'dawn_burst']));
    });

    test('whoever gets up in the middle leaves nothing burning', () async {
      for (final when in const [.3, 1.4, 3.0, 5.3, 5.5, 6.3, 6.5, 7.2, 7.8]) {
        daybreak().ignore();
        final from = s.time;
        while (s.time - from < when) {
          await tick();
        }
        cord = null;
        s.clearTable();
        expect((s.dawn, s.slats, s.bird, s.gold, s.well, s.wellFire, s.wellGlow, s.sun, s.rope), (0, 0, 0, 0, 0, 0, 0, Stage.sunrise, null), reason: 'at $when');
        expect(s.particles.where((p) => p.kind == Speck.mote && p.z > 0), isEmpty, reason: 'the dust of the sun goes with it');
        expect(a.mornings, isEmpty);
        // The next one has a table of its own.
        s.dispose();
        expect(a.stairs, isEmpty, reason: 'at $when');
        s = Stage(a, rng: Random(3))
          ..mood = Mood.house
          ..setCandles(2);
        ears.stage = s;
        show = Choreography(s, ears, Haptics());
      }
    });

    test('whoever asks for another match shuts the blind first, and it is night', () async {
      await plays(daybreak);
      for (var i = 0; i < 200; i++) {
        await tick();
      }
      expect((s.dawn, s.slats), (1, 1));
      final open = <double>[];
      final took = await plays(show.resetTable, (t) async {
        open.add(s.slats);
        if (s.black > 0 && s.dawn > 0) expect(s.slats, lessThan(.05), reason: 'the stripes are gone before anything else');
      });
      expect(took, closeTo(.85, .06));
      expect(open, [...open]..sort((a, b) => b.compareTo(a)));
      expect((s.dawn, s.slats, s.gold, a.mornings.length), (0, 0, 0, 0));
    });

    test('without any of its pictures the room still gets light, and nobody hears of a sound that is not there', () async {
      final bare = Stage(GameAssets()), quiet = GameAudio();
      expect(bare.assets.hasDay, false);
      expect(quiet.play('dawn_nothing', jitter: 0), null);
      quiet
        ..bed('dawn_nothing', .8)
        ..bed('dawn_nothing', 0);
      final night = (bare..lamp = .02).edgeLight(0);
      expect((bare..dawn = 1).edgeLight(0), greaterThan(night));
      expect(bare.edgeLight(0), closeTo(1, .001));
      bare.dispose();
    });

    test('the sun gets through an open blind and not through a shut one, and lies about half over the table', () {
      double share(double slats, double high) {
        s
          ..dawn = 1
          ..slats = slats
          ..sun = high;
        var all = 0.0, n = 0;
        for (var x = 0.0; x <= 1000; x += 9) {
          for (var y = 0.0; y <= 2222; y += 9) {
            all += s.sunAt(Offset(x, y));
            n++;
          }
        }
        return all / n;
      }

      expect(share(0, Stage.sunrise), lessThan(.01));
      expect(share(.3, Stage.sunrise), inInclusiveRange(.03, .3));
      expect(share(1, Stage.sunrise), inInclusiveRange(.4, .6));
      expect(share(1, Stage.noon), inInclusiveRange(.25, share(1, Stage.sunrise)), reason: 'the higher it is, the more of it the slats take');
      expect((s..dawn = 0).sunAt(tableCenter), 0);
    });
  });

  testWidgets('nothing lies over the papers at night, nor in a morning that has no pictures', (tester) async {
    await tester.pumpWidget(InTheSun(s, 1, child: const SizedBox(width: 1000, height: 2222)));
    for (final day in [0.0, 1.0, 0.0]) {
      s
        ..dawn = day
        ..tick(1 / 60);
      await tester.pump();
      expect(tester.layers.whereType<ShaderMaskLayer>(), isEmpty);
    }
  });

  testWidgets('drawn beforehand, the morning is as dark as the night around it', (tester) async {
    final real = (await tester.runAsync(GameAssets.load))!, s = Stage(real)
      ..mood = Mood.house
      ..lamp = 0
      ..fill = 0
      ..setCandles(2);
    addTearDown(s.dispose);
    await tester.runAsync(() => real.holdDay(s));
    if (!real.hasDay) return markTestSkipped('these assets were built before the morning was');
    Future<List<int>> looks() async => (await tester.runAsync(() async {
      final it = PictureRecorder();
      StagePainter(s).paint(Canvas(it), const Size(200, 444.4));
      final image = await it.endRecording().toImage(200, 444), rgba = (await image.toByteData())!;
      return [for (var i = 0; i < 200 * 444; i++) max(rgba.getUint8(i * 4), max(rgba.getUint8(i * 4 + 1), rgba.getUint8(i * 4 + 2)))];
    }))!;
    final night = await looks();
    s.dawn = Stage.unseen;
    final unseen = await looks();
    s
      ..dawn = .001
      ..slats = .05;
    final first = await looks();
    var most = 0;
    for (final (i, v) in unseen.indexed) {
      most = max(most, v - night[i]);
    }
    expect(most, lessThan(6), reason: 'a flash of sun in the dark, seconds before there is any');
    expect(first.reduce(max) - night.reduce(max), greaterThan(60), reason: 'the first light through the gaps is to be seen');
  });

  testWidgets('the sun on the papers is that of the wood under them, on both sides at once, and in its shade they stay as they were painted', (tester) async {
    const paper = Color(0xFFCFB07E);
    final real = (await tester.runAsync(GameAssets.load))!, s = Stage(real)
      ..dawn = 1
      ..slats = 1
      ..sun = 21;
    addTearDown(s.dispose);
    await tester.runAsync(() => real.holdDay(s));
    if (!real.hasDay) return markTestSkipped('these assets were built before the morning was');
    tester.view
      ..physicalSize = const Size(250, 555.5)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final all = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: all,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: FittedBox(
            child: SizedBox(
              width: 1000,
              height: 2222,
              child: Stack(
                children: [
                  // As the interface lays them: each side turned to whoever sits there.
                  for (final side in const [1, 0])
                    Positioned.fill(
                      child: Transform.rotate(
                        angle: seatAngle(side),
                        child: InTheSun(s, side, child: const Stack(children: [Positioned(left: 50, top: 1130, width: 900, height: 1000, child: ColoredBox(color: paper))])),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final shot = (await tester.runAsync(() async {
      final image = await (all.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      return (wide: image.width, rgba: (await image.toByteData())!);
    }))!;
    for (final side in const [0, 1]) {
      final sunny = <Color>[], shady = <Color>[];
      for (var y = 1150.0; y < 2110; y += 10) {
        for (var x = 70.0; x < 930; x += 10) {
          // Well inside a stripe: the slats are not as straight as [Stage.sunAt] takes them for.
          final p = seat(side, Offset(x, y)), sun = {for (final d in const [Offset.zero, Offset(16, 0), Offset(-16, 0), Offset(0, 16), Offset(0, -16)]) s.sunAt(p + d)};
          final at = ((p.dy ~/ 4) * shot.wide + p.dx ~/ 4) * 4;
          if (sun.length == 1 && sun.first % 1 == 0) (sun.first == 1 ? sunny : shady).add(Color.fromARGB(255, shot.rgba.getUint8(at), shot.rgba.getUint8(at + 1), shot.rgba.getUint8(at + 2)));
        }
      }
      double mean(List<Color> of, double Function(Color) what) => of.map(what).reduce((a, b) => a + b) / of.length;
      expect(min(sunny.length, shady.length), greaterThan(150));
      for (final what in [(Color c) => c.r, (Color c) => c.g, (Color c) => c.b]) {
        // Whatever can be read on it at night can be read there too.
        expect(mean(shady, what), closeTo(what(paper), .012), reason: 'side $side');
        expect(mean(sunny, what), inInclusiveRange(what(paper) * 1.05, .97), reason: 'side $side');
      }
    }

    // Somebody wants another match, and the table puts the day away after this frame has
    // begun: what lies over the papers is drawn once more, and it closed the whole game.
    int stripes() => tester.layers.whereType<ShaderMaskLayer>().length;
    expect(stripes(), 2);
    s
      ..tick(1 / 60)
      ..clearTable();
    expect(real.hasDay, false);
    tester.binding.scheduleFrame();
    await tester.pump();
    s.tick(1 / 60);
    await tester.pump();
    expect(stripes(), 0);
  });

  test('behind the menus the day comes in as the lights of the night go out', () {
    final half = BackdropMood.lerp(BackdropMood.menu, BackdropMood.morning, .5);
    expect((half.sun, half.lamp, half.near, half.far, half.dim), (.5, .5, .5, .5, 1));
    expect(BackdropMood.lerp(BackdropMood.menu, BackdropMood.reading, 1).sun, 0);
    expect(BackdropMood.morningReading.sun, lessThan(BackdropMood.morning.sun), reason: 'people read in front of it');
  });

  test('in the middle of a leaf the stairs are over in four seconds, and there is still time to read', () async {
    for (final to in Cellar.values.skip(1)) {
      final read = <double>[];
      final t = await plays(() => show.descends(Cellar.values[to.index - 1], to, brisk: true, card: (_) => read.add(s.time - ears.from)));
      expect(t, inInclusiveRange(3.5, 4), reason: '$to');
      expect(read[1] - read[0], closeTo(2.2, .05));
      expect(t - read[1], greaterThan(.33));
      expect((s.well, s.wellGlow), (0, 0));
    }
  });

  group('back from the blue table', () {
    setUp(() {
      s.setCandles(1);
      for (final c in s.candles.expand((side) => side)) {
        c.power = 1;
      }
      s
        ..lamp = 0
        ..fill = .25;
    });

    /// What the flow does with an answer, and the darkest each side gets once its table is back.
    Future<double> back(bool right, int candles, {int? dark}) => plays(() async {
      await show.treatOver(right);
      await show.treatLeaves(Mood.quick, candles, dark: dark);
    });

    test('right: from the ones that burn to the last, on both sides, and nobody in the dark', () async {
      for (var n = 1; n <= 6; n++) {
        s.setCandles(1);
        for (final c in s.candles.expand((side) => side)) {
          c.power = 1;
        }
        final apart = <int>{};
        var over = false;
        final from = ears.from = s.time;
        back(true, n).then((_) => over = true);
        while (!over) {
          await tick();
          if (s.mood == Mood.quick) {
            final (a, b) = (s.candles[0].where((c) => c.power > 0).length, s.candles[1].where((c) => c.power > 0).length);
            apart.add((a - b).abs());
            expect(max(a, b), greaterThan(0), reason: 'one of them never went out');
          }
        }
        expect(s.time - from, lessThanOrEqualTo(3), reason: '$n candles');
        expect(apart.every((d) => d <= 1), true, reason: 'side by side: $apart');
        for (var i = 0; i < 90; i++) {
          await tick();
        }
        expect((s.litCount(0), s.litCount(1)), (n, n));
        expect((s.mood, s.cups.length, s.dark[0], s.dark[1], s.cower), (Mood.quick, 0, 0, 0, 0));
        expect([s.lamp, s.fill], everyElement(closeTo(1, .01)));
      }
      show.afterglow(null);
      for (var i = 0; i < 90; i++) {
        await tick();
      }
      expect((s.dark[0], s.dark[1], s.lamp, s.fill), (0, 0, 1, 1), reason: 'the bill comes with both of them in the light');
    });

    test('wrong: the house keeps two candles, and it is as they had left it', () async {
      for (final loser in const [0, 1]) {
        s.setCandles(1);
        for (final c in s.candles.expand((side) => side)) {
          c.power = 1;
        }
        var blue = 0;
        final from = s.time;
        var over = false;
        back(false, 3, dark: loser).then((_) => over = true);
        while (!over) {
          await tick();
          blue = max(blue, s.cups.where((c) => c.bare && c.power > .5).length);
        }
        expect(s.time - from, lessThanOrEqualTo(3));
        expect(blue, 2);
        List<double> room() => [s.lamp, s.fill, s.dark[loser], s.dark[1 - loser]];
        for (var i = 0; i < 90; i++) {
          await tick();
        }
        expect((s.litCount(1 - loser), s.litCount(loser)), (3, 0));
        for (final (i, v) in const [.30, .5, .86, 0].indexed) {
          expect(room()[i], closeTo(v, .01), reason: 'as after `roundOver`');
        }
        show.afterglow(loser);
        for (var i = 0; i < 90; i++) {
          await tick();
        }
        for (final (i, v) in const [.8, .8, .58, 0].indexed) {
          expect(room()[i], closeTo(v, .01));
        }
      }
    });
  });
}
