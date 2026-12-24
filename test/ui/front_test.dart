import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/hud/front_panel.dart';
import 'package:chumbo/ui/hud/peek_pad.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// The panel of the question of the house: whose shell it is, the three lamps
/// and what each person did.
void main() {
  Widget pad({required String hint, bool open = false, Shell shell = Shell.live, String whose = 'Barrancos'}) =>
      PeekPad(known: [(0, shell)], open: open, hint: hint, boxed: true, whose: whose, onHold: (_) {});

  testWidgets('proof', (tester) async {
    await prepare(tester, physical: const Size(2100, 1560), dpr: 1);
    final early = '${Rotulo.soltaramCedo.$1} ${Rotulo.soltaramCedo.$2}';
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF131119),
        child: Stack(
          children: [
            for (final (i, w) in [
              pad(hint: Rotulo.quemEntra),
              pad(hint: Rotulo.esteEhDe('Barrancos')),
              pad(hint: Rotulo.volte),
              pad(hint: '', open: true),
              pad(hint: '', open: true, shell: Shell.blank, whose: 'Ana'),
            ].indexed)
              Positioned(left: 40 + (i % 2) * 1020, top: 20 + (i ~/ 2) * 300, width: PeekPad.size.width, height: PeekPad.size.height, child: w),
            for (final (i, n) in const [0, 1, 2, 3].indexed) Positioned(left: 60 + i * 400, top: 940, width: BeatMarks.size.width, height: BeatMarks.size.height, child: BeatMarks(beat: n)),
            for (final (i, (on, text)) in [(true, Rotulo.entrou), (false, Rotulo.ficou), (null, early)].indexed)
              Positioned(left: 60 + i * 680, top: 1140, width: FrontPlate.size.width, height: FrontPlate.size.height, child: FrontPlate(inFront: on, text: text)),
          ],
        ),
      ),
    );
    await settle(tester, 1200);
    expect(tester.takeException(), isNull);
    await snap(tester, 'front');
  });

  testWidgets('proof on the table', (tester) async {
    await prepare(tester);
    await loadTable(tester);
    Widget at(Offset o, Size s, Widget w) => Positioned(left: o.dx, top: o.dy, width: s.width, height: s.height, child: w);
    Future<void> table(int beat, bool? mine, bool? rival) => show(
      tester,
      TableScene(
        candles: 3,
        mine: [at(BeatMarks.origin, BeatMarks.size, BeatMarks(beat: beat)), if (mine != null) at(FrontPlate.origin, FrontPlate.size, FrontPlate(inFront: mine, text: mine ? Rotulo.entrou : Rotulo.ficou))],
        rival: [at(BeatMarks.origin, BeatMarks.size, BeatMarks(beat: beat)), if (rival != null) at(FrontPlate.origin, FrontPlate.size, FrontPlate(inFront: rival, text: rival ? Rotulo.entrou : Rotulo.ficou))],
      ),
    );
    await table(0, null, null);
    await settle(tester, 700);
    await table(1, null, null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await snap(tester, 'v7_front_beat');
    await tester.pump(const Duration(milliseconds: 540));
    await snap(tester, 'v7_front_run');
    await table(3, null, null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    await snap(tester, 'v7_front_now');
    await table(3, true, false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 330));
    await snap(tester, 'v7_front_land');
    await settle(tester, 1200);
    await snap(tester, 'v7_front_rest');
    // Both words are read from both ends of the table.
    final k = tester.view.physicalSize.width / tester.view.devicePixelRatio / 1000, top = (tester.view.physicalSize.height / tester.view.devicePixelRatio - 2222 * k) / 2, shot = await pixels(tester);
    for (final (name, r) in const [('in front', Rect.fromLTRB(310, 1300, 690, 1400)), ('stayed', Rect.fromLTRB(360, 822, 640, 922))]) {
      expect(shot.contrast(Rect.fromLTRB(r.left * k, r.top * k + top, r.right * k, r.bottom * k + top), pale: true), greaterThan(7), reason: name);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the window is there before any finger, says whose shell it is, and opens only when told', (tester) async {
    await prepare(tester, physical: const Size(1000, 340), dpr: 1, sharp: false);
    await show(tester, pad(hint: Rotulo.quemEntra));
    await settle(tester, 400);
    expect(find.byType(PeepBox), findsOne);
    expect(find.text('CHEIO'), findsNothing, reason: 'nothing of the secret is even built behind the shutter');
    await show(tester, pad(hint: Rotulo.quemEntra, open: true));
    await settle(tester, 400);
    expect(find.text('CHEIO'), findsOne);
    expect(find.text('Barrancos'), findsOne);
  });
}
