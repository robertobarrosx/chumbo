import 'dart:io';
import 'dart:ui' as ui;

import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/ui/deck.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';

typedef Side = ({String name, Map<String, int> wins, int best, int? draw});

Map<String, Object?> page(Side a, Side b, {int holder = 0, int streak = 1, bool owed = true, String at = '2026-12-24T22:10:00'}) => {
  'people': [
    for (final p in [a, b]) {'name': p.name, 'wins': p.wins, 'best': p.best, 'draw': ?p.draw},
  ],
  'holder': holder,
  'streak': streak,
  'owed': owed,
  'mode': 'classic',
  'blow': 'rival',
  'at': at,
};

/// Every kind of page there can be: long names, big and tiny scores, nobody
/// drew, nothing owed, and enough pairs to overflow the belt.
Ledger busy([int more = 0]) => Ledger.fromJson({
  'pages': [
    page((name: 'Brasa', wins: {'classic': 4, 'quick': 2, 'chaos': 1}, best: 4, draw: 231), (name: 'Cinza', wins: {'classic': 3, 'chaos': 2}, best: 2, draw: 287), streak: 3),
    page((name: 'Wanderleia', wins: {'classic': 9, 'quick': 6, 'bluff': 5, 'chaos': 4, 'wager': 1}, best: 6, draw: 1204), (name: 'Maximilian', wins: {'classic': 14, 'bluff': 13, 'wager': 12}, best: 11, draw: 198), holder: 1, streak: 11),
    page((name: 'Zé', wins: {'wager': 1}, best: 1, draw: null), (name: 'Jú', wins: {}, best: 0, draw: null), at: '2026-03-05T01:00:00'),
    page((name: 'Limão', wins: {'bluff': 13}, best: 5, draw: 310), (name: 'Sal', wins: {'quick': 8}, best: 2, draw: null), owed: false, streak: 2),
    for (var i = 0; i < more; i++) page((name: 'Par $i', wins: {'classic': i + 1}, best: 1, draw: null), (name: 'Ímpar $i', wins: {'quick': 2}, best: 2, draw: null)),
  ],
});

ui.Image? _spent;
Future<void> loadCapsule(WidgetTester tester) => tester.runAsync(() async {
  final f = File('assets/img/shell_live_spent.webp');
  if (_spent != null || !f.existsSync()) return;
  _spent = (await (await ui.instantiateImageCodec(await f.readAsBytes())).getNextFrame()).image;
});

/// The way an app holds it: the ledger changes under the screen.
class Desk extends StatefulWidget {
  final Ledger ledger;
  final void Function(String, String)? onRematch;
  const Desk(this.ledger, {super.key, this.onRematch});

  @override
  State<Desk> createState() => DeskState();
}

class DeskState extends State<Desk> {
  int changes = 0;

  @override
  Widget build(BuildContext context) => LedgerScreen(ledger: widget.ledger, capsule: _spent, onBack: () {}, onChanged: () => setState(() => changes++), onRematch: widget.onRematch);
}

void main() {
  testWidgets('ledger: previews', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await loadCapsule(tester);
    Future<void> shot(String name, Ledger l, {int turns = 0, double wait = 1800}) async {
      await show(tester, Hero3(reading: true, child: Desk(key: ValueKey(name), l, onRematch: (_, _) {})));
      await settle(tester, wait.round());
      for (var i = 0; i < turns; i++) {
        await tester.dragFrom(const Offset(300, 400), const Offset(-240, 0));
        await settle(tester, 1100);
      }
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }

    await shot('ledger_1', busy());
    await shot('ledger_2', busy(), turns: 1);
    await shot('ledger_3', busy(), turns: 2);
    await shot('ledger_4', busy(12), turns: 3);
    await shot('ledger_blank', Ledger());
    // Halfway through a tear, and with the sheet already flying.
    await show(tester, Hero3(reading: true, child: Desk(key: const ValueKey('tear'), busy(), onRematch: (_, _) {})));
    await settle(tester, 1800);
    final g = await tester.startGesture(tester.getCenter(find.bySemanticsLabel(Rotulo.apagarPagina)));
    await settle(tester, 800);
    await snap(tester, 'ledger_tear');
    await settle(tester, 350);
    await snap(tester, 'ledger_torn');
    await g.up();
    await settle(tester, 1200);
    tester.view.physicalSize = short;
    await shot('ledger_short', busy(), turns: 1);
    await shot('ledger_blank_short', Ledger());
  });

  group('ledger', () {
    Future<DeskState> open(WidgetTester tester, Ledger l, {void Function(String, String)? onRematch}) async {
      await prepare(tester);
      await show(tester, Desk(l, onRematch: onRematch));
      await settle(tester, 1200);
      return tester.state<DeskState>(find.byType(Desk));
    }

    // Pages at the sides are not read aloud, so there is only ever one.
    Finder erase() => find.bySemanticsLabel(Rotulo.apagarPagina);
    int at(WidgetTester tester) => tester.widget<Deck>(find.byType(Deck)).index;

    testWidgets('a thumb lifted before 0.9 s changes nothing', (tester) async {
      final l = busy(), desk = await open(tester, l);
      final g = await tester.startGesture(tester.getCenter(erase()));
      await settle(tester, 850);
      await g.up();
      await settle(tester, 1500);
      expect(l.recent, hasLength(4));
      expect(desk.changes, 0);
    });

    testWidgets('a second go starts from scratch', (tester) async {
      final l = busy();
      await open(tester, l);
      final first = await tester.startGesture(tester.getCenter(erase()));
      await settle(tester, 850);
      await first.up();
      await tester.pump(const Duration(milliseconds: 20));
      final again = await tester.startGesture(tester.getCenter(erase()));
      await settle(tester, 850);
      await again.up();
      await settle(tester, 1500);
      expect(l.recent, hasLength(4));
    });

    testWidgets('a slip lets go too', (tester) async {
      final l = busy();
      await open(tester, l);
      final g = await tester.startGesture(tester.getCenter(erase()));
      await settle(tester, 500);
      await g.moveBy(const Offset(0, -30));
      await settle(tester, 1500);
      await g.up();
      expect(l.recent, hasLength(4));
    });

    testWidgets('0.9 s tears out that page, once, and only that one', (tester) async {
      final l = busy(), desk = await open(tester, l);
      await tester.dragFrom(const Offset(300, 400), const Offset(-240, 0));
      await settle(tester, 1100);
      expect(at(tester), 1);
      final g = await tester.startGesture(tester.getCenter(erase()));
      await settle(tester, 1000);
      await g.up();
      await settle(tester, 1500);
      expect([for (final p in l.recent) p.people[0].name], ['Brasa', 'Zé', 'Limão']);
      expect(desk.changes, 1);
      expect(at(tester), 1);
    });

    testWidgets('tearing them all leaves the invitation', (tester) async {
      final l = busy(), desk = await open(tester, l);
      for (var i = 0; i < 4; i++) {
        final g = await tester.startGesture(tester.getCenter(erase()));
        await settle(tester, 1000);
        await g.up();
        await settle(tester, 1500);
      }
      expect(l.recent, isEmpty);
      expect(desk.changes, 4);
      expect(find.bySemanticsLabel(RegExp(Rotulo.cadernetaVazia)), findsOneWidget);
      expect(find.byType(Belt), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the rematch names the pair; no claim, no button', (tester) async {
      final asked = <(String, String)>[], l = busy();
      await open(tester, l, onRematch: (a, b) => asked.add((a, b)));
      await tester.tap(find.bySemanticsLabel(Rotulo.revanche));
      await settle(tester, 200);
      expect(asked, [('Brasa', 'Cinza')]);
      await show(tester, Desk(Ledger.fromJson({'pages': [busy().recent[3].toJson()]}), key: const ValueKey('calm'), onRematch: (_, _) {}));
      await settle(tester, 1200);
      expect(find.bySemanticsLabel(Rotulo.revanche), findsNothing);
    });
  });
}
