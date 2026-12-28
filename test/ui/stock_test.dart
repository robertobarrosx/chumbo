import 'dart:ui' as ui;

import 'package:chumbo/app/options.dart';
import 'package:chumbo/content/roteiro.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/stage/assets.dart';
import 'package:chumbo/stage/stock_view.dart';
import 'package:chumbo/stage/tacks.dart';
import 'package:chumbo/ui/hud/end_bill.dart';
import 'package:chumbo/ui/hud/seat_result.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'screen_ledger_test.dart' show busy;
import 'type_kit.dart';

/// The stock of the gun from close by, the way there, and the bill a tack comes from.
Ledger stocked(int n) {
  final all = [for (final l in apelidos.values) ...l], l = Ledger();
  for (var i = 0; i < n; i++) {
    l.nail(all[i], 'Uma razão que cabe em duas linhas sem apertar ninguém, e nem uma palavra a mais.', who: i % 5 == 4 ? const [] : (i.isEven ? const ['Wanderleia'] : const ['Wanderleia', 'Maximilian']), at: DateTime(2026, 12, 1 + i % 28, 22));
  }
  l.drove();
  return l;
}

void main() {
  final audit = TypeAudit()..listen();
  void nop() {}

  Future<(ui.Image, ui.Image)> plank() async {
    Future<ui.Image> one() => (ui.PictureRecorder()..let((r) => Canvas(r).drawPaint(Paint()..color = const Color(0xFF402010)))).endRecording().toImage(4, 4);
    return (await one(), await one());
  }

  Future<StockPlan> open(WidgetTester tester, Ledger l, Size size, {double textScale = 1, EdgeInsets padding = EdgeInsets.zero}) async {
    await prepare(tester, physical: size, sharp: false);
    final wood = (await tester.runAsync(plank))!;
    await show(tester, StockScreen(assets: GameAssets(), ledger: l, wood: wood, onBack: nop), textScale: textScale, padding: padding);
    await settle(tester, 1500);
    expect(tester.takeException(), isNull);
    final mq = tester.view.physicalSize / tester.view.devicePixelRatio, k = mq.width / 1000 < mq.height / 1700 ? mq.width / 1000 : mq.height / 1700;
    return StockPlan(mq / k, padding / k);
  }

  Set<String> read(WidgetTester tester) => {for (final w in tester.widgetList<WorkedText>(find.byType(WorkedText))) w.text};

  for (final (what, size) in const [('phone', phone), ('short', short), ('tall', tall)]) {
    testWidgets('every tack can be read, on a $what', (tester) async {
      final l = stocked(totalDeApelidos - 2);
      final plan = await open(tester, l, size), k = tester.getSize(find.byType(StockScreen)).width / (plan.tag.center.dx * 2);
      expect(read(tester), contains(Rotulo.tachas(l.tacks.length)));
      final g = await tester.startGesture(plan.screen(tackPlaces.first) * k);
      for (final (i, at) in tackPlaces.indexed) {
        final to = plan.screen(at);
        expect(to.dy, inInclusiveRange(plan.under - 10, plan.tag.top - 20), reason: 'the place $i is under something');
        expect(to.dx, inInclusiveRange(plan.tag.center.dx - 500 + 14, plan.tag.center.dx + 500 - 14), reason: 'the place $i is off the screen');
        await g.moveTo(to * k);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        final said = read(tester);
        i < l.tacks.length ? expect(said, containsAll([l.tacks[i].name, l.tacks[i].why])) : expect(said, contains(Rotulo.lugarVago));
      }
      await g.up();
      expect(tester.takeException(), isNull);
      expect(audit.under(least), isEmpty);
    });
  }

  testWidgets('nothing sticks out with big letters, a notch and a bar', (tester) async {
    for (final n in [0, 1, 82]) {
      await open(tester, stocked(n), short, textScale: 1.3, padding: const EdgeInsets.only(top: 40, bottom: 24));
      expect(read(tester), contains(n == 0 ? Rotulo.coronhaVazia : Rotulo.passeODedo));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the nicknames of the house are counted once it lets people in', (tester) async {
    await open(tester, stocked(3), phone);
    expect(read(tester), isNot(contains(Raridade.dupla.nome)));
    await tester.pumpWidget(const SizedBox());
    await open(tester, stocked(3)..[Option.openDrawer] = true, phone);
    expect(read(tester), contains(Raridade.dupla.nome));
  });

  testWidgets('the way there is in the ledger, and not where nobody gave one', (tester) async {
    var went = 0;
    final brass = await picture(tester, 'tack');
    await prepare(tester, sharp: false);
    await show(tester, LedgerScreen(ledger: busy(), onBack: nop, onChanged: nop, tack: brass, onStock: () => went++));
    await settle(tester, 2000);
    await tester.tap(find.bySemanticsLabel(Rotulo.coronha));
    await settle(tester, 400);
    expect(went, 1);
    await show(tester, LedgerScreen(ledger: busy(), onBack: nop, onChanged: nop));
    await settle(tester, 1000);
    expect(find.bySemanticsLabel(Rotulo.coronha), findsNothing);
  });

  testWidgets('a new nickname comes with its tack, and the longest ones still fit', (tester) async {
    final brass = await picture(tester, 'tack');
    final all = [for (final l in apelidos.values) ...l]..sort((a, b) => b.length.compareTo(a.length));
    await prepare(tester, sharp: false);
    for (final name in all.take(6)) {
      await show(tester, Center(
        child: SizedBox(
          width: 1000,
          height: 2000,
          child: FittedBox(
            child: SeatResult(
              key: ValueKey(name),
              won: true,
              verdict: Rotulo.venceu,
              blow: 'Você apagou a última. Eu vi a sua cara.',
              title: name,
              reason: 'Fez mais estrago e pagou a conta assim mesmo.',
              tack: brass,
              me: 'Wanderleia',
              rival: 'Maximilian',
              myScore: 7,
              rivalScore: 5,
              onLeaveStart: nop,
              onLeaveCancel: nop,
            ),
          ),
        ),
      ));
      await settle(tester, 1800);
      expect(tester.takeException(), isNull, reason: name);
      expect(find.byType(RawImage), brass == null ? findsNothing : findsWidgets);
      final text = tester.widget<WorkedText>(find.byWidgetPredicate((w) => w is WorkedText && w.text == name));
      expect(text.maxWidth, lessThan(tester.widget<Nickname>(find.byType(Nickname)).maxWidth));
    }
  });
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}
