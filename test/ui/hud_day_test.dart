import 'dart:math';

import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/step_in.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/pause.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/step_card.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../stage/sim.dart';
import 'kit.dart';

/// The brass and the paper round the table when the night ends, and when the house pays:
/// what is lit there, by what, and what it says.
void main() {
  /// Both plates, each person's own first.
  List<SeatPlate> plates(WidgetTester tester, Director d) => [
    for (final p in const [0, 1]) tester.widgetList<SeatPlate>(find.byType(SeatPlate)).singleWhere((w) => w.name == d.names[p]),
  ];

  /// How much light there is on the brightest of them, 0..1.
  double light(WidgetTester tester) => [
    for (final e in find.byType(SeatPlate).evaluate()) CoreSpace.lightOf(e),
  ].map((c) => max(c.r, max(c.g, c.b))).reduce(max);

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 9));
  }

  for (final (name, day) in const [('in the cellar', null), ('on the leaf of the day', Day(2026, 12, 28))]) {
    testWidgets('the last flame of all, $name: nothing shines before the sun', (tester) async {
      await prepare(tester, physical: const Size(500, 1111), dpr: .5);
      final s = Sim(GameMode.house, 3, depth: day == null ? Cellar.bottom : Cellar.door, day: day), d = s.d, m = s.m;
      d.hints.addAll([for (final it in Dica.values) it.name]);
      await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
      d.play(first: 0);
      await s.until(() => d.open && d.phase == Phase.turn, within: 90);
      s.hands = false;
      if (day == null) {
        m
          ..round = m.mode.winsNeeded - 1
          ..wins[0] = m.mode.winsNeeded - 1;
      }
      m.row = m.rows - 1;
      s
        ..row(1)
        ..load([Shell.live]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(PauseNail), findsNWidgets(2));
      expect(light(tester), greaterThan(.8));
      final p = d.asked;
      d.padDown(p, 0);
      await s.until(() => d.phase != Phase.turn, within: 3);
      d.padUp(p);
      await s.until(() => d.dawning, within: 9);

      final from = s.t;
      var lit = 0.0, dark = 1.0, waited = false;
      while (d.ending == null) {
        await s.step();
        await tester.pump(const Duration(microseconds: 33333));
        final t = s.t - from, said = {for (final w in plates(tester, d)) w.state}, sun = s.stage.dawn;
        if (sun <= 0) {
          expect(said, {''}, reason: 'nobody says how it ended, $t');
          expect([for (final w in plates(tester, d)) w.mood], everyElement(SeatMood.waiting), reason: 'a flame on the plate, $t');
          if (t > .6 && s.stage.lamp < .05) {
            expect(light(tester), lessThan(.2), reason: 'brass that shines by itself, $t');
            dark = min(dark, light(tester));
          }
          // The fire that bursts over the table is seen in the brass as well.
          lit = max(lit, t > 5.4 ? light(tester) : 0);
        } else if (d.cord case final c?) {
          // It stays behind the slats until they let it in, and that is what there is to be read.
          expect(said, {Rotulo.puxemCorda}, reason: '$t');
          expect([for (final w in plates(tester, d)) w.mood], [for (final p in const [0, 1]) c.all(p) ? SeatMood.waiting : SeatMood.active], reason: '$t');
          expect(light(tester), greaterThan(sun - .12), reason: 'there is light to read it by, $t');
          waited = true;
        } else if (s.stage.slats < 1) {
          expect(said, {''}, reason: 'it is not day yet, $t');
        } else {
          expect(said, {'Amanheceu'}, reason: '$t');
          expect(light(tester), closeTo(sun, .12), reason: 'it comes with the sun, $t');
        }
        if (t > .3) expect([find.byType(StepSeal).evaluate().length, find.byType(PauseNail).evaluate().length], [0, 0], reason: 'nothing to pause nor to look up, $t');
      }
      expect(waited, isTrue);
      expect(dark, lessThan(.06), reason: 'it gets as dark as the table');
      expect(lit, greaterThan(.6), reason: 'and catches the fire on its way up');
      await tester.pump(const Duration(seconds: 1));
      expect({for (final w in plates(tester, d)) (w.state, w.mood, w.prompt)}, {('Amanheceu', SeatMood.winner, null)}, reason: 'and it stays under the bill');
      expect(find.byWidgetPredicate((w) => w is EndBill), findsNWidgets(2));
      expect(light(tester), 1);
      await leave(tester);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  testWidgets('whoever the house pays for is not in the dark', (tester) async {
    for (final right in const [true, false]) {
      await prepare(tester, physical: const Size(500, 1111), dpr: .5);
      final s = Sim(GameMode.classic, 4), d = s.d;
      d.treats = () => true;
      await show(tester, SizedBox.fromSize(key: UniqueKey(), size: coreSize, child: Hud(d)));
      await s.brink(1, 1);
      await s.until(() => d.treating, within: 200);
      s.hands = false;
      await s.until(() => d.front?.state == StepState.invite, within: 30);
      await s.run(.2);
      d
        ..eyeDown(0)
        ..eyeDown(1);
      await s.until(() => d.front?.state == StepState.asking, within: 6);
      final f = d.front!, live = d.knownBy(0).single.$2 == Shell.live ? 1 : 0;
      await s.until(() => f.elapsed > f.call - .1, within: 20);
      if (right) d.eyeUp(live);
      await s.until(() => !d.treating, within: 30);
      await tester.pump();
      final lost = 1 - d.match.matchWinner;
      List<(String, SeatMood)> both() => [for (final w in plates(tester, d)) (w.state, w.mood)];
      final want = {lost: right ? ('À luz de velas', SeatMood.winner) : ('No escuro', SeatMood.out), 1 - lost: ('Venceu', SeatMood.winner)};
      expect(both(), [want[0], want[1]], reason: 'with the light, right: $right');
      await s.until(() => d.ending != null, within: 30);
      await tester.pump();
      expect(both(), [want[0], want[1]], reason: 'and under the bill, right: $right');
      await leave(tester);
    }
  });
}
