import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:chumbo/content/carta_de_voces.dart';
import 'package:chumbo/content/cartas.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/game/letters.dart';
import 'package:chumbo/ui/letters/debt_slips.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/screens/ledger_screen.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'kit.dart';
import 'screen_ledger_test.dart' show loadCapsule, page;
import 'type_kit.dart';

typedef Owing = ({int who, String what, int times});

Map<String, Object?> debt(Owing d) => {'who': d.who, 'what': d.what, 'times': d.times, 'at': '2026-12-24T22:10:00'};

/// A ledger with [opened] letters read, [matches] played since the last one, and
/// a pair with [debts] and [house] matches (won, lost, asked, in tune).
Ledger drawer(int opened, {int after = 0, List<Owing> debts = const [], List<int>? house, bool duels = true, bool claim = true, int pairs = 2, String a = 'Brasa', String b = 'Cinza', Map<String, Object?>? own, List<Map<String, Object?>> kept = const []}) => Ledger.fromJson({
  'opened': opened,
  'openedAt': opened == 0 ? 0 : Gift.values[opened - 1].after,
  'matches': (opened == 0 ? 0 : Gift.values[opened - 1].after) + after,
  'night': '2026-12-24T23:10:00',
  'pages': [
    if (pairs > 0) {
      ...page(
        (name: a, wins: duels ? {'classic': 4, 'quick': 2, 'chaos': 1} : {}, best: duels ? 4 : 0, draw: duels ? 231 : null),
        (name: b, wins: duels ? {'classic': 3, 'chaos': 2} : {}, best: duels ? 2 : 0, draw: duels ? 287 : null),
        streak: duels ? 3 : 0,
        owed: duels && claim,
      ),
      'debts': [for (final d in debts) debt(d)],
      if (house case [final won, final lost, final asked, final tuned]) ...{'houseWon': won, 'houseLost': lost, 'asked': asked, 'inTune': tuned},
      'own': ?own,
      if (kept.isNotEmpty) 'kept': kept,
    },
    if (pairs > 1) page((name: 'Zé', wins: {'wager': 1}, best: 1, draw: null), (name: 'Jú', wins: {}, best: 0, draw: null)),
  ],
});

const one = (who: 0, what: 'lavar a louça', times: 1), two = (who: 1, what: 'passar o café', times: 2), three = (who: 0, what: 'encher as garrafas de água', times: 1), four = (who: 1, what: 'escolher o filme', times: 1);

/// The way the app holds it.
class Shelf extends StatefulWidget {
  final Ledger ledger;
  final bool tap;
  final ui.Image? Function(Gift)? picture;
  const Shelf(this.ledger, {super.key, this.tap = false, this.picture});

  @override
  State<Shelf> createState() => ShelfState();
}

class ShelfState extends State<Shelf> {
  final screen = GlobalKey<LedgerScreenState>();
  int changes = 0, left = 0;

  @override
  Widget build(BuildContext context) => LedgerScreen(
    key: screen,
    ledger: widget.ledger,
    capsule: null,
    picture: widget.picture,
    tapToPay: widget.tap,
    onBack: () => left++,
    onChanged: () => setState(() => changes++),
    onRematch: (_, _) {},
  );
}

Future<void> loadLetters(WidgetTester tester) async {
  LetterArt.seal = await picture(tester, 'seal');
  LetterArt.envelope = await picture(tester, 'env');
  LetterArt.paper = await picture(tester, 'letter_paper');
  LetterArt.pencil = await picture(tester, 'pencil_stub');
}

void main() {
  final type = TypeAudit()..listen();
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = null);

  Finder front() => find.byType(DrawerFront);

  testWidgets('drawer: previews', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await loadCapsule(tester);
    await loadLetters(tester);
    final vest = await picture(tester, 'item_vest'), watch = await picture(tester, 'item_watch');
    ui.Image? sprite(Gift g) => switch (g) { Gift.vest => vest, Gift.watch => watch, _ => null };
    Future<void> shot(String name, Ledger l, {bool open = true, Gift? read, int more = 0}) async {
      await show(tester, Hero3(reading: true, child: Shelf(key: ValueKey(name), l, picture: sprite)));
      await settle(tester, 1800);
      if (open) {
        await tester.tap(front());
        await settle(tester, 1000 + more);
      }
      if (read != null) {
        final at = tester.getRect(find.bySemanticsLabel(RegExp(read.carta.assinatura)));
        await tester.tapAt(at.bottomCenter.translate(0, -12));
        await settle(tester, 900);
      }
      await snap(tester, name);
      expect(tester.takeException(), isNull);
    }

    await shot('v7_drawer_shut', drawer(3, after: 1, debts: const [one, two], house: const [3, 5, 9, 7]), open: false);
    await shot('v7_drawer_stuck', drawer(0, pairs: 1), open: false);
    await shot('v7_drawer_first', drawer(0, after: 1));
    await shot('v7_drawer_2', drawer(2));
    await shot('v7_drawer_5', drawer(5, after: 5));
    await shot('v7_drawer_6', drawer(6, after: 2));
    await shot('v7_drawer_7', drawer(7), more: 4200);
    await shot('v7_drawer_read', drawer(3), read: Gift.vest);
    tester.view.physicalSize = short;
    await shot('v7_drawer_5_short', drawer(5, after: 5));
    await shot('v7_drawer_6_short', drawer(6, after: 2));
    await shot('v7_drawer_7_short', drawer(7), more: 4200);
    await shot('v7_drawer_read_short', drawer(6, after: 1), read: Gift.house);
    await shot('v7_drawer_shut_short', drawer(3, after: 1, debts: const [one, two], house: const [3, 5, 9, 7]), open: false);
  });

  // Where the thumb goes on slip [i], in the order they lie.
  Finder slip(String what) => find.bySemanticsLabel(RegExp('$what.*${Rotulo.pagou}'));
  Offset thumb(WidgetTester tester, String what) => tester.getRect(slip(what)).centerRight - const Offset(24, 0);

  testWidgets('debts: previews', (tester) async {
    await prepare(tester);
    await loadHero(tester);
    await loadCapsule(tester);
    await loadLetters(tester);
    Future<void> put(String name, Ledger l, {bool tap = false}) async {
      await show(tester, Hero3(reading: true, child: Shelf(key: ValueKey(name), l, tap: tap)));
      await settle(tester, 1800);
    }

    final l = drawer(4, after: 1, debts: const [two, one, three, four]);
    await put('debts', l);
    await snap(tester, 'v7_debts');
    final g = await tester.startGesture(thumb(tester, two.what));
    await settle(tester, 700);
    await snap(tester, 'v7_debts_line');
    await settle(tester, 450);
    await snap(tester, 'v7_debts_stamp');
    await settle(tester, 750);
    await snap(tester, 'v7_debts_fall');
    await g.up();
    await settle(tester, 900);
    await snap(tester, 'v7_debts_after');
    expect(tester.takeException(), isNull);

    await put('last', drawer(2, after: 1, debts: const [one], claim: false));
    final last = await tester.startGesture(thumb(tester, one.what));
    await settle(tester, 1000);
    await last.up();
    await settle(tester, 2400);
    await snap(tester, 'v7_debts_none');
    await put('calm', drawer(3, after: 1));
    await snap(tester, 'v7_page_calm');
    await put('house', drawer(5, after: 1, duels: false, house: const [1, 3, 11, 4]));
    await snap(tester, 'v7_page_house');
    await put('house and duels', drawer(5, after: 1, claim: false, house: const [12, 9, 40, 22], debts: const [three]));
    await snap(tester, 'v7_page_both');
    tester.view.physicalSize = short;
    await put('short', drawer(3, after: 1, debts: const [three, two, four]), tap: true);
    await snap(tester, 'v7_debts_short');
    expect(tester.takeException(), isNull);
  });

  /// The ledger the way the app shows it, without looking at it.
  Future<ShelfState> open(WidgetTester tester, Ledger l, {bool tap = false, Size size = phone, bool pull = false}) async {
    await prepare(tester, physical: size, sharp: false);
    await show(tester, Shelf(key: UniqueKey(), l, tap: tap));
    await settle(tester, 1200);
    if (pull) {
      await tester.tap(front());
      await settle(tester, 900);
    }
    return tester.state<ShelfState>(find.byType(Shelf));
  }

  Finder read(Gift g) => find.bySemanticsLabel('${g.carta.assinatura}. ${g.carta.presente}');
  Finder inHand() => find.byType(LetterReader);

  group('drawer', () {
    testWidgets('nobody has played: it does not give', (tester) async {
      final cues = <UiCue>[], shelf = await open(tester, drawer(0, pairs: 0));
      UiSounds.onCue = (c, _) => cues.add(c);
      addTearDown(() => UiSounds.onCue = null);
      expect(find.bySemanticsLabel('${Rotulo.gaveta}. ${Rotulo.gavetaVazia}'), findsOneWidget);
      await tester.tap(front());
      await settle(tester, 900);
      expect(find.byType(DrawerInside), findsNothing);
      expect(cues, contains(UiCue.blocked));
      expect(shelf.screen.currentState!.back(), isFalse);
    });

    testWidgets('it says what there is to wait for', (tester) async {
      // From the fifth letter to the sixth, whatever the calendar says.
      final wait = Gift.lawful.after - Gift.house.after;
      for (final (l, line) in [
        (drawer(0, after: 1), Rotulo.abreNaProxima),
        (drawer(5, pairs: 0), Rotulo.faltamPartidas(wait)),
        (drawer(5, pairs: 0, after: wait - 1), Rotulo.faltamPartidas(1)),
        (drawer(5, pairs: 0, after: wait), Rotulo.abreNaProxima),
        // Two people who have never written are told that they may.
        (drawer(5), CartaDeVoces.temPapel(wait)),
        (drawer(5, after: wait - 1), CartaDeVoces.temPapel(1)),
        (drawer(5, after: wait), CartaDeVoces.temPapel(0)),
        (drawer(7), CartaDeVoces.rodape),
        (drawer(7, pairs: 0), Rotulo.gavetaCompleta),
      ]) {
        await open(tester, l);
        expect(find.bySemanticsLabel('${Rotulo.gaveta}. $line'), findsOneWidget, reason: line);
      }
    });

    testWidgets('a sealed letter stays sealed', (tester) async {
      final cues = <UiCue>[];
      await open(tester, drawer(2, after: 2), pull: true);
      UiSounds.onCue = (c, _) => cues.add(c);
      addTearDown(() => UiSounds.onCue = null);
      final inside = tester.getRect(find.byType(DrawerInside)), k = inside.width / 1000, plan = DrawerPlan(inside.size / k, 2, tester.widget<DrawerInside>(find.byType(DrawerInside)).ours);
      await tester.tapAt(inside.topLeft + plan.next!.center * k);
      await settle(tester, 900);
      expect(cues, contains(UiCue.blocked));
      expect(inHand(), findsNothing);
      // Nor does it say what is in the ones to come.
      for (final g in Gift.values.skip(2)) {
        expect(find.bySemanticsLabel(RegExp(g.carta.presente)), findsNothing);
      }
    });

    testWidgets('back puts away the letter, then the drawer, then leaves', (tester) async {
      final shelf = await open(tester, drawer(3), pull: true), screen = shelf.screen.currentState!, stud = find.bySemanticsLabel(Rotulo.voltar);
      await tester.tapAt(tester.getRect(read(Gift.watch)).center);
      await settle(tester, 700);
      expect(tester.widget<LetterReader>(inHand()).gift, Gift.watch);
      expect(screen.back(), isTrue);
      await settle(tester, 700);
      expect(inHand(), findsNothing);
      expect(find.byType(DrawerInside), findsOneWidget);
      await tester.tap(stud);
      await settle(tester, 900);
      expect(find.byType(DrawerInside), findsNothing);
      expect(shelf.left, 0);
      expect(screen.back(), isFalse);
      await tester.tap(stud);
      await settle(tester, 200);
      expect(shelf.left, 1);
    });

    testWidgets('its front pushes it back too, and the page is where it was', (tester) async {
      await open(tester, drawer(3));
      await tester.dragFrom(const Offset(300, 400), const Offset(-240, 0));
      await settle(tester, 1100);
      final handle = tester.ensureSemantics();
      expect(find.semantics.byLabel(RegExp('^Zé 1')), findsOne);
      await tester.tap(front());
      await settle(tester, 900);
      // The table is out of reach meanwhile.
      expect(find.semantics.byLabel(RegExp('^Zé 1')), findsNothing);
      await tester.tap(front());
      await settle(tester, 900);
      expect(find.byType(DrawerInside), findsNothing);
      expect(find.semantics.byLabel(RegExp('^Zé 1')), findsOne);
      handle.dispose();
    });

    testWidgets('it may be pulled and pushed as fast as anybody likes', (tester) async {
      await open(tester, drawer(3, after: 1));
      // The title and the line on the front come back before they have gone.
      for (final ms in const [60, 120, 40, 200, 90, 30]) {
        await tester.tap(front(), warnIfMissed: false);
        await tester.pump(Duration(milliseconds: ms));
        expect(tester.takeException(), isNull, reason: '$ms ms');
      }
      await settle(tester, 1500);
      expect(tester.takeException(), isNull);
    });

    testWidgets('every letter can be taken by what shows of it', (tester) async {
      for (final size in const [phone, short]) {
        for (var n = 1; n <= 7; n++) {
          await open(tester, drawer(n), size: size, pull: true);
          for (var i = 0; i < n; i++) {
            final r = tester.getRect(read(Gift.values[i])), k = tester.getRect(find.byType(DrawerInside)).width / 1000;
            // Of the older ones the foot shows; put in order, the head.
            final at = n == 7 ? r.topCenter + Offset(0, 50 * k) : r.bottomCenter - Offset(0, 55 * k);
            await tester.tapAt(at);
            await settle(tester, 700);
            expect(tester.widget<LetterReader>(inHand()).gift, Gift.values[i], reason: 'letter ${i + 1} of $n on $size');
            await tester.tapAt(at);
            await settle(tester, 700);
            expect(inHand(), findsNothing);
          }
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('the first letters stay hidden until the last one asks for them', (tester) async {
      for (final size in const [phone, short]) {
        for (var n = 1; n <= 7; n++) {
          await open(tester, drawer(n), size: size, pull: true);
          final inside = tester.getSize(find.byType(DrawerInside)), plan = DrawerPlan(inside, n, tester.widget<DrawerInside>(find.byType(DrawerInside)).ours);
          Rect lie(int i, Rect part) {
            final s = plan.letters[i], from = part.topLeft - LetterSheet.size.center(Offset.zero);
            return (s.at + from * s.scale) & (part.size * s.scale);
          }

          final sheets = [for (var i = 0; i < n; i++) lie(i, Offset.zero & LetterSheet.size)];
          final caps = [for (var i = 0; i < math.min(n, 6); i++) lie(i, LetterPlan.of(LetterText.of(Gift.values[i]), LetterSheet.size).cap!)];
          // Newer ones lie on top of older ones.
          bool covered(int i) => sheets.skip(i + 1).any((s) => s.deflate(12).contains(caps[i].topLeft) && s.deflate(12).contains(caps[i].bottomRight));
          for (var i = 0; i < caps.length; i++) {
            expect(covered(i), n < 7 && i < n - 1, reason: 'letter ${i + 1} of $n on $size');
          }
          if (n < 7) continue;
          final last = LetterPlan.of(LetterText.of(Gift.owners, year: '24 de dezembro'), LetterSheet.size);
          final starts = [for (final (l, at) in last.lines) if (at.dx < LetterPlan.side + 1) (l.text.characters.first, lie(6, at & l.size))];
          expect([for (final (c, _) in starts) c].join(), 'VOLTEM');
          for (final (i, r) in caps.indexed) {
            expect(r.left, closeTo(caps.first.left, .01));
            if (i > 0) {
              expect(r.top, greaterThan(caps[i - 1].bottom));
              expect(sheets.skip(i + 1).any((s) => s.overlaps(r)), isFalse, reason: 'capital ${i + 1} on $size');
            }
          }
          expect(starts.first.$2.left, closeTo(caps.first.left, .01));
          expect(starts.first.$2.top, greaterThan(caps.last.bottom));
          expect(sheets.last.bottom, lessThan(inside.height));
          await tester.pumpWidget(const SizedBox());
        }
      }
    });
  });

  group('debts', () {
    Future<void> hold(WidgetTester tester, String what, int ms) async {
      final g = await tester.startGesture(thumb(tester, what));
      await settle(tester, ms);
      await g.up();
    }

    testWidgets('a thumb lifted before 0.9 s strikes nothing out', (tester) async {
      final l = drawer(2, debts: const [one]), shelf = await open(tester, l);
      for (var i = 0; i < 2; i++) {
        await hold(tester, one.what, 850);
        await settle(tester, 40);
      }
      await settle(tester, 1500);
      expect(l.recent.first.debts, hasLength(1));
      expect(shelf.changes, 0);
    });

    testWidgets('0.9 s strikes out that one, once', (tester) async {
      final l = drawer(2, debts: const [one, three]), shelf = await open(tester, l);
      await hold(tester, three.what, 2600);
      await settle(tester, 1500);
      expect([for (final d in l.recent.first.debts) d.what], [one.what]);
      expect(shelf.changes, 1);
      expect(slip(three.what), findsNothing);
      expect(slip(one.what), findsOneWidget);
      await hold(tester, one.what, 1000);
      await settle(tester, 2200);
      expect(l.recent.first.debts, isEmpty);
      expect(find.bySemanticsLabel(Rotulo.nadaEmAberto), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('what counts twice is struck out twice', (tester) async {
      final l = drawer(2, debts: const [two]);
      await open(tester, l);
      expect(slip('2 vezes: ${two.what}'), findsOneWidget);
      await hold(tester, two.what, 1000);
      await settle(tester, 2400);
      expect(l.recent.first.debts.single.times, 1);
      expect(slip('2 vezes'), findsNothing);
      await hold(tester, two.what, 1000);
      await settle(tester, 2400);
      expect(l.recent.first.debts, isEmpty);
    });

    testWidgets('leaving in the middle of the stamp does not lose it', (tester) async {
      final l = drawer(2, debts: const [one]);
      await open(tester, l);
      await hold(tester, one.what, 1200);
      await tester.pumpWidget(const SizedBox());
      expect(l.recent.first.debts, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with taps, one starts and another stops', (tester) async {
      final l = drawer(2, debts: const [one, two]);
      await open(tester, l, tap: true);
      expect(find.byType(DebtSlips), findsOneWidget);
      await tester.tapAt(thumb(tester, one.what));
      await settle(tester, 500);
      await tester.tapAt(thumb(tester, one.what));
      await settle(tester, 1500);
      expect(l.recent.first.debts, hasLength(2));
      await tester.tapAt(thumb(tester, one.what));
      await settle(tester, 2800);
      expect([for (final d in l.recent.first.debts) d.what], [two.what]);
    });

    testWidgets('all of them can be reached', (tester) async {
      for (final size in const [phone, short]) {
        final l = drawer(4, debts: const [one, two, three, four]);
        await open(tester, l, size: size);
        final seen = <String>{};
        for (var i = 0; i < 4; i++) {
          for (final d in const [one, two, three, four]) {
            if (slip(d.what).evaluate().isNotEmpty) seen.add(d.what);
          }
          await tester.tap(find.bySemanticsLabel(RegExp('^${Rotulo.emAberto}, ')));
          await settle(tester, 700);
        }
        expect(seen, hasLength(4), reason: '$size');
        // And paying brings in the ones that were waiting.
        for (var i = 0; i < 4; i++) {
          final d = const [one, two, three, four].firstWhere((d) => slip(d.what).evaluate().isNotEmpty);
          for (var n = 0; n < d.times; n++) {
            await hold(tester, d.what, 1000);
            await settle(tester, 2400);
          }
        }
        expect(l.recent.first.debts, isEmpty, reason: '$size');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('they turn up with the second letter, and never before', (tester) async {
      await open(tester, drawer(1));
      expect(find.byType(DebtSlips), findsNothing);
      await open(tester, drawer(2, debts: const [one]));
      expect(find.byType(DebtSlips), findsOneWidget);
    });
  });

  testWidgets('type: large enough and nothing cut', (tester) async {
    for (final size in const [phone, short]) {
      await prepare(tester, physical: size, dpr: size.width / 1000, sharp: false);
      for (final l in [
        drawer(0, pairs: 1),
        drawer(1, after: 1),
        drawer(4, after: 1, debts: const [two, one, three, four], house: const [12, 9, 40, 22]),
        drawer(5, duels: false, house: const [1, 3, 11, 4], debts: const [three]),
        drawer(7, claim: false, house: const [3, 5, 9, 7]),
      ]) {
        await show(tester, Shelf(l, key: ValueKey((size, l))));
        await settle(tester, 1200);
        expect(tester.takeException(), isNull);
      }
      expect(type.under(onTable), isEmpty, reason: '$size');
    }
  });
}
