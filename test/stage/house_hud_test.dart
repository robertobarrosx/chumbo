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
import 'package:chumbo/ui/hud/front_panel.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';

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
    await n.frame();
    expect([said(0), said(1)], [Rotulo.quemEntra, Rotulo.quemEntra]);

    d.eyeDown(0);
    await n.frame();
    expect([said(0), said(1)], [Rotulo.esteEhDe('Cinza'), Rotulo.quemEntra]);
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
