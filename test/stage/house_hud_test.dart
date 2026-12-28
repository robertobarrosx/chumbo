import 'dart:math';
import 'dart:typed_data';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/front_panel.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/pair_result.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// The question of the house as each person has it on the glass.
void main() {
  /// Sits down and plays by hand until the house asks for the first time.
  Future<Night> asked(WidgetTester tester, {bool learnt = false, bool voice = false}) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final n = Night(tester, learnt: learnt, voice: voice);
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(n.d)));
    n.d.play(first: 0);
    await n.until(() => n.d.open && n.d.phase == Phase.turn);
    n.d.padDown(n.d.asked, 0);
    await n.until(() => n.d.front != null);
    return n;
  }

  testWidgets('until the third beat, no side shows what the other person does', (tester) async {
    /// What the far side and the near one look like, frame by frame, while
    /// person 0 does [what] at each moment of the question.
    Future<List<(Uint8List, Uint8List)>> watch(void Function(Director d, StepIn f) what) async {
      final n = await asked(tester), f = n.d.front!, frames = <(Uint8List, Uint8List)>[];
      n.d
        ..eyeDown(0)
        ..eyeDown(1);
      await n.until(() => f.state == StepState.asking);
      while (true) {
        await n.frame(() => what(n.d, f));
        if (f.state == StepState.shut) break;
        final shot = await pixels(tester), half = shot.width * (shot.height ~/ 2) * 4;
        frames.add((Uint8List.sublistView(shot.rgba, 0, half), Uint8List.sublistView(shot.rgba, half)));
      }
      await n.leave();
      return frames;
    }

    final still = await watch((d, f) {});
    final strays = await watch((d, f) => f.elapsed > 1 && f.elapsed < f.call - 1 ? d.eyeUp(0) : d.eyeDown(0));
    final goes = await watch((d, f) => f.elapsed >= f.call - .2 ? d.eyeUp(0) : null);
    expect(still.length, greaterThan(40));
    for (final other in [strays, goes]) {
      expect(other, hasLength(still.length));
      for (final (i, frame) in still.indexed) {
        expect(listEquals(other[i].$1, frame.$1), true, reason: 'the far side changed in frame $i of ${still.length}');
      }
    }
    // Their own side does tell them.
    expect([for (final (i, frame) in still.indexed) if (!listEquals(strays[i].$2, frame.$2)) i], hasLength(greaterThan(10)));
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('each side says who it is about, who has to come back, and who went', (tester) async {
    final n = await asked(tester), d = n.d, f = d.front!;
    String? said(int side) => tester.widgetList<PeekPad>(find.byType(PeekPad)).where((w) => w.whose == d.names[1 - d.personAt(side)]).single.hint;
    // Whose shell that is comes first, before anybody has touched anything.
    await n.frame();
    expect([said(0), said(1)], [Rotulo.esteEhDe('Cinza'), Rotulo.esteEhDe('Brasa')]);

    d.eyeDown(0);
    await n.frame();
    expect([said(0), said(1)], [Rotulo.esteEhDe('Cinza'), Rotulo.esteEhDe('Brasa')]);
    // Each of them may see the shell of the other one, and only that.
    Shell stands(int p) => n.stage.shells.whereType<StandingShell>().singleWhere((e) => e.pos == StandingShell.place(d.sideOf(p))).kind;
    expect([d.knownBy(0).single.$2, d.knownBy(1).single.$2], [stands(1), stands(0)]);

    d.eyeDown(1);
    await n.until(() => f.beats == 1);
    d.eyeUp(0);
    await n.frame();
    expect([said(0), said(1)], [Rotulo.volte, Rotulo.esteEhDe('Brasa')]);
    expect(find.byType(FrontPlate), findsNothing);
    expect(tester.widgetList<BeatMarks>(find.byType(BeatMarks)).map((w) => w.beat), [1, 1]);

    d.eyeDown(0);
    await n.until(() => f.elapsed >= f.call - .1);
    d.eyeUp(1);
    await n.until(() => d.stepped != null);
    await n.frame();
    expect(d.stepped, [true, false]);
    expect(find.byType(PeekPad), findsNothing);
    final plates = tester.widgetList<FrontPlate>(find.byType(FrontPlate)).toList();
    expect({for (final w in plates) w.text: w.inFront}, {Rotulo.entrou: true, Rotulo.ficou: false});
    await n.leave();
  });

  testWidgets('the lamps wait for what the house whispers, and come up once', (tester) async {
    for (final voice in const [true, false]) {
      final n = await asked(tester, learnt: true, voice: voice), d = n.d, f = d.front!;
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await n.until(() => f.state == StepState.asking);
      await n.frame();
      final seen = <(bool, bool)>[];
      while (f.state == StepState.asking) {
        final now = (d.whispers != null, find.byType(BeatMarks).evaluate().isNotEmpty);
        if (seen.isEmpty || seen.last != now) seen.add(now);
        await n.frame();
      }
      expect(seen, voice ? const [(false, false), (true, false), (false, true)] : const [(false, true)]);
      expect(d.murmuring, isFalse);
      await n.leave();
    }
  });

  testWidgets('who lets go too soon gets two other shells, once', (tester) async {
    final n = await asked(tester), d = n.d, f = d.front!;
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await n.until(() => f.beats == 1);
    d.eyeUp(0);
    await n.until(() => d.slip != null);
    await n.frame();
    expect(d.slip, Slip.again);
    final plates = tester.widgetList<FrontPlate>(find.byType(FrontPlate)).toList();
    expect(plates.map((w) => w.inFront), [null, null]);
    await n.until(() => d.front != null && d.front != f);
    expect(d.slip, null);
    await n.leave();
  });

  // ------------------------------------------------------------- the cellar

  /// Two people who know it all at their first turn on the step [depth], and nobody
  /// touching the table but the test.
  Future<Sim> down(WidgetTester tester, Cellar depth, {bool taps = false, bool learning = false}) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final s = Sim(GameMode.house, 3, depth: depth, setup: TableSetup(voiceOn: false, tapToArm: taps))..hands = false;
    s.d.hints.addAll([for (final d in Dica.values) d.name, if (!learning) 'modo:house']);
    await show(tester, SizedBox.fromSize(key: UniqueKey(), size: coreSize, child: Hud(s.d)));
    s.d.play(first: 0);
    await s.until(() => s.d.open && s.d.phase == Phase.turn);
    await tester.pump();
    return s;
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  /// Whoever has the turn shoots at the flames, and the house asks.
  Future<void> asks(WidgetTester tester, Sim s) async {
    final d = s.d;
    for (var i = 0; i < (d.setup.tapToArm ? 2 : 1); i++) {
      d.padDown(d.asked, 0);
      await s.run(.2);
    }
    await s.until(() => d.front != null, within: 20);
    await tester.pump();
  }

  /// What of [T] each person has in front of them.
  List<T> each<T extends Widget>(WidgetTester tester, Director d) => switch (tester.widgetList<T>(find.byType(T)).toList()) {
    final all => [for (final p in const [0, 1]) all[1 - d.sideOf(p)]],
  };
  List<String?> orders(WidgetTester tester, Director d) => [for (final w in each<SeatPlate>(tester, d)) w.prompt];

  testWidgets('every other question is about the shell of whoever looks, in another window and in other words', (tester) async {
    final s = await down(tester, Cellar.mirror), d = s.d;
    for (final mirrored in const [false, true]) {
      s.m.asked = mirrored ? 1 : 0;
      s.left(3, 3);
      await asks(tester, s);
      expect(s.m.mirrored, mirrored);
      Shell stands(int p) => s.stage.shells.whereType<StandingShell>().singleWhere((e) => e.pos == StandingShell.place(d.sideOf(p))).kind;
      for (final (p, w) in each<PeekPad>(tester, d).indexed) {
        expect((w.mirror, w.hint, w.whose), mirrored ? (true, Rotulo.esteEhSeu, Rotulo.esteEhSeu) : (false, Rotulo.esteEhDe(d.names[1 - p]), d.names[1 - p]));
        expect(w.known.single.$2, stands(mirrored ? p : 1 - p));
        expect(w.open, false);
      }
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front!.showing);
      await s.run(.1);
      await tester.pump();
      expect([for (final w in each<PeekPad>(tester, d)) w.open], [true, true]);

      // The windows shut with the first beat, and what is left is the question.
      await s.until(() => d.front!.beats == 1);
      await s.step();
      await tester.pump();
      expect([for (final w in each<PeekPad>(tester, d)) (w.open, w.hint)], [(false, Rotulo.quemEntra), (false, Rotulo.quemEntra)]);
      d.eyeUp(1);
      await tester.pump();
      expect([for (final w in each<PeekPad>(tester, d)) w.hint], [Rotulo.quemEntra, Rotulo.volte]);
      d.eyeDown(1);
      await s.until(() => d.phase == Phase.turn && d.open, within: 40);
      await tester.pump();
      expect(find.byType(PeekPad), findsNothing);
    }
    await leave(tester);
  });

  testWidgets('with taps in the place of holding, everything the house wants is asked for in taps', (tester) async {
    for (final taps in const [false, true]) {
      final s = await down(tester, Cellar.blink, taps: taps), d = s.d;
      void holds(int p) {
        d.eyeDown(p);
        if (taps) d.eyeUp(p);
      }

      await asks(tester, s);
      expect([for (final w in each<PeekPad>(tester, d)) w.taps], [taps, taps]);
      expect(orders(tester, d), List.filled(2, taps ? Rotulo.segureEcubraToque : Rotulo.segureEcubra));
      holds(0);
      await s.run(.1);
      await tester.pump();
      expect(orders(tester, d), [Rotulo.falta('Cinza'), taps ? Rotulo.segureEcubraToque : Rotulo.segureEcubra]);
      holds(1);
      await s.until(() => d.front?.state == StepState.asking);
      await tester.pump();
      expect(orders(tester, d), List.filled(2, taps ? Rotulo.fazEntrarToque : Rotulo.fazEntrar));
      await s.until(() => d.canTell, within: 40);
      await tester.pump();
      expect(each<MoonPads>(tester, d)[1 - d.asked].left, taps ? Choices.tellTap : Choices.tell);
      await leave(tester);
    }
  });

  testWidgets('while the paper teaches the question, the plates say nothing', (tester) async {
    final n = await asked(tester), d = n.d, f = d.front!;
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await n.until(() => f.state == StepState.asking);
    await n.frame();
    expect(d.caption?.rule, true);
    expect(orders(tester, d), [null, null]);
    await n.until(() => d.caption == null || f.beats == 3);
    await n.frame();
    expect(f.state, StepState.asking, reason: 'there is a bar for each thing to read, and the beats after that');
    expect(orders(tester, d), [Rotulo.fazEntrar, Rotulo.fazEntrar]);
    await n.leave();
  });

  testWidgets('whoever waits may own up, is told so, and both read what the house does about it', (tester) async {
    final s = await down(tester, Cellar.door, learning: true), d = s.d;
    expect(each<MoonPads>(tester, d)[1 - d.asked].left, isNull, reason: 'the house has not asked anything yet');
    expect(orders(tester, d)[1 - d.asked], isNot(Rotulo.fazAssumir));
    await asks(tester, s);
    d
      ..eyeDown(0)
      ..eyeDown(1);
    await s.until(() => d.canTell, within: 40);
    await tester.pump();
    final p = 1 - d.asked;
    expect((each<MoonPads>(tester, d)[p].left, each<MoonPads>(tester, d)[p].right), (Choices.tell, null));
    expect(orders(tester, d)[p], Rotulo.fazAssumir);
    expect(orders(tester, d)[1 - p], isNot(Rotulo.fazAssumir));

    // There is no room for one more flame: it goes on the slate.
    s.row(s.m.mode.flames);
    d.padDown(p, 0);
    await s.until(() => s.m.talked == 1, within: 2);
    await tester.pump();
    expect(orders(tester, d), [Rotulo.casaAnotou, Rotulo.casaAnotou]);
    expect(each<MoonPads>(tester, d)[p].left, isNull, reason: 'once is enough');
    await s.run(2.2);
    await tester.pump();
    expect(orders(tester, d), isNot(contains(Rotulo.casaAnotou)));
    await leave(tester);
  });

  testWidgets('the coin of the step opens the whole list, for whoever touches it, and never while the house asks', (tester) async {
    await down(tester, Cellar.door);
    expect(find.byType(StepSeal), findsNothing, reason: 'at the door there is nothing the table has not taught');
    final s = await down(tester, Cellar.hurry), d = s.d;
    final list = find.byType(StepNote);
    List<StepSeal> coins() => each<StepSeal>(tester, d);
    expect(coins().map((w) => w.step), [Cellar.hurry, Cellar.hurry]);
    for (final p in const [0, 1]) {
      coins()[p].onTap!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<StepNote>(list).depth, Cellar.hurry);
      expect(tester.getCenter(list).dy > tableCenter.dy, d.sideOf(p) == 0);
      expect(each<MoonPads>(tester, d)[p].shown, false, reason: 'nobody aims under a sheet of paper');
      expect(each<NarratorCaption>(tester, d).map((w) => w.text), [null, null]);
      coins()[p].onTap!();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(list, findsNothing);
    }

    coins()[1].onTap!();
    await asks(tester, s);
    await tester.pump(const Duration(milliseconds: 500));
    expect(list, findsNothing, reason: 'the windows are where it would lie');
    expect(coins().map((w) => w.onTap), [null, null]);
    await leave(tester);
  });

  testWidgets('on the way down each tray has the card of the step, and then the plates say what to do', (tester) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final s = Sim(GameMode.house, 3, depth: Cellar.mute)..hands = false, d = s.d;
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
    d.play(from: Cellar.mirror);
    await s.until(() => d.stepCard != null);
    await tester.pump();
    final cards = find.byType(StepCard);
    // Never wider than the table, not even on their way.
    for (var i = 0; i < 12; i++) {
      for (final e in cards.evaluate()) {
        final r = onScreen(e.renderObject! as RenderBox);
        expect((r.left >= 0, r.right <= 1000), (true, true), reason: '$r after ${i * 50} ms');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect([for (final w in tester.widgetList<StepCard>(cards)) w.step], [Cellar.mute, Cellar.mute]);
    final say = Cellar.mute.texto;
    expect(find.bySemanticsLabel('${Rotulo.degrau(Cellar.mute)}. ${say.nome}. ${say.regra} ${Rotulo.somaComAsDeCima(4)}.'), findsNWidgets(2));
    final [far, near] = [for (final e in cards.evaluate()) onScreen(e.renderObject! as RenderBox).center];
    expect((far + near - const Offset(1000, 2222)).distance, lessThan(1));
    expect(find.byType(StepSeal), findsNothing, reason: 'the coin is still on the card');
    expect(each<NarratorCaption>(tester, d).map((w) => w.text), [null, null]);

    await s.until(() => d.marks != null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(cards, findsNothing);
    expect(orders(tester, d), [Rotulo.fazMarca, Rotulo.fazMarca]);
    d.thumbDown(0, s.now);
    await tester.pump();
    expect(orders(tester, d), [Rotulo.falta('Cinza'), Rotulo.fazMarca]);
    await leave(tester);
  });

  testWidgets('the bill has what really happened at the table, candle by candle', (tester) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final ways = <String>{};
    for (final (seed, depth) in const [(1, Cellar.door), (4, Cellar.lean), (2, Cellar.bottom)]) {
      // Two people who misread each other a good deal, and one who begins by pointing a
      // live shell the wrong way: candles go out in every way there is.
      final s = Sim(GameMode.house, seed, depth: depth, folly: .3), d = s.d, lit = [...s.m.lives], gone = [0, 0];
      Future<void> until(bool Function() there) async {
        while (!there()) {
          await s.step();
          for (final p in const [0, 1]) {
            gone[p] += max(0, lit[p] - s.m.lives[p]);
            lit[p] = s.m.lives[p];
          }
        }
      }

      d.play(first: 0);
      await until(() => d.open && d.phase == Phase.turn);
      s
        ..hands = false
        ..load([Shell.live, Shell.live, Shell.blank]);
      d.padDown(d.asked, 1);
      await until(() => gone.contains(1));
      s.hands = true;
      await until(() => d.ending != null);
      // Nobody goes for the marks, which would fold the bill.
      s.hands = false;
      final b = d.ending!.house!, how = [for (final l in b.lost) (l.self, l.wrong, l.fated)];
      expect([for (final (self, wrong, fated) in how) self + wrong + fated], gone, reason: 'seed $seed, ${depth.name}');
      if (!b.won) expect(gone.reduce(max), greaterThanOrEqualTo(s.m.config.lives), reason: 'a pair loses when somebody has no candle left');
      ways.addAll([for (final (self, wrong, fated) in how) ...[if (self > 0) 'self', if (wrong > 0) 'wrong', if (fated > 0) 'fated']]);

      await show(tester, SizedBox.fromSize(key: UniqueKey(), size: coreSize, child: Hud(d)));
      for (var i = 0; i < 50; i++) {
        for (var k = 0; k < 3; k++) {
          await s.step();
        }
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (final (p, sheet) in each<PairResult>(tester, d).indexed) {
        final (mine, theirs) = (how[p], how[1 - p]);
        final words = [for (final e in find.descendant(of: find.byWidget(sheet), matching: find.byType(WorkedText)).evaluate()) (e.widget as WorkedText).text];
        expect(words, containsAllInOrder([
          d.names[p], d.names[1 - p],
          for (final (what, a, b) in [(Rotulo.perdidaEmSi, mine.$1, theirs.$1), (Rotulo.perdidaNoErro, mine.$2, theirs.$2), (Rotulo.perdidaNoAcerto, mine.$3, theirs.$3)])
            if (a + b > 0) ...['$a', what, '$b'],
        ]), reason: 'seed $seed, as person $p reads it');
      }
      await leave(tester);
    }
    expect(ways, {'self', 'wrong', 'fated'});
  }, timeout: const Timeout(Duration(minutes: 3)));
}

bool listEquals(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A match in the house, always the same, with nobody at the table but the test.
class Night {
  final WidgetTester tester;
  final Stage stage = Stage(GameAssets(), rng: Random(5));
  late final Director d;
  Duration now = const Duration(seconds: 50);
  Night(this.tester, {bool learnt = false, bool voice = false}) {
    final audio = GameAudio(), hap = Haptics();
    d = Director(
      stage: stage,
      show: Choreography(stage, audio, hap),
      audio: audio,
      hap: hap,
      match: Match(GameMode.house, rng: Random(5)),
      names: const ['Brasa', 'Cinza'],
      rng: Random(5),
      // The first question there is on a phone is slower, and has no whispers.
      hints: {if (learnt) Dica.casa.name},
      // What the house whispers is never the same twice.
      setup: TableSetup(voiceOn: voice),
    )..now = () => now;
  }

  Future<void> step() async {
    now += const Duration(microseconds: 33333);
    stage.tick(1 / 30);
    d.tick(1 / 30);
    for (var i = 0; i < 4; i++) {
      await Future<void>.value();
    }
  }

  Future<void> until(bool Function() there) async {
    for (var i = 0; !there(); i++) {
      if (i > 1200) fail('stuck in ${d.phase}, ${d.front?.state}');
      await step();
      if (i % 3 == 2) await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A tenth of a second, with something for somebody to do at each step.
  Future<void> frame([void Function()? then]) async {
    for (var i = 0; i < 3; i++) {
      await step();
      then?.call();
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> leave() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }
}
