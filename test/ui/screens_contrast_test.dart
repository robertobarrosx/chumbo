import 'package:chumbo/app/options.dart';
import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/letters/gift_card.dart';
import 'package:chumbo/ui/letters/hush_sign.dart';
import 'package:chumbo/ui/screens/cellar_mouth.dart';
import 'package:chumbo/ui/screens/cold_stub.dart';
import 'package:chumbo/ui/screens/house_account.dart';
import 'package:chumbo/ui/screens/howto_screen.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/screens/mode_screen.dart';
import 'package:chumbo/ui/screens/options_screen.dart';
import 'package:chumbo/ui/screens/seats_screen.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

/// 4.5:1, measured on the finished picture, for what the house has to say outside of
/// the table: its first rule, the steps of its cellar, and what it leaves on a page.
void main() {
  void nop() {}
  final results = <String, double>{}, poor = <String>[];
  setUp(poor.clear);
  void verdict() => expect(poor, isEmpty);
  void check(Shot shot, String what, Rect r, {bool pale = false}) {
    final v = shot.contrast(r, pale: pale);
    results[what] = v;
    if (v < 4.5) poor.add('$what: ${v.toStringAsFixed(2)}');
  }

  tearDownAll(() {
    for (final MapEntry(:key, :value) in (results.entries.toList()..sort((a, b) => a.value.compareTo(b.value)))) {
      // ignore: avoid_print
      print('${value.toStringAsFixed(2)}  $key');
    }
  });

  /// [part] of the piece found, in its own units, on the screen.
  Rect at(WidgetTester tester, Finder f, Rect part) => onScreen(tester.renderObject<RenderBox>(f), part);

  testWidgets('the first rule, on every wall it hangs on', (tester) async {
    await prepare(tester);
    await show(tester, Room(child: ModeScreen(selected: GameMode.house, onSelect: (_) {}, onConfirm: (_) {}, onBack: nop, house: true)));
    await settle(tester, 1500);
    final card = tester.getRect(find.byWidgetPredicate((w) => w is ModePoster && w.mode == GameMode.house)), k = card.width / 760, plan = BillPlan(card.size / k);
    // The sign, just under the rule of the bill.
    check(await pixels(tester), 'the poster', Rect.fromLTWH(card.left + 90 * k, card.top + (plan.rule + 12) * k, 580 * k, 60 * k), pale: true);

    await show(tester, Room(child: Center(child: FittedBox(child: SizedBox(width: 1000, height: 1200, child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 60, children: [GiftCard(gift: Gift.house), const SizedBox(width: 688, height: 78, child: HushSign())]))))));
    await settle(tester, 2200);
    check(await pixels(tester), 'the gift card', at(tester, find.byType(GiftCard), const Rect.fromLTWH(220, 278, 460, 44)), pale: true);
    check(await pixels(tester), 'the sign by itself', at(tester, find.byType(HushSign), const Rect.fromLTWH(70, 14, 548, 48)), pale: true);

    await show(tester, HowToScreen(key: UniqueKey(), onBack: nop, gifts: Gift.values.toSet()));
    await settle(tester, 1500);
    await tester.tap(find.bySemanticsLabel('7'));
    await settle(tester, 1200);
    // There it is painted on the page itself, under the title.
    final page = tester.getRect(find.bySemanticsLabel(RegExp('^${RegExp.escape(comoJogarNaCasa.titulo)}'))), unit = page.width / 760;
    check(await pixels(tester), 'how to play', Rect.fromCenter(center: page.topLeft + Offset(380 * unit, page.height * .585 + 157 * unit), width: 580 * unit, height: 50 * unit), pale: true);
    verdict();
  });

  for (final (name, day) in const [('at night', false), ('with the light up', true)]) {
    testWidgets('where they sit, $name', (tester) async {
      await prepare(tester);
      await loadHero(tester);
      Future<Shot> seats(Cellar open, Cellar depth) async {
        await show(
          tester,
          Hero3(
            reading: !day,
            child: SeatsScreen(key: UniqueKey(), names: const ['Brasa', 'Cinza'], mode: GameMode.house, cellar: open, depth: depth, well: (_, onTouch) => const SizedBox.expand(), onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
          ),
        );
        await settle(tester, 2200);
        return pixels(tester);
      }

      final door = await seats(Cellar.door, Cellar.door);
      final near = find.byType(HushSign).last;
      check(door, 'seats $name, the sign', at(tester, near, const Rect.fromLTWH(70, 14, 548, 48)), pale: true);
      check(door, 'seats $name, what there is to win', tester.getRect(find.byWidgetPredicate((w) => w is WorkedText && w.text == Rotulo.vencerAbrePorao).last), pale: true);

      final deep = await seats(Cellar.greed, Cellar.mute), plate = find.byType(StepPlate).last, s = tester.renderObject<RenderBox>(plate).size;
      check(deep, 'seats $name, name of the step', at(tester, plate, const Rect.fromLTWH(156, 24, 300, 76)), pale: true);
      check(deep, 'seats $name, and more from above', at(tester, plate, Rect.fromLTWH(s.width - 230, 22, 190, 80)), pale: true);
      check(deep, 'seats $name, its rule', at(tester, plate, Rect.fromLTWH(60, 108, s.width - 120, 46)), pale: true);
      check(deep, 'seats $name, what the house says', at(tester, plate, Rect.fromLTWH(180, 160, s.width - 360, 40)), pale: true);
      final arc = find.byType(HushArc);
      check(deep, 'seats $name, the sign on the ring', at(tester, arc, const Rect.fromLTWH(456 - 110, 456 + 386, 220, 54)), pale: true);
      verdict();
    });
  }

  // With the light of the table all the way up, the wall behind whoever sits on the
  // other side is this pale: one part in ten of it, measured on the finished game.
  testWidgets('what is written on the wall itself, in every mode', (tester) async {
    await prepare(tester);
    for (final m in [GameMode.classic, GameMode.house]) {
      await show(
        tester,
        ColoredBox(
          color: const Color(0xFFA28263),
          child: SeatsScreen(key: UniqueKey(), names: const ['Brasa', 'Cinza'], mode: m, cellar: Cellar.door, depth: Cellar.door, onName: (_, _) {}, onShuffle: nop, onStart: nop, onBack: nop),
        ),
      );
      await settle(tester, 2200);
      final shot = await pixels(tester);
      for (final text in m == GameMode.house ? [Rotulo.vencerAbrePorao] : [Rotulo.deitarCelular, Rotulo.guardanapo]) {
        final lines = find.byWidgetPredicate((w) => w is WorkedText && w.text == text);
        expect(lines, findsNWidgets(2), reason: 'once for each person');
        for (final (i, e) in lines.evaluate().indexed) {
          check(shot, 'on a pale wall, "$text" $i', onScreen(e.renderObject! as RenderBox), pale: true);
        }
      }
    }
    verdict();
  });

  testWidgets('a step that is still shut', (tester) async {
    await prepare(tester);
    await show(tester, const Room(child: Center(child: FittedBox(child: SizedBox(width: 1000, height: 600, child: Center(child: SizedBox(width: 880, height: 226, child: StepPlate(step: Cellar.greed, open: Cellar.lean))))))));
    await settle(tester, 600);
    final shot = await pixels(tester), plate = find.byType(StepPlate);
    await snap(tester, 'v8_step_shut');
    check(shot, 'a shut step, its number', at(tester, plate, const Rect.fromLTWH(156, 24, 260, 76)), pale: true);
    check(shot, 'a shut step, what opens it', at(tester, plate, const Rect.fromLTWH(120, 130, 640, 56)), pale: true);
    verdict();
  });

  testWidgets('the page of a pair that has been to the cellar', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(reading: true, child: LedgerScreen(ledger: Ledger.fromJson({'pages': samplePages(Cellar.bottom)}), onBack: nop, onChanged: nop)));
    await settle(tester, 1800);
    await tester.tap(find.byType(ColdStub));
    await settle(tester, 700);
    final shot = await pixels(tester);
    // The note of the house is above and to the left of its candle.
    check(shot, 'the note by the candle', at(tester, find.byType(ColdStub), const Rect.fromLTWH(-480, -24, 440, 74)));

    // The line of the house by itself, 100 down on a sheet of the same paper.
    final account = HouseAccount.of(Ledger.fromJson({'pages': samplePages(Cellar.mirror)}).recent.first, Cellar.mirror)!;
    await prepare(tester, physical: const Size(800, 400), dpr: 1);
    await show(tester, CustomPaint(size: const Size(800, 400), painter: _Line(account)));
    await tester.pump();
    final line = await pixels(tester);
    check(line, 'the page, against the house', const Rect.fromLTWH(176, 110, 280, 50));
    check(line, 'the page, how deep they have won', const Rect.fromLTWH(176, 172, 380, 42));
    check(line, 'the page, how well they know each other', const Rect.fromLTWH(176, 220, 560, 38));
    verdict();
  });

  testWidgets('the boards of the options with the light up', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await show(tester, Hero3(child: OptionsScreen(value: const OptionsData(light: Ledger.brightest), onChanged: (_) {}, onBack: nop, onResetHints: nop)));
    await settle(tester, 1800);
    final shot = await pixels(tester), floor = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    for (final e in find.byType(WorkedText).evaluate()) {
      final r = onScreen(e.renderObject! as RenderBox), w = e.widget as WorkedText;
      if (r.bottom < floor - 30) check(shot, 'options by day, "${w.text}"', r, pale: w.text == Rotulo.opcoes);
    }
    verdict();
  });
}

class _Line extends CustomPainter {
  final HouseAccount account;
  _Line(this.account);

  @override
  void paint(Canvas canvas, Size size) {
    paintPaper(canvas, Offset.zero & size, seed: 520, age: .7, thickness: 3, shadow: false);
    account.paint(canvas, 100);
  }

  @override
  bool shouldRepaint(_Line old) => false;
}
