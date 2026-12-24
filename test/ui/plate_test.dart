import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/ui/core_space.dart';
import 'package:chumbo/ui/hud/seat_plate.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart' show orders;

/// What the name plate says, one thing at a time and clear of the metalwork.
void main() {
  const name = 'Brasa';

  Future<void> plate(WidgetTester tester, String state, [String? prompt]) => tester.pumpWidget(
    host(Align(alignment: Alignment.topLeft, child: SizedBox.fromSize(size: SeatPlate.size, child: SeatPlate(name: name, mood: SeatMood.active, state: state, prompt: prompt)))),
  );

  /// The phrases on the plate, the name aside, and how solid they are.
  (Set<String>, double) said(WidgetTester tester) {
    final texts = [for (final e in find.byType(WorkedText).evaluate()) if ((e.widget as WorkedText).text != name) e];
    return (
      {for (final e in texts) (e.widget as WorkedText).text},
      texts.isEmpty ? 0 : texts.first.findAncestorWidgetOfExactType<FadeTransition>()!.opacity.value,
    );
  }

  testWidgets('the old order is gone before the new one comes', (tester) async {
    await prepare(tester, physical: SeatPlate.size, dpr: 1);
    await plate(tester, 'À mesa');
    expect(said(tester).$1, {'À mesa'});
    expect(said(tester).$2, 1, reason: 'the first one is simply there');
    await plate(tester, Rotulo.suaVez, Dica.soltou.texto);
    var turned = 0;
    for (var t = 10; t <= 300; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      final (texts, solid) = said(tester);
      expect(texts, anyOf(equals({'À mesa'}), equals({Rotulo.suaVez, Dica.soltou.texto})), reason: 'at $t ms');
      if (texts.contains('À mesa')) {
        expect(turned, 0);
        expect(t, lessThanOrEqualTo(100));
      } else if (turned == 0) {
        turned = t;
        expect(solid, lessThan(.1), reason: 'it comes in from nothing');
      }
    }
    expect(turned, closeTo(90, 20));
    expect(said(tester).$2, 1);
  });

  testWidgets('a third one takes the turn of the one still waiting', (tester) async {
    await prepare(tester, physical: SeatPlate.size, dpr: 1);
    await plate(tester, 'À mesa');
    await plate(tester, 'Vez de Cinza');
    await tester.pump(const Duration(milliseconds: 40));
    await plate(tester, Rotulo.suaVez);
    final seen = <String>[];
    for (var t = 0; t < 400; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      final (texts, _) = said(tester);
      if (seen.lastOrNull != texts.single) seen.add(texts.single);
    }
    expect(seen, ['À mesa', Rotulo.suaVez]);
    // Changed its mind while the old one was fading: it just stays.
    await plate(tester, 'Vez de Cinza');
    await tester.pump(const Duration(milliseconds: 40));
    await plate(tester, Rotulo.suaVez);
    await settle(tester, 400);
    expect(said(tester).$1, {Rotulo.suaVez});
    expect(said(tester).$2, 1);
  });

  testWidgets('whoever waits reads the plate as well as whoever plays, in the worst light', (tester) async {
    await prepare(tester, physical: SeatPlate.size, dpr: 1);
    for (final mood in SeatMood.values) {
      final on = mood == SeatMood.active || mood == SeatMood.winner;
      for (final k in const [1.0, .88]) {
        await tester.pumpWidget(const SizedBox());
        await show(
          tester,
          Align(
            alignment: Alignment.topLeft,
            child: CoreSpace(
              pixelRatio: 1,
              light: Color.from(alpha: 1, red: k, green: k * .96, blue: k * .9),
              child: SizedBox.fromSize(size: SeatPlate.size, child: SeatPlate(name: name, mood: mood, state: Rotulo.suaVez, prompt: Rotulo.fazEsperar)),
            ),
          ),
        );
        await settle(tester, 600);
        final shot = await pixels(tester);
        for (final text in [name, Rotulo.fazEsperar]) {
          final box = onScreen(find.byWidgetPredicate((w) => w is WorkedText && w.text == text).evaluate().single.renderObject! as RenderBox);
          expect(shot.contrast(box, pale: !on), greaterThan(4.5), reason: '"$text", ${mood.name} at $k');
        }
      }
    }
  });

  testWidgets('no order touches the divider or the screw', (tester) async {
    await prepare(tester, physical: SeatPlate.size, dpr: 1);
    for (final order in orders) {
      await plate(tester, Rotulo.vezDe('Maximilian'), order);
      await settle(tester, 300);
      for (final e in find.byType(WorkedText).evaluate()) {
        final r = onScreen(e.renderObject! as RenderBox), text = (e.widget as WorkedText).text;
        if (text == name) {
          expect(r.right, lessThan(423 - 8));
        } else {
          expect(r.left, greaterThanOrEqualTo(437 + 14), reason: text);
          expect(r.right, lessThanOrEqualTo(836 - 8), reason: text);
          expect(r.top, greaterThan(10), reason: text);
          expect(r.bottom, lessThan(125), reason: text);
        }
      }
    }
  });
}
