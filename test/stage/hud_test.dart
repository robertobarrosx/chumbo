import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/quick_draw.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/wager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// The interface as the director drives it: pieces that stay must stay
/// themselves while others come and go around them.
void main() {
  Future<Director> sit(WidgetTester tester, GameMode mode) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final stage = Stage(GameAssets(), rng: Random(3)), audio = GameAudio(), hap = Haptics();
    final d = Director(stage: stage, show: Choreography(stage, audio, hap), audio: audio, hap: hap, match: Match(mode, rng: Random(3)), names: const ['Brasa', 'Cinza'], rng: Random(3));
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
    return d;
  }

  testWidgets('a tag on the tray does not make the caption start over', (tester) async {
    final d = await sit(tester, GameMode.bluff);
    d.set(() => d.caption = (text: 'Honestidade custa vela nesta casa.', to: 0, id: 1));
    await tester.pump(const Duration(milliseconds: 400));
    final strip = tester.state(find.byType(CaptionStrip));
    d.set(() {
      d.verdicts[0].add(true);
      d.count = (live: 1, total: 2);
    });
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(VerdictTag), findsOneWidget);
    expect(tester.state(find.byType(CaptionStrip)), same(strip));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 6));
  });

  testWidgets('the word stays turned to whoever hears it, and so does the question', (tester) async {
    final d = await sit(tester, GameMode.bluff);
    d.set(() {
      d.word = (shell: Shell.live, by: 0);
      d.question = (text: 'Quer contar antes?', to: 1);
    });
    await tester.pump(const Duration(milliseconds: 700));
    final plaque = tester.widget<WordPlaque>(find.byType(WordPlaque));
    expect(plaque.by, contains('Brasa'));
    // Turned to the far side: its left edge is on the right of the screen.
    expect(tester.getTopLeft(find.byType(WordPlaque)).dx, greaterThan(tester.getBottomRight(find.byType(WordPlaque)).dx));
    expect(tester.getCenter(find.byType(QuestionCard)).dy, lessThan(tableCenter.dy));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the pads keep their state when the peek disc and the seal appear', (tester) async {
    final d = await sit(tester, GameMode.classic);
    final pads = tester.stateList(find.byType(MoonPads)).toList();
    d.set(() {
      d.lawSeal = Law.values.first;
      d.count = (live: 1, total: 3);
    });
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.stateList(find.byType(MoonPads)).toList(), pads);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a bid in the middle and the words about it are both in full view', (tester) async {
    final d = await sit(tester, GameMode.wager);
    d.set(() {
      d.bidPlaque = (n: 2, by: 0);
      d.caption = (text: 'Quem promete tanto ou sabe muito ou bebeu.', to: null, id: 1);
    });
    await tester.pump(const Duration(seconds: 2));
    final plaque = tester.getRect(find.byType(BidPlaque)), strips = find.byType(CaptionStrip);
    expect(strips, findsNWidgets(2));
    for (final e in strips.evaluate()) {
      expect(tester.getRect(find.byWidget(e.widget)).overlaps(plaque), isFalse);
    }
  });

  testWidgets('paper on the tray stays there when its place on the leather is free again', (tester) async {
    final d = await sit(tester, GameMode.classic);
    d.set(() {
      d.count = (live: 1, total: 3);
      d.caption = (text: 'Contem à vontade. A ordem eu não conto.', to: 0, id: 1);
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final lies = tester.getCenter(find.byType(CaptionStrip));
    d.set(() => d.count = null);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.getCenter(find.byType(CaptionStrip)), lies);

    // Something else to say comes up where it belongs.
    d.set(() => d.caption = (text: 'Alguém tosse.', to: 0, id: 2));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.getCenter(find.byType(CaptionStrip)).dy, lessThan(lies.dy - 100));
  });

  /// The table with the real director behind it, and nobody touching it.
  Future<Sim> table(WidgetTester tester, GameMode mode, {int seed = 3, TableSetup setup = const TableSetup()}) async {
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    final s = Sim(mode, seed, setup: setup)..hands = false;
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(s.d)));
    return s;
  }

  testWidgets('no paper lies on the gun while it spins or points at somebody', (tester) async {
    var spins = 0, shots = 0;
    for (final (mode, seed) in const [(GameMode.classic, 5), (GameMode.chaos, 1), (GameMode.chaos, 2), (GameMode.chaos, 7), (GameMode.chaos, 11)]) {
      final s = await table(tester, mode, seed: seed), d = s.d..play(first: 0);
      s.hands = true;
      var up = 0.0;
      while (d.ending == null && s.t < 400) {
        await s.step();
        final away = s.m.spun != null || s.stage.gun.aim >= .3;
        if (!away) {
          up = 0;
          continue;
        }
        // It has the time of a push to get out of the way.
        if (up == 0) s.m.spun != null ? spins++ : shots++;
        up += dt;
        if (up < .1 || up > .1 + dt) continue;
        await tester.pump();
        for (final w in tester.widgetList<NarratorCaption>(find.byType(NarratorCaption))) {
          if (w.text != null) expect(w.distance, 680, reason: '"${w.text}" at ${s.t.toStringAsFixed(1)}s, seed $seed');
        }
      }
    }
    expect((spins > 3, shots > 20), (true, true), reason: '$spins spins, $shots shots');
  });

  testWidgets('through the draw each plate says what its person has to do', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play();
    List<String?> orders() => [
      for (final p in const [0, 1]) tester.widgetList<SeatPlate>(find.byType(SeatPlate)).firstWhere((w) => w.name == d.names[p]).prompt,
    ];
    await s.until(() => d.draw != null);
    await tester.pump();
    expect(orders(), [Rotulo.fazMarca, Rotulo.fazMarca]);
    d.thumbDown(0, s.now);
    await tester.pump();
    expect(orders(), [Rotulo.fazEsperarMarca, Rotulo.fazMarca]);
    d.thumbDown(1, s.now);
    await s.until(() => d.draw!.state == DrawState.steady);
    await tester.pump();
    expect(orders(), [Rotulo.fazSoltar, Rotulo.fazSoltar]);
    await s.until(() => d.draw!.state == DrawState.signal);
    // However long it takes them, the order stands.
    for (var i = 0; i < 4; i++) {
      await s.run(2);
      await tester.pump();
      expect(orders(), [Rotulo.fazSoltarJa, Rotulo.fazSoltarJa]);
    }
    d.thumbUp(1, s.now);
    d.thumbUp(0, s.now + const Duration(milliseconds: 90));
    await s.until(() => d.draw == null, within: 5);
    expect(d.drawWinner, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('whoever turns the gun on themself sees the muzzle and not the pads', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    await tester.pump();
    final me = d.asked;
    List<bool> bare() => [for (final w in tester.widgetList<MoonPads>(find.byType(MoonPads))) w.bare];
    expect(bare(), everyElement(isFalse));
    d.padDown(me, 1);
    await tester.pump();
    expect(bare().where((b) => b), hasLength(1));
    d.padUp(me);
    await tester.pump();
    expect(bare(), everyElement(isFalse));
    d.padDown(me, 0);
    await tester.pump();
    final own = tester.widgetList<MoonPads>(find.byType(MoonPads)).firstWhere((w) => w.holding != null);
    expect(own.bare, isFalse, reason: 'aiming at the other keeps the pad under the thumb');
    d.padUp(me);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('when the gun is the one that chooses, nobody is told to choose', (tester) async {
    final s = await table(tester, GameMode.chaos), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    String? order() => tester.widgetList<SeatPlate>(find.byType(SeatPlate)).firstWhere((w) => w.name == d.names[d.asked]).prompt;
    d.set(() {
      s.m.law = null;
      d.seats[d.asked].hint = null;
    });
    await tester.pump();
    expect(order(), isIn([Rotulo.fazAtirar, Rotulo.fazSoAtirar]));
    d.set(() => s.m.law = Law.garrafa);
    await tester.pump();
    expect(order(), isIn([Rotulo.fazGirar, Rotulo.fazSoGirar]));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a pause that has to wait says why, on both plates', (tester) async {
    final s = await table(tester, GameMode.quick), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.burning);
    d.nailDown(0);
    await s.run(Core.nailSeconds + .1);
    await tester.pump();
    for (final w in tester.widgetList<SeatPlate>(find.byType(SeatPlate))) {
      expect(w.prompt, Rotulo.pausaDepoisDoTiro);
    }
    await tester.pump(const Duration(seconds: 1));
  });
}
