import 'package:chumbo/content/carta_de_voces.dart';
import 'package:chumbo/content/cartas.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/own_reader.dart';
import 'package:chumbo/ui/worked.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'drawer_test.dart' show drawer;
import 'kit.dart';
import 'own_drawer_test.dart' show read, theirs;
import 'own_things_test.dart' show loadOwn;
import 'own_writer_test.dart' show Desk;

void main() {
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = LetterArt.inside = null);

  testWidgets('the newest first, both sheets of it and when it was; then the older ones', (tester) async {
    for (final (size, dpr, padding, textScale) in const [(phone, 3.0, EdgeInsets.zero, 1.0), (short, 3.375, EdgeInsets.zero, 1.0), (short, 3.375, EdgeInsets.only(top: 24, bottom: 16), 1.5), (Size(800, 1280), 1.0, EdgeInsets.zero, 1.0)]) {
      await prepare(tester, physical: size, dpr: dpr, sharp: false);
      final it = Desk(tester, drawer(5, after: 1, a: 'Ana', b: 'Beto', kept: read), padding: padding, textScale: textScale, bare: true), view = tester.view.physicalSize / tester.view.devicePixelRatio;
      await it.open();
      final bundle = find.bySemanticsLabel(CartaDeVoces.maco(3));
      await tester.tap(bundle);
      await settle(tester, 1200);
      expect(tester.takeException(), isNull);
      Finder says(String s) => find.bySemanticsLabel(RegExp(RegExp.escape(s)));
      // Who wrote what does not depend on who sat where, and each is told to whom it was for.
      expect(says('12 de setembro Para Beto, Da próxima vez quem lava a louça é você, e eu escolho a música. Ana'), findsOneWidget);
      expect(says('12 de setembro Para Ana, Você riu primeiro. Eu vi. Beto'), findsOneWidget);
      expect(says(CartaDeVoces.datas('12 de setembro', '30 de dezembro')), findsOneWidget);
      Rect sheet(String line) => tester.getRect(find.byWidgetPredicate((w) => w is LetterSheet && w.letter.body.startsWith(line)));
      final a = sheet('Da próxima'), b = sheet('Você riu'), dates = tester.getRect(find.byWidgetPredicate((w) => w is WorkedText && w.text.contains('12 de setembro')));
      expect(a.bottom, lessThan(b.top));
      expect(b.bottom, lessThan(dates.top));
      final belt = tester.getRect(find.descendant(of: find.byType(OwnReader), matching: find.byType(Belt)));
      expect(dates.bottom, lessThan(belt.top));
      expect(belt.bottom, lessThan(view.height - padding.bottom));
      expect(a.left, greaterThanOrEqualTo(0));
      expect(a.right, lessThanOrEqualTo(view.width));
      for (final (line, from, to) in [('Sinto sua falta', '2 de março', '13 de junho'), ('Oi.', '24 de dezembro', dataDaCarta(DateTime(2026, 2)))]) {
        await tester.drag(find.byType(Deck).last, Offset(-view.width * .7, 0));
        await settle(tester, 1000);
        expect(sheet(line).center.dx, closeTo(view.width / 2, 2), reason: line);
        expect(says(CartaDeVoces.datas(from, to)), findsOneWidget, reason: '$from $to');
      }
      // A touch puts it back, and so does the way out.
      for (final leave in <Future<void> Function()>[() => tester.tapAt(Offset(view.width / 2, view.height * .4)), () async => expect(it.screen.back(), isTrue)]) {
        await leave();
        await settle(tester, 900);
        expect(find.byType(OwnReader), findsNothing);
        expect(find.byType(DrawerInside), findsOneWidget);
        await tester.tap(bundle);
        await settle(tester, 1200);
        expect(find.byType(OwnReader), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('one that was read on the day it was written', (tester) async {
    await prepare(tester, sharp: false);
    final it = Desk(tester, drawer(5, after: 1, a: 'Ana', b: 'Beto', kept: [theirs('Oi.', 'Oi, você.', at: '2026-12-31T00:20:00', wait: 0, read: '2026-12-31T22:00:00')]), bare: true);
    await it.open();
    await tester.tap(find.bySemanticsLabel(CartaDeVoces.maco(1)));
    await settle(tester, 1200);
    expect(find.bySemanticsLabel(RegExp(CartaDeVoces.datas('31 de dezembro', '31 de dezembro'))), findsOneWidget);
    // There is nothing to its side.
    expect(find.descendant(of: find.byType(OwnReader), matching: find.byType(Belt)), findsNothing);
  });

  testWidgets('what they have read: previews', (tester) async {
    for (final (size, dpr, tag, kept, a, b) in const [(phone, 3.0, '', 3, 'Ana', 'Beto'), (short, 3.375, '_short', 1, 'Wanderleia', 'Maximilian'), (Size(800, 1280), 1.0, '_wide', 3, 'Ana', 'Beto')]) {
      await prepare(tester, physical: size, dpr: dpr);
      await loadHero(tester);
      await loadOwn(tester);
      final it = Desk(tester, drawer(tag == '' ? 7 : 4, after: 1, a: a, b: b, kept: read.take(kept).toList()));
      await it.open();
      await settle(tester, 900);
      await tester.tap(find.bySemanticsLabel(CartaDeVoces.maco(kept)));
      await tester.pump();
      for (final (ms, name) in const [(250, '1'), (200, '2'), (200, '3'), (500, '4')]) {
        await settle(tester, ms);
        await snap(tester, 'v10_r_$name$tag');
        expect(tester.takeException(), isNull);
      }
      if (kept > 1) {
        await tester.drag(find.byType(Deck).last, Offset(-size.width / dpr * .7, 0));
        await settle(tester, 150);
        await snap(tester, 'v10_r_5$tag');
        await settle(tester, 900);
        await snap(tester, 'v10_r_6$tag');
      }
      await tester.tapAt(Offset(size.width / dpr / 2, size.height / dpr * .4));
      await tester.pump();
      await settle(tester, 250);
      await snap(tester, 'v10_r_7$tag');
      await settle(tester, 900);
      expect(find.byType(Deck).hitTestable(), findsNothing);
    }
  });
}
