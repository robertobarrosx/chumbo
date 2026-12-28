import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/stage/hud.dart' show Choices;
import 'package:chumbo/stage/layout.dart' show bigMarkRadius, handMarkRadius, midMarkRadius;
import 'package:chumbo/ui/hud/moon_pads.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/hud/thumb_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// Every text that can be on the plates, pads and marks of the table.
void main() {
  void nop() {}
  final type = TypeAudit()..listen();

  testWidgets('name plates', (tester) async {
    await prepare(tester);
    for (final hint in [null, ...orders]) {
      for (final (name, state) in [(longA, Rotulo.vezDe(longB)), (longB, Rotulo.algemado), ('Zé', 'Você carrega')]) {
        await type.table(tester, SeatPlate.size, SeatPlate(name: name, mood: SeatMood.active, state: state, prompt: hint), 200);
      }
    }
    expect(type.under(toAct), isEmpty);
  });

  testWidgets('pads', (tester) async {
    await prepare(tester);
    for (final (l, r) in {
      for (final m in GameMode.values) ...Choices.of(m),
      for (var n = 1; n <= 7; n++) (Choices.doubt, Choices.bid(n)),
      (Choices.claim, null),
    }) {
      await type.table(tester, MoonPads.size, MoonPads(left: l, right: r, onStart: (_) {}, onCancel: nop), 300);
    }
    expect(type.under(toAct), isEmpty);
  });

  testWidgets('marks', (tester) async {
    await prepare(tester);
    for (final (r, labels) in [
      (handMarkRadius, [Rotulo.segure]),
      (midMarkRadius, [Rotulo.segure, Rotulo.maoNaMarca, Rotulo.girem, Rotulo.soltemNoClarao, Rotulo.umDedoSo, Rotulo.queimou, Rotulo.empate]),
      (bigMarkRadius, [Rotulo.segure, Rotulo.revanche, Rotulo.descer, Rotulo.girem, Rotulo.soltemNoClarao, Rotulo.umDedoSo, Rotulo.queimou, Rotulo.empate]),
    ]) {
      for (final l in labels) {
        await type.table(tester, Size.square(r * 2), ThumbMark(radius: r, label: l), 100);
        expect(type.under(onTable), isEmpty, reason: '$l, radius $r');
      }
    }
  });

  testWidgets('the peephole', (tester) async {
    await prepare(tester);
    const load = [(1, Shell.blank), (2, Shell.live), (3, Shell.blank), (4, Shell.live), (5, Shell.blank), (6, Shell.live), (7, Shell.blank), (8, Shell.blank)];
    for (var n = 0; n <= load.length; n++) {
      for (final open in [false, true]) {
        await type.table(tester, PeekPad.size, PeekPad(known: load.sublist(load.length - n), open: open, hint: open ? Rotulo.espiarSoltar : 'Cubra com a mão', onHold: (_) {}), 600);
      }
      expect(type.under(toAct), isEmpty, reason: '$n shells known');
    }
    // While the house asks: whose shell it is, on the lid and inside, in either window.
    for (final (mirror, whose, lid) in [(false, longA, Rotulo.esteEhDe(longA)), (true, Rotulo.esteEhSeu, Rotulo.esteEhSeu), (false, longB, Rotulo.quemEntra), (true, Rotulo.esteEhSeu, Rotulo.volte)]) {
      for (final open in [false, true]) {
        await type.table(tester, PeekPad.size, PeekPad(known: const [(1, Shell.live)], open: open, boxed: true, mirror: mirror, taps: mirror, whose: whose, hint: lid, onHold: (_) {}), 600);
      }
      expect(type.under(onTable), isEmpty, reason: '$lid, mirror $mirror');
    }
  });
}
