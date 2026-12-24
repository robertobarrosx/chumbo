import 'dart:math';

import 'package:chumbo/audio/audio.dart';
import 'package:chumbo/audio/haptics.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/actors.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/bot.dart';
import 'package:chumbo/stage/choreography.dart';
import 'package:chumbo/stage/director.dart';
import 'package:chumbo/stage/hud.dart';
import 'package:chumbo/stage/layout.dart';
import 'package:chumbo/stage/stage.dart';
import 'package:chumbo/ui/hud/bet.dart';
import 'package:chumbo/ui/hud/blind_cloth.dart';
import 'package:chumbo/ui/hud/pair_result.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/hud/slate.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/kit.dart';

/// Whole matches with everything on the screen: no piece may complain, whatever
/// the bots get themselves into, and the three contests must be met on the way.
void main() {
  for (final (mode, setup) in [
    for (final m in GameMode.values) (m, const TableSetup()),
    (GameMode.chaos, const TableSetup(byLuck: true, tapToArm: true, leftHanded: [true, false], alwaysCount: true)),
  ]) {
    testWidgets('${mode.name}${setup.byLuck ? ', by luck,' : ''} from the first shell to the bill', (tester) async {
      await prepare(tester, physical: const Size(500, 1111), dpr: .5);
      final stage = Stage(GameAssets(), rng: Random(11)), audio = GameAudio(), hap = Haptics();
      final m = Match(mode, rng: Random(11));
      var now = const Duration(seconds: 50);
      final d = Director(stage: stage, show: Choreography(stage, audio, hap), audio: audio, hap: hap, match: m, names: const ['Brasa', 'Cinza'], rng: Random(11), setup: setup)..now = () => now;
      final bot = Bot(d, rng: Random(11), folly: .1);
      await show(tester, SizedBox.fromSize(size: coreSize, child: Hud(d)));
      d.play(first: 0);

      final met = <Type>{};
      var t = 0.0, laid = -1;
      while (d.ending == null) {
        for (var i = 0; i < 3; i++) {
          now += const Duration(microseconds: 33333);
          stage.tick(1 / 30);
          d.tick(1 / 30);
          bot.tick(1 / 30);
          for (var k = 0; k < 4; k++) {
            await Future<void>.value();
          }
        }
        // Every round starts with one of each contest in front of both. The house
        // has none of them: there, the contest is the house itself.
        if (d.phase == Phase.turn && laid != m.round && mode != GameMode.house) {
          laid = m.round;
          for (final p in const [0, 1]) {
            for (final (i, it) in Item.values.where((e) => e.duo).indexed) {
              m.items[p][i] = it;
              stage.items[d.sideOf(p)][i] = ItemActor(it, slotPos(d.sideOf(p), i));
            }
          }
        }
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), null, reason: '${d.phase} at ${t.toStringAsFixed(1)} s');
        for (final e in find.byWidgetPredicate((w) => w is SlateBoard || w is BetPlaque || w is SumPlaque || w is GoStamp || w is BlindCloth).evaluate()) {
          met.add(e.widget.runtimeType);
        }
        if ((t += .1) > 1500) fail('stuck in ${d.phase}');
      }
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(mode == GameMode.house ? PairResult : SeatResult), findsNWidgets(2));
      if (mode != GameMode.house && mode.rounds.any((r) => r.itemsPerLoad > 0)) {
        expect(met, containsAll([BetPlaque, SumPlaque, BlindCloth, if (!setup.byLuck) ...[SlateBoard, GoStamp]]));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, timeout: const Timeout(Duration(seconds: 100)));
  }
}
