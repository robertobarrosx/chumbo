import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/day.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/first_bill.dart';
import 'package:chumbo/ui/hud/leaf_tag.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/lettering.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'type_kit.dart';

/// The bill of whoever lost the first night, once the house has asked its question.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  SeatResult bill(bool? treated, {String? owed, String me = 'Cinza', String rival = 'Brasa', String title = 'Por um Sopro', String reason = 'Teve 67% de chance de apagar. Não apagou.', String? letter, int? wait, int stats = 4}) => SeatResult(
    won: false,
    verdict: Rotulo.perdeu,
    blow: 'Você olhava para a corda. O cano, para você.',
    title: title,
    reason: reason,
    me: me,
    rival: rival,
    myScore: 0,
    rivalScore: 1,
    stats: const [StatLine('Velas apagadas', 7, 10), StatLine('Vazios em si', 2, 2), StatLine('Itens usados', 12, 16), StatLine('Disputas vencidas', 1, 6)].take(stats).toList(),
    onChangeMode: nop,
    onLeaveStart: nop,
    onLeaveCancel: nop,
    arrived: letter,
    arrivedHint: letter == null ? null : Rotulo.abreNaProxima,
    owed: owed,
    treated: treated,
    hanging: wait == null ? null : (day: const Day(2026, 12, 31), wait: wait),
  );

  /// The part of a piece [r] is, where it ends up on the screen.
  Rect part(WidgetTester tester, Type piece, Rect r) => onScreen(tester.renderObject<RenderBox>(find.byType(piece)), r);

  Future<void> lay(WidgetTester tester, List<Widget> all, {double dpr = 1.22}) async {
    final rows = (all.length / 2).ceil();
    await prepare(tester, physical: Size(2040, rows * 980) * dpr, dpr: dpr);
    await show(
      tester,
      ColoredBox(
        color: const Color(0xFF1B3A30),
        child: Stack(
          children: [
            for (final (i, w) in all.indexed) Positioned(left: 10 + (i % 2) * 1020, top: 20 + (i ~/ 2) * 980, width: EndBill.size.width, height: EndBill.size.height, child: KeyedSubtree(key: ValueKey(i), child: w)),
          ],
        ),
      ),
    );
  }

  testWidgets('the house pays, or does not: how it looks', (tester) async {
    const debt = 'Deve: a louça da semana';
    await lay(tester, [
      bill(true, letter: 'Carta a cobrar', wait: 2),
      bill(false, letter: 'Carta atrasada', wait: 1),
      bill(true, owed: debt, me: longA, rival: longB, title: 'Mão na Consciência'),
      bill(false, owed: debt, me: longA, rival: longB, title: 'Mão na Consciência'),
    ]);
    await settle(tester, 4200);
    await snap(tester, 'v9_first_bill');
    expect(tester.takeException(), isNull);
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('and what comes after that: a strip of the calendar, that can be read, next to the letter', (tester) async {
    for (final wait in const [2, 1, 0]) {
      await lay(tester, [bill(true, letter: 'Chegou intimação', wait: wait)]);
      await settle(tester, 4200);
      final strip = part(tester, LeafTag, const Rect.fromLTWH(556, 30, 204, 88)), shot = await pixels(tester);
      expect(shot.contrast(strip, pale: true), greaterThan(4.5), reason: '$wait');
      expect(find.bySemanticsLabel(Rotulo.folhinhaLacrada(wait)), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Chegou intimação')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    expect(type.under(onTable), isEmpty);
  });

  testWidgets('the stamp of the house, on its way down', (tester) async {
    await lay(tester, [bill(true)]);
    var t = 0;
    for (final (i, ms) in const [900, 1120, 1190, 1300, 1700, 2900].indexed) {
      while (t < ms) {
        await tester.pump(const Duration(milliseconds: 10));
        t += 10;
      }
      await snap(tester, 'v9_first_fall_$i');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('all of it can be read, with the ink of the house over the other or without', (tester) async {
    for (final (treated, owed) in const [(true, null), (false, null), (true, 'Deve: a louça da semana'), (false, 'Deve: a louça da semana')]) {
      await lay(tester, [bill(treated, owed: owed, title: 'Mão na Consciência')]);
      await settle(tester, 4200);
      final shot = await pixels(tester), what = 'the house pays: $treated, owing: ${owed != null}';
      for (final e in find.byType(WorkedText).evaluate()) {
        final w = e.widget as WorkedText;
        // The red stamp has another one on top of it: it is there to be seen, not to be read.
        if (treated && w.text == Rotulo.perdeu) continue;
        expect(shot.contrast(onScreen(e.renderObject! as RenderBox).inflate(5)), greaterThan(w.craft == Craft.rubber ? 2.7 : 4.5), reason: '${w.text}, $what');
      }
      for (final (name, r) in treated
          ? const [('POR CONTA', Rect.fromLTWH(46, 86, 300, 38)), ('DA CASA', Rect.fromLTWH(50, 145, 300, 40))]
          : const [('+', Rect.fromLTWH(4, 14, 52, 56)), ('10%', Rect.fromLTWH(80, 4, 190, 76))]) {
        final k = shot.contrast(part(tester, treated ? HouseStamp : Surcharge, r));
        // ignore: avoid_print
        print('INK $name, $what: ${k.toStringAsFixed(1)}');
        expect(k, greaterThan(4.5), reason: '$name, $what');
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('it is heard, spoken, and painted before it is needed', (tester) async {
    final semantics = tester.ensureSemantics();
    var t = 0;
    final heard = <(int, String)>[], painted = <(int, Object)>[];
    UiSounds.onCue = (cue, _) => heard.add((t, cue.name));
    UiSounds.onSound = (name, _) => heard.add((t, name));
    Bakery.onPaint = (key, _) => painted.add((t, key));
    addTearDown(() {
      UiSounds.onCue = null;
      UiSounds.onSound = null;
      Bakery.onPaint = null;
    });
    Future<void> play(bool? treated) async {
      await lay(tester, [bill(treated)]);
      heard.clear();
      painted.clear();
      for (t = 0; t < 3200;) {
        await tester.pump(const Duration(milliseconds: 10));
        t += 10;
      }
    }

    List<int> times(String name) => [for (final (at, what) in heard) if (what == name) at];

    await play(null);
    expect(times('stamp'), [closeTo(660, 25)], reason: 'any other night');
    expect([...times('stamp_house'), ...times('blue_lit'), ...times('pencil_ten')], isEmpty);

    await play(true);
    expect(times('stamp'), [closeTo(660, 25)]);
    expect(times('stamp_house'), [closeTo(1180, 25)], reason: 'half a second later');
    expect(times('blue_lit'), [closeTo(1180, 25)]);
    expect(find.bySemanticsLabel(Rotulo.porContaDaCasa), findsOneWidget);
    expect(painted.where((p) => p.$1 > HouseStamp.hit.inMilliseconds - 175), isEmpty, reason: 'nothing left to paint once it falls');

    await play(false);
    expect(times('stamp'), [closeTo(660, 25)]);
    expect(times('pencil_ten'), [closeTo(1000, 25)], reason: 'one recording for all of it');
    expect(find.bySemanticsLabel(Rotulo.maisDezFalado), findsOneWidget);
    semantics.dispose();
  });
}
