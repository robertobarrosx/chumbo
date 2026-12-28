import 'package:chumbo/app/sample_pages.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/rules.dart';
import 'package:chumbo/ui/bakery.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/screens/cold_stub.dart';
import 'package:chumbo/ui/screens/house_account.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:chumbo/ui/surfaces.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'screen_ledger_test.dart' show loadCapsule;
import 'type_kit.dart';

/// What the cellar leaves on the ledger: how far down a pair has won, on its page, and
/// the candle that only burns for people who have won at the bottom.
void main() {
  final type = TypeAudit()..listen();
  void nop() {}

  Ledger night(Cellar best, {Cellar? open}) => Ledger.fromJson({'pages': samplePages(best), 'cellar': (open ?? best).name, 'matches': 9, 'opened': 2});

  Widget book(Ledger l) => LedgerScreen(ledger: l, onBack: nop, onChanged: nop, onRematch: (_, _) {});

  testWidgets('the stairs on a page: how they look, small and large, one step at a time', (tester) async {
    await prepare(tester, physical: const Size(2480, 860), dpr: 1);
    await show(
      tester,
      CustomPaint(
        size: const Size(2480, 860),
        painter: _Sheet((c) {
          for (final s in Cellar.values) {
            final open = Cellar.values[(s.index + 2).clamp(0, 7)];
            printStairs(c, Offset(150 + s.index * 310, 150), 61, won: s, open: open);
            printStairs(c, Offset(160 + s.index * 310, 520), 150, won: s, open: open);
          }
        }),
      ),
    );
    await tester.pump();
    await snap(tester, 'v8_stairs');
  });

  testWidgets('the ledger: how deep they have been, on every phone', (tester) async {
    for (final (name, size, best, turns) in const [
      ('v8_ledger', phone, Cellar.mirror, 0),
      ('v8_ledger_alone', phone, Cellar.mirror, 1),
      ('v8_ledger_bottom', phone, Cellar.bottom, 0),
      ('v8_ledger_short', short, Cellar.mirror, 0),
      ('v8_ledger_alone_short', short, Cellar.door, 1),
      ('v8_ledger_bottom_short', short, Cellar.bottom, 0),
    ]) {
      await prepare(tester, physical: size);
      await loadHero(tester);
      await loadCapsule(tester);
      await show(tester, Hero3(reading: true, child: KeyedSubtree(key: ValueKey(name), child: book(night(best)))));
      await settle(tester, 1800);
      for (var i = 0; i < turns; i++) {
        await tester.dragFrom(const Offset(300, 300), const Offset(-240, 0));
        await settle(tester, 1100);
      }
      if (best == Cellar.bottom) {
        await tester.tap(find.byType(ColdStub));
        await settle(tester, 700);
      }
      await snap(tester, name);
      expect(tester.takeException(), isNull);
      expect(type.under(onTable), everyElement(endsWith(Rotulo.jogo)), reason: name);
    }
  });

  testWidgets('the ledger: how deep they have been, by ear', (tester) async {
    await prepare(tester, sharp: false);
    await show(tester, book(night(Cellar.mirror)));
    await settle(tester, 1500);
    expect(find.bySemanticsLabel(RegExp('${Rotulo.contraACasa}: 9 a 14\\. Venceram no degrau 4: O espelho\\.')), findsOneWidget);
    // One that never beat the house has nothing to show for it.
    await show(tester, KeyedSubtree(key: UniqueKey(), child: book(Ledger.fromJson({'pages': [samplePages(Cellar.door)[1]..remove('houseBest')..['houseWon'] = 0]}))));
    await settle(tester, 1500);
    expect(find.bySemanticsLabel(RegExp('${Rotulo.contraACasa}: 0 a 5\\.')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Venceram')), findsNothing);
  });

  testWidgets('the candle of the bottom: only for who has been there, and it answers', (tester) async {
    final heard = <String>[];
    UiSounds.onSound = (name, _) => heard.add(name);
    addTearDown(() => UiSounds.onSound = null);
    await prepare(tester, sharp: false);
    await show(tester, book(night(Cellar.greed)));
    await settle(tester, 1500);
    expect(find.byType(ColdStub), findsNothing);

    await show(tester, KeyedSubtree(key: UniqueKey(), child: book(night(Cellar.bottom))));
    await settle(tester, 1500);
    final stub = tester.getRect(find.byType(ColdStub)), unit = tester.view.physicalSize.width / tester.view.devicePixelRatio / 1000;
    expect(stub.shortestSide / unit, greaterThanOrEqualTo(116));
    expect(tester.getRect(find.byType(Belt)).right, lessThan(stub.left + 20 * unit), reason: 'the studs of the pages keep clear of it');
    expect(find.bySemanticsLabel(Rotulo.chamaDoFundo), findsOneWidget);
    int papers() => find.descendant(of: find.byType(ColdStub), matching: find.byType(Baked)).evaluate().length;
    expect(papers(), 0);
    await tester.tap(find.byType(ColdStub));
    await settle(tester, 800);
    expect(heard, contains('blue_lit'));
    expect(papers(), 1);
    await settle(tester, 3600);
    expect(papers(), 0, reason: 'the note does not stay in the way');
    expect(tester.takeException(), isNull);
  });
}

class _Sheet extends CustomPainter {
  final void Function(Canvas c) draw;
  _Sheet(this.draw);

  @override
  void paint(Canvas canvas, Size size) {
    paintPaper(canvas, Offset.zero & size, seed: 5, age: .7, shadow: false);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}
