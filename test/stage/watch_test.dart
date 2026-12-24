import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/choreography.dart' show turnDelta;
import 'package:chumbo/stage/clock_duel.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/slate.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';
import 'sim.dart';

/// The watch at the table: seven seconds in the dark, and two hands that tell.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Person 0 has the turn and a watch, and has just used it.
  Future<Sim> wound({int seed = 4, TableSetup setup = const TableSetup()}) async {
    final s = Sim(GameMode.classic, seed, setup: setup)..hands = false;
    s.m.receive(Gift.watch);
    s.d.play(first: 0);
    await s.until(() => s.d.phase == Phase.turn && s.d.open);
    final side = s.d.sideOf(0);
    for (final i in [for (var i = 0; i < Match.slots; i++) i]) {
      s.m.items[0][i] = i == 0 ? Item.watch : null;
      s.stage.items[side][i] = i == 0 ? ItemActor(Item.watch, slotPos(side, 0)) : null;
    }
    s.d.tapItem(side, 0);
    await s.run(.4);
    s.d.useCard();
    await s.until(() => s.d.clock != null, within: 3);
    return s;
  }

  Future<void> both(Sim s) async {
    await s.until(() => s.d.clock!.state == ClockState.grip);
    s.d
      ..fieldDown(0, 1, bigMark, s.now)
      ..fieldDown(1, 2, bigMark, s.now);
    await s.until(() => s.d.clock!.state == ClockState.counting);
  }

  /// Each lets go so many seconds after the signal.
  Future<void> count(Sim s, double a, double b) async {
    await both(s);
    final signal = s.t;
    for (final (p, at) in [(0, a), (1, b)]..sort((x, y) => x.$2.compareTo(y.$2))) {
      await s.until(() => s.t - signal >= at - .001, within: 15);
      s.d.fieldUp(p + 1, s.now);
    }
  }

  test('whoever is further from seven wears the irons, and the turn goes on', () async {
    final s = await wound(), d = s.d;
    await count(s, 6.4, 8.6);
    await s.until(() => d.times?.judged ?? false, within: 8);
    final r = d.times!.result;
    expect(d.times!.told, [true, true]);
    expect(r.loser, 1);
    expect(r.times[0]!, closeTo(6400, 60));
    expect(r.times[1]!, closeTo(8600, 60));
    // Each hand stops where its owner let go, seven seconds from their rival.
    final w = s.stage.watch!;
    expect(w.run[d.sideOf(0)], closeTo(r.times[0]! / 1000, .001));
    expect(w.loser, d.sideOf(1));
    await s.until(() => d.phase == Phase.turn && d.open, within: 8);
    expect((d.asked, s.m.cuffed[1], s.stage.cuffs[d.sideOf(1)]), (0, true, 1.0));
    expect((s.stage.watch, s.stage.held, d.contest), (null, null, false));
    expect((s.stage.cower, s.stage.fill, s.stage.lamp), (0, 1, 1));
  });

  test('who used it may lose: the irons lie open for as long as the turn is theirs', () async {
    final s = await wound(), d = s.d, side = d.sideOf(0);
    await count(s, 3.2, 7);
    await s.until(() => d.phase == Phase.turn && d.open, within: 14);
    expect((d.asked, s.m.cuffed[0], s.stage.cuffs[side]), (0, true, .5));
    d.padDown(0, 0);
    await s.until(() => s.m.turn == 1 && d.phase == Phase.turn || s.m.roundOver, within: 12);
    await s.run(.6);
    expect(s.stage.cuffs[side], 1);
  });

  test('a thumb that leaves changes nothing anybody could see', () async {
    final quiet = await wound(), left = await wound();
    await both(quiet);
    await both(left);
    List<Object?> seen(Sim s) {
      final g = s.stage, w = g.watch!, d = s.d;
      return [g.lamp, g.fill, g.cower, g.trauma, g.zoom, g.spot, g.spotPower, w.light, w.shine, w.glow, w.shown.join(), d.shout, d.phase, for (final p in [0, 1]) (d.clock!.held(p), d.clock!.crowded(p), d.seats[p].notice)];
    }

    await quiet.run(3);
    await left.run(3);
    expect(seen(left), seen(quiet));
    left.d.fieldUp(1, left.now);
    for (var i = 0; i < 8 * 30; i++) {
      await quiet.step();
      await left.step();
      expect(seen(left), seen(quiet), reason: '${i / 30} s after');
      expect(left.d.clock!.state, ClockState.counting);
    }
  });

  test('the table counts out loud on paper, and nobody is told how long it has been', () async {
    final s = await wound(), said = <String>{};
    await both(s);
    for (var i = 0; i < 6 * 30; i++) {
      await s.step();
      if (s.d.caption case final c?) said.add(c.text);
    }
    expect(said.where((t) => falas[Fala.relogioConta]!.contains(t)), isNotEmpty);
  });

  test('nobody comes: it shuts, and nobody pays', () async {
    final s = await wound(), d = s.d;
    await s.until(() => d.phase == Phase.turn && d.open, within: 20);
    expect((s.m.cuffed.join(), s.stage.cuffs.join(), s.stage.watch, d.asked), ('falsefalse', '0.00.0', null, 0));
  });

  test('by luck one hand goes round and stops on who pays', () async {
    final s = await wound(setup: const TableSetup(byLuck: true)), d = s.d;
    await s.until(() => d.clock!.state == ClockState.done, within: 6);
    final pays = d.clock!.drawn!, side = d.sideOf(pays), w = s.stage.watch!;
    expect(turnDelta(w.angleOf(side), aimAngle(side)), closeTo(0, .2));
    await s.until(() => d.phase == Phase.turn && d.open, within: 8);
    expect((s.m.cuffed[pays], s.m.cuffed[1 - pays]), (true, false));
  });

  testWidgets('each side reads its own time, and then who pays for it', (tester) async {
    late Sim s;
    await tester.runAsync(() async => s = await wound());
    await prepare(tester, physical: const Size(500, 1111), dpr: .5);
    await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(s.d)));
    await tester.runAsync(() => count(s, 6.4, 8.6));
    await tester.pump(const Duration(seconds: 1));
    List<SlateBoard> slates() => tester.widgetList<SlateBoard>(find.byType(SlateBoard)).toList();
    expect(slates().map((b) => b.left), everyElement(Rotulo.segureConte.$1));
    await tester.runAsync(() => s.until(() => s.d.times?.judged ?? false, within: 8));
    await tester.pump(const Duration(seconds: 1));
    final [far, near] = slates();
    expect(near.number, startsWith('6,'));
    expect(far.number, startsWith('8,'));
    expect((near.warning, far.warning), (false, true));
    final plates = tester.widgetList<SeatPlate>(find.byType(SeatPlate)).map((p) => p.prompt).toList();
    expect(plates, containsAll([Rotulo.vocePerdeAProxima, Rotulo.rivalPerdeAProxima]));
    await tester.runAsync(() => s.run(8));
    await tester.pump(const Duration(seconds: 2));
  });
}
