import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/hud/slate.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/motion.dart';
import 'package:chumbo/ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The slate both people put their fingers on: what it says, how big, and that
/// it never tells what the fingers do.
void main() {
  const sticks = 'Uma mão faz parede. Ponha 1 ou 2 dedos.', wrong = 'Só 1 ou 2 dedos', pull = 'Ponta do dedo. Ritmo, não força.';
  const orders = [('SEGURE', 'A CORDA'), ('BATA', 'O DEDO'), ('SOLTE', 'A CORDA'), ('PUXE', 'A CORDA')];
  final type = TypeAudit()..listen();

  /// One unit of the table per logical pixel, the slate in its place.
  Future<void> table(WidgetTester tester, Widget? slate, {double dpr = 1, List<Widget> under = const []}) async {
    tester.view.physicalSize = const Size(1000, 2222) * dpr;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    await show(
      tester,
      Stack(
        children: [
          ...under,
          Positioned(left: SlateBoard.origin.dx, top: SlateBoard.origin.dy, width: SlateBoard.size.width, height: SlateBoard.size.height, child: HudSlot(edge: SlateBoard.travel, child: slate)),
        ],
      ),
    );
  }

  testWidgets('fingers go through it and leave no trace', (tester) async {
    await prepare(tester);
    var down = 0;
    await table(
      tester,
      const SlateBoard(line: sticks, fingers: true),
      under: [Positioned.fill(child: Listener(behavior: HitTestBehavior.opaque, onPointerDown: (_) => down++))],
    );
    await settle(tester, 1200);
    final calm = await pixels(tester), held = <TestGesture>[];
    for (final at in const [Offset(300, 1700), Offset(500, 1745), Offset(62, 1562), Offset(938, 1958)]) {
      held.add(await tester.startGesture(at));
    }
    await settle(tester, 400);
    expect(down, 4);
    expect((await pixels(tester)).rgba, calm.rgba, reason: 'a finger shows on the slate');
    for (final g in held) {
      await g.up();
    }
  });

  testWidgets('orders are enormous, the rest is easy to read', (tester) async {
    await prepare(tester, sharp: false);
    for (final (l, r) in orders) {
      final (size, narrow) = SlateBoard.setting(l, r);
      expect(size, greaterThanOrEqualTo(96), reason: '$l $r');
      for (final word in [l, r]) {
        final wide = Label(word.split(' ').last, Face.title(size)).width * narrow;
        // Clear of the thumb mark and of the frame.
        expect(wide, lessThanOrEqualTo(279), reason: word);
      }
    }
    for (final (l, r) in const [('NÃO', 'MOSTROU'), ('NÃO', 'SEGUROU'), ('A CORDA', 'PARTIU')]) {
      type.under(0);
      await type.table(tester, SlateBoard.size, SlateBoard(left: l, right: r, line: ''));
      expect(type.under(124), isEmpty, reason: '$l $r');
    }
    for (final (line, big) in [(sticks, false), (wrong, false), (pull, true), ('Solte e pegue de novo.', true), ('Hoje a mesa sorteia.', false)]) {
      for (final warning in [false, true]) {
        final (l, r) = big ? orders.first : ('', '');
        type.under(0);
        await type.table(tester, SlateBoard.size, SlateBoard(left: l, right: r, line: line, warning: warning, fingers: !big));
        expect(type.under(toAct), isEmpty, reason: line);
      }
    }
  });

  testWidgets('chalk stands out, lit or not', (tester) async {
    await prepare(tester);
    // Wide enough that the letters cover less than half of each spot.
    const left = Rect.fromLTWH(62, 1700, 288, 126), right = Rect.fromLTWH(650, 1700, 288, 126), below = Rect.fromLTWH(160, 1896, 680, 52);
    for (final (slate, spots) in const [
      (SlateBoard(line: sticks, fingers: true), [Rect.fromLTWH(200, 1600, 600, 60)]),
      (SlateBoard(line: wrong, warning: true, fingers: true), [Rect.fromLTWH(260, 1600, 480, 90)]),
      (SlateBoard(left: 'SEGURE', right: 'A CORDA', line: pull), [left, right, below]),
      (SlateBoard(left: 'BATA', right: 'O DEDO', line: pull, lit: true), [left, right, below]),
    ]) {
      await table(tester, KeyedSubtree(key: UniqueKey(), child: slate));
      await settle(tester, 1200);
      final shot = await pixels(tester);
      for (final r in spots) {
        expect(shot.contrast(r, pale: true), greaterThan(4.5), reason: '${slate.left} ${slate.line} $r');
      }
    }
  });

  testWidgets('a result fills the slate, and the worse one is not only red', (tester) async {
    await prepare(tester);
    final under = const Rect.fromLTRB(100, 386, 820, 414).shift(SlateBoard.origin);
    for (final (ms, pays) in const [(6410, true), (7080, false), (7000, false), (12370, true), (120, true)]) {
      await table(tester, SlateBoard(key: UniqueKey(), number: Rotulo.segundos(ms), line: Rotulo.errouPor(ms), warning: pays), dpr: 1.22);
      await settle(tester, 1500);
      final shot = await pixels(tester);
      // The tail of the comma ends well above the line under it.
      expect(shot.brightest(Rect.fromLTRB(60, 293, 860, 306).shift(SlateBoard.origin)), lessThan(150), reason: '$ms');
      for (final r in const [Rect.fromLTRB(60, 60, 860, 250), Rect.fromLTRB(120, 312, 800, 366)]) {
        expect(shot.contrast(r.shift(SlateBoard.origin), pale: true), greaterThan(4.5), reason: '$ms $r');
      }
      // Whoever does not tell red from white sees two strokes under it.
      expect(shot.brightest(under), pays ? greaterThan(200) : lessThan(170), reason: '$ms');
      expect(find.semantics.byLabel('${Rotulo.segundos(ms)}. ${Rotulo.errouPor(ms)}'), findsOne);
      if (ms == 6410 || ms == 7000) await snap(tester, 'v7_slate_$ms');
    }
  });

  testWidgets('lights up on the very frame of the signal, with nothing left to paint', (tester) async {
    await prepare(tester);
    // As the game does it: chalked up when the item is used.
    SlateBoard.prepare(1, left: 'SEGURE', right: 'A CORDA');
    SlateBoard.prepare(1, left: 'BATA', right: 'O DEDO', lit: true);
    await table(tester, const SlateBoard(left: 'SEGURE', right: 'A CORDA', line: pull));
    await settle(tester, 1200);
    final before = await pixels(tester), bytes = Bakery.bytes;
    await table(tester, const SlateBoard(left: 'BATA', right: 'O DEDO', line: pull, lit: true));
    final after = await pixels(tester);
    int red(Shot s, int x, int y) => s.rgba[(y * s.width + x) * 4];
    for (final (x, y) in const [(62, 1700), (938, 1700), (300, 1562), (700, 1958)]) {
      expect(red(after, x, y) - red(before, x, y), greaterThan(90), reason: 'dark at $x, $y');
    }
    expect(Bakery.bytes, bytes, reason: 'something was painted on the frame of the signal');
    await settle(tester, 600);
  });

  testWidgets('is pushed in over the edge and pulled back the same way', (tester) async {
    await prepare(tester, sharp: false);
    await table(tester, null);
    const slate = SlateBoard(line: sticks, fingers: true);
    await table(tester, slate);
    double top() => tester.getTopLeft(find.byType(SlateBoard)).dy;
    expect(top(), greaterThan(2222 + 40), reason: 'pops up inside the screen');
    var last = top();
    for (var t = 0; t < 700; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(top(), lessThanOrEqualTo(last + 14), reason: 'goes back at $t ms');
      last = top();
    }
    await settle(tester, 600);
    expect(top(), SlateBoard.origin.dy);
    await table(tester, null);
    last = top();
    for (var t = 0; t < 1000 && find.byType(SlateBoard).evaluate().isNotEmpty; t += 16) {
      expect(top(), greaterThanOrEqualTo(last));
      last = top();
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(SlateBoard), findsNothing);
    expect(last, greaterThan(2100), reason: 'vanished at $last');
  });

  testWidgets('hides the candles whole and says it out loud', (tester) async {
    final spoken = tester.ensureSemantics();
    await prepare(tester, dpr: 1.22, physical: const Size(1220, 2710.84));
    await loadTable(tester);
    final shots = <Shot>[];
    for (final n in [0, 5]) {
      await show(
        tester,
        TableScene(
          gun: null,
          candles: n,
          mine: [Positioned(left: SlateBoard.origin.dx, top: SlateBoard.origin.dy, child: const SlateBoard(left: 'SEGURE', right: 'A CORDA', line: pull))],
          rival: [Positioned(left: SlateBoard.origin.dx, top: SlateBoard.origin.dy, child: const SlateBoard(line: wrong, warning: true, fingers: true))],
        ),
      );
      await settle(tester, 400);
      shots.add(await pixels(tester));
    }
    expect(shots.first.rgba, shots.last.rgba, reason: 'part of a candle shows');
    expect(find.bySemanticsLabel('SEGURE A CORDA. $pull'), findsOneWidget);
    expect(find.bySemanticsLabel(wrong), findsOneWidget);
    spoken.dispose();
  });
}
