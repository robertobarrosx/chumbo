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
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/quick_draw.dart';
import 'package:chumbo/stage/rope_tug.dart';
import 'package:chumbo/stage/sticks_duel.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/bluff.dart';
import 'package:chumbo/ui/hud/caption.dart';
import 'package:chumbo/ui/hold.dart';
import 'package:chumbo/ui/hud/ghost_thumb.dart';
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/question_card.dart';
import 'package:chumbo/ui/hud/rule_strip.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/shell_count.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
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
    d.set(() => d.caption = (text: 'Honestidade custa vela nesta casa.', to: 0, id: 1, rule: false));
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
      d.caption = (text: 'Quem promete tanto ou sabe muito ou bebeu.', to: null, id: 1, rule: false);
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
      d.caption = (text: 'Contem à vontade. A ordem eu não conto.', to: 0, id: 1, rule: false);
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
    d.set(() => d.caption = (text: 'Alguém tosse.', to: 0, id: 2, rule: false));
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

  /// What the plate of each person tells them to do.
  List<String?> orders(WidgetTester tester, Director d) => [
    for (final p in const [0, 1]) tester.widgetList<SeatPlate>(find.byType(SeatPlate)).firstWhere((w) => w.name == d.names[p]).prompt,
  ];

  for (final it in const [Item.sticks, Item.rope]) {
    testWidgets('when the phone takes the fingers away in ${it.name}, both sides read why', (tester) async {
      final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
      bool resting() => d.sticks?.state == SticksState.waiting || d.tug?.state == RopeState.grip;
      bool going() => d.sticks?.state == SticksState.knocking || d.tug?.state == RopeState.pull;
      Future<void> cut() async {
        for (final p in const [0, 1]) {
          d.fieldDown(p, 10 + p, bigMark, s.now);
        }
        await s.until(going);
        await tester.pump();
        expect(orders(tester, d), everyElement(isNot(contains('toque'))));
        for (final p in const [0, 1]) {
          d.fieldUp(10 + p, s.now, cancelled: true);
        }
        await tester.pump();
      }

      await s.until(() => d.open && d.phase == Phase.turn);
      // The sticks need something to win on the other side.
      for (final (p, one) in [(0, it), (1, Item.coin)]) {
        d.match.items[p][0] = one;
        s.stage.items[p][0] = ItemActor(one, slotPos(p, 0));
      }
      d
        ..tapItem(0, 0)
        ..useCard();
      await s.until(resting);
      await cut();
      expect(orders(tester, d), [Rotulo.toqueCortado, Rotulo.toqueCortado]);
      await cut();
      expect(orders(tester, d), [Rotulo.toqueCortadoSorte, Rotulo.toqueCortadoSorte]);
      await s.until(() => !d.contest);
      await tester.pump(const Duration(seconds: 1));
    });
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
          if (w.text != null) expect(w.distance, greaterThan(600), reason: '"${w.text}" at ${s.t.toStringAsFixed(1)}s, seed $seed');
        }
      }
    }
    expect((spins > 3, shots > 20), (true, true), reason: '$spins spins, $shots shots');
  });

  testWidgets('no paper lies on what somebody has on the tray, unless a law is being read or the round is over', (tester) async {
    var said = 0, tight = 0;
    for (final (mode, seed) in const [(GameMode.classic, 4), (GameMode.chaos, 3), (GameMode.chaos, 9), (GameMode.wager, 2)]) {
      final s = await table(tester, mode, seed: seed), d = s.d..play(first: 0);
      s.hands = true;
      while (d.ending == null && s.t < 300) {
        for (var i = 0; i < 6; i++) {
          await s.step();
        }
        if (d.caption == null || d.lawCard != null || d.roundWinner != null) continue;
        await tester.pump(const Duration(milliseconds: 200));
        final papers = tester.widgetList<NarratorCaption>(find.byType(NarratorCaption)).toList();
        for (final (i, side) in const [1, 0].indexed) {
          final w = papers[i], full = mode == GameMode.wager ? s.stage.slips[side].length > 4 : s.m.items[d.personAt(side)].skip(4).any((it) => it != null);
          if (full) tight++;
          if (w.text == null) continue;
          said++;
          if (w.distance > 600 || (w.also ?? 0) > 600) expect(full, isFalse, reason: '"${w.text}" on side $side at ${s.t.toStringAsFixed(1)}s of ${mode.name}');
        }
      }
    }
    expect((said > 60, tight > 10), (true, true), reason: '$said papers, $tight full trays');
  });

  testWidgets('a rule comes on paper, and what the table had to say about it waits', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    await s.run(6);
    d.set(() => d.caption = null);
    await s.step();
    d
      ..speak(Dito(Fala.ultimaVela, 'Com uma vela só, o rosto fica mais honesto.', null))
      ..hint(Dica.cheio);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CaptionStrip), findsNothing);
    expect([for (final w in tester.widgetList<RuleStrip>(find.byType(RuleStrip))) w.text], [Dica.cheio.texto, Dica.cheio.texto]);
    // Another one comes only when this one could be read, small talk not at all.
    d
      ..hint(Dica.serra, 0)
      ..say(Fala.moeda);
    await s.run(1.5);
    expect(d.caption?.text, Dica.cheio.texto);
    await s.run(1.7);
    expect((d.caption?.text, d.caption?.to), (Dica.serra.texto, 0));
    await s.run(6);
    expect(d.caption, isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('where the paper finds no room, the plate prints the rule', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    await s.run(6);
    final me = d.asked;
    d.set(() => d.match.items[me].fillRange(4, 8, Item.coin));
    d.hint(Dica.serra);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(orders(tester, d)[me], Dica.serra.texto);
    expect(orders(tester, d)[1 - me], isNot(Dica.serra.texto));
    expect(find.byType(RuleStrip), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a touch on something to hold is told that it takes more', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    await s.run(6);
    final me = d.asked;
    for (var i = 0; i < 3; i++) {
      d.padDown(me, 0);
      await s.run(.1);
      d.padUp(me);
      await tester.pump();
      expect(orders(tester, d)[me], Rotulo.fazSegurar, reason: 'time $i');
      await s.run(2.2);
      await tester.pump();
      expect(orders(tester, d)[me], isNot(Rotulo.fazSegurar));
    }
    // Whoever waits is pointed to the button that hurries the other.
    await s.run(26);
    await tester.pump();
    expect(orders(tester, d)[1 - me], Rotulo.fazCobrar);
    await tester.pump(const Duration(seconds: 1));
  });

  test('no card is long enough to reach the flames', () {
    expect(QuestionCard.origin.dy + QuestionCard.size.height, lessThanOrEqualTo(tableCenter.dy + 759));
  });

  testWidgets('through the draw each plate says what its person has to do', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play();
    await s.until(() => d.draw != null);
    await tester.pump();
    expect(orders(tester, d), [Rotulo.fazMarca, Rotulo.fazMarca]);
    d.thumbDown(0, s.now);
    await tester.pump();
    expect(orders(tester, d), [Rotulo.fazEsperarMarca, Rotulo.fazMarca]);
    d.thumbDown(1, s.now);
    await s.until(() => d.draw!.state == DrawState.steady);
    await tester.pump();
    final release = d.guided ? Rotulo.fazSoltarPrimeira : Rotulo.fazSoltar;
    expect(orders(tester, d), [release, release]);
    await s.until(() => d.draw!.state == DrawState.signal);
    // However long it takes them, the order stands.
    for (var i = 0; i < 4; i++) {
      await s.run(2);
      await tester.pump();
      expect(orders(tester, d), [Rotulo.fazSoltarJa, Rotulo.fazSoltarJa]);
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
    d.set(() => s.m.law = null);
    await tester.pump();
    expect(order(), isIn([Rotulo.fazAtirar, Rotulo.fazSoAtirar]));
    d.set(() => s.m.law = Law.garrafa);
    await tester.pump();
    expect(order(), isIn([Rotulo.fazGirar, Rotulo.fazSoGirar]));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a touch on the nail, or on leaving the table, is told that it takes more', (tester) async {
    final s = await table(tester, GameMode.classic), d = s.d..play(first: 0);
    await s.until(() => d.phase == Phase.turn && d.open);
    await s.run(6);
    int shown() => tester.widgetList<PauseNail>(find.byType(PauseNail)).where((w) => w.short).length;
    for (final p in [0, 1]) {
      d.nailDown(p);
      await s.run(.1);
      d.nailUp(p);
      await tester.pump();
      expect(d.paused, isFalse);
      expect(orders(tester, d)[p], Rotulo.fazPausar);
      expect(orders(tester, d)[1 - p], isNot(Rotulo.fazPausar));
      expect(shown(), 1);
      await s.run(Core.shortSeconds + .2);
      await tester.pump();
      expect(orders(tester, d)[p], isNot(Rotulo.fazPausar));
      expect(shown(), 0);
    }
    d.nailDown(0);
    await s.run(Core.nailSeconds + .1);
    expect(d.paused, isTrue);
    // The finger that opened it leaves: that was no touch.
    d.nailUp(0);
    expect(d.nailShort, [0, 0]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    List<String> pads() => [for (final w in tester.widgetList<HoldPad>(find.byType(HoldPad))) w.label];
    final leave = Rotulo.levantar.toUpperCase(), more = Rotulo.fazSegurar.toUpperCase();
    expect(pads(), [leave, leave]);
    d.leaveDown(0);
    await s.run(.1);
    d.leaveUp(0);
    await tester.pump();
    expect(pads(), unorderedEquals([leave, more]));
    await s.run(Core.shortSeconds + .2);
    await tester.pump();
    expect(pads(), [leave, leave]);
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

  testWidgets('with nobody at the marks two hands come down at once, and are gone at the first touch of anybody', (tester) async {
    for (final (mode, taps) in const [(GameMode.classic, false), (GameMode.classic, true), (GameMode.house, false)]) {
      final s = await table(tester, mode, setup: TableSetup(tapToArm: taps)), d = s.d..play();
      List<double> hands() => [for (final w in tester.widgetList<GhostThumb>(find.byType(GhostThumb))) w.clock.value];
      List<(double, ThumbState)> marks() => [for (final w in tester.widgetList<ThumbMark>(find.byType(ThumbMark))) (w.progress, w.state)];
      await s.until(() => d.marks != null);
      await s.run(Core.lonelySeconds - .3);
      await tester.pump();
      expect(hands(), [-1, -1]);
      expect(marks(), [(0.0, ThumbState.idle), (0.0, ThumbState.idle)]);

      // Held is what a mark takes, whatever the pads take.
      var pressed = 0, full = 0.0;
      await s.until(() => d.lonely);
      for (final end = s.t + GhostThumb.round * 4; s.t < end;) {
        await s.step();
        await tester.pump(const Duration(milliseconds: 33));
        final [near, far] = hands();
        final [mine, theirs] = marks();
        expect((near, mine), (far, theirs), reason: 'one of them came first');
        expect(near, greaterThanOrEqualTo(0));
        if (mine.$2 == ThumbState.held) pressed++;
        if (mine.$1 > full) full = mine.$1;
      }
      expect(pressed * dt, closeTo((GhostThumb.lifts - GhostThumb.lands) * 4, .5));
      expect(full, inInclusiveRange(.35, .5), reason: 'the ring starts to fill, and nobody takes it for done');
      expect(s.ears.played.where((n) => n == 'ghost_tap'), hasLength(3), reason: 'it can be heard until somebody has understood, and not all night');

      await s.until(() => GhostThumb.presses(hands().first));
      d.thumbDown(1, s.now);
      await s.step();
      await tester.pump();
      expect(hands(), [-1, -1]);
      expect(marks().map((it) => it.$2), unorderedEquals([ThumbState.idle, ThumbState.held]));
      expect(marks().map((it) => it.$1), everyElement(lessThan(.1)), reason: 'nothing was held yet');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }
  });

  testWidgets('with one candle each, what people read keeps the light it needs, and gives it up while the gun is on somebody', (tester) async {
    await prepare(tester, sharp: false);
    final s = Sim(GameMode.classic, 3, setup: const TableSetup(alwaysCount: true)), d = s.d;
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
    await s.brink(1, 1);
    await s.until(() => d.open && d.phase == Phase.turn);
    s.hands = false;
    await s.run(5);
    await tester.pump();
    List<double> light(Type piece) => [for (final e in find.byType(piece).evaluate()) CoreSpace.lightOf(e).r];
    expect(s.stage.edgeLight(0), lessThan(Hud.leastLight - .15), reason: 'the table itself is dim');
    // `hud_light_test` has what can be read by it.
    for (final piece in const [MoonPads, SeatPlate, CountTag]) {
      expect(light(piece), everyElement(greaterThanOrEqualTo(Hud.leastLight)), reason: '$piece');
    }
    s.load([Shell.live, Shell.live, Shell.blank]);
    d.padDown(d.asked, 0);
    await s.until(() => s.stage.gun.aim > .95);
    await tester.pump();
    expect(light(CountTag), everyElement(lessThan(Hud.leastLight * .75)), reason: 'the brightest thing on the table is not a tag');
    await s.run(4);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('over somebody in a vest, the pad says what will take the shot', (tester) async {
    for (final mode in const [GameMode.classic, GameMode.quick, GameMode.chaos, GameMode.house]) {
      final s = await table(tester, mode), d = s.d..play(first: 0);
      await s.until(() => d.phase == Phase.turn && d.open);
      d.set(() => s.m.law = null);
      await tester.pump();
      final me = d.asked;
      (Choice?, Choice?) pads() => switch (tester.widgetList<MoonPads>(find.byType(MoonPads)).elementAt(1 - d.sideOf(me))) { final w => (w.left, w.right) };
      final (rival, self) = pads();
      for (final (mine, theirs) in const [(true, false), (false, true), (true, true), (false, false)]) {
        d.set(() => s.m.vests
          ..[me] = mine
          ..[1 - me] = theirs);
        await tester.pump();
        // Nobody aims at the other one in the house.
        final (left, right) = pads();
        final minds = theirs && mode != GameMode.house;
        expect((left!.label, left.detail), (rival!.label, minds ? Rotulo.coleteLeva : rival.detail), reason: mode.name);
        expect((right!.label, right.detail), (self!.label, mine ? Rotulo.coleteLeva : self.detail), reason: mode.name);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }
  });

  testWidgets('no paper lies over a vest that stands for somebody, and the plate has the rule meanwhile', (tester) async {
    for (final (taps, pad, shell) in const [(false, 1, Shell.live), (false, 1, Shell.blank), (true, 1, Shell.live), (false, 0, Shell.live)]) {
      final s = await table(tester, GameMode.classic, setup: TableSetup(tapToArm: taps)), d = s.d..play(first: 0);
      double? paper(int p) => switch (tester.widgetList<NarratorCaption>(find.byType(NarratorCaption)).elementAt(1 - d.sideOf(p))) { final w => w.text == null ? null : w.distance };
      await s.until(() => d.phase == Phase.turn && d.open);
      await s.run(6);
      final me = d.asked, who = pad == 1 ? me : 1 - me, side = d.sideOf(who), rule = Dica.colete.texto;
      // Both trays are empty, and one of them has put a vest on.
      for (final p in const [0, 1]) {
        s.m.items[p].fillRange(0, Match.slots, null);
        s.stage.items[p].fillRange(0, Match.slots, null);
      }
      s
        ..load([shell, Shell.live, Shell.blank])
        ..m.vests[who] = true
        ..stage.held = ItemActor(Item.vest, slotPos(side, 0));
      var worn = false;
      d.show.useVest(s.stage.held!, side).then((_) => worn = true);
      await s.until(() => worn, within: 3);
      d
        ..hints.remove(Dica.colete.name)
        ..hint(Dica.colete);
      await tester.pump();
      expect(d.caption?.text, rule);
      expect(paper(me), greaterThan(600), reason: 'it lies on the tray while the pads are on the leather');
      expect(orders(tester, d)[who], isNot(rule));

      // It comes to the middle, and the paper goes; and back, when the thumb leaves.
      Future<void> aims() async {
        d.padDown(me, pad);
        await s.run(.15);
        await tester.pump();
        expect(paper(who), isNull);
        expect(paper(1 - who), greaterThan(600), reason: 'only one side has a vest to look at');
        expect(orders(tester, d)[who], taps ? Rotulo.fazConfirmar : rule);
      }

      if (!taps) {
        await aims();
        await s.run(Core.touch);
        d.padUp(me);
        await s.run(.15);
        await tester.pump();
        expect(paper(me), greaterThan(600));
        expect(orders(tester, d)[who], isNot(rule));
      }
      await aims();
      if (taps) d.padDown(me, pad);
      bool there() => s.stage.props.any((it) => it.above && it.sprite.startsWith('vest'));
      var seen = 0, told = 0;
      while (there()) {
        await s.run(.1);
        await tester.pump();
        if (!there()) break;
        seen++;
        expect(paper(who) ?? 0, lessThan(600), reason: 'over what is left of it, ${s.stage.vests}');
        if (d.caption?.text == rule && orders(tester, d)[who] == rule) told++;
      }
      expect((s.m.vests[who], seen > 10, told > 10), (false, true, true), reason: '$seen looks, $told with the rule on the plate');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }
  });
}
