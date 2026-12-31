import 'dart:math' as math;

import 'package:chumbo/content/carta_de_voces.dart';
import 'package:chumbo/content/rotulos.dart';
import 'package:chumbo/game/ledger.dart';
import 'package:chumbo/ui/letters/drawer.dart';
import 'package:chumbo/ui/letters/envelope.dart';
import 'package:chumbo/ui/letters/letter_sheet.dart';
import 'package:chumbo/ui/letters/own_writer.dart';
import 'package:chumbo/ui/sounds.dart';
import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import 'drawer_test.dart' show Shelf, ShelfState, drawer, loadLetters;
import 'kit.dart';

/// One that two people wrote to each other.
Map<String, Object?> theirs(String a, String b, {String at = '2026-12-24T23:10:00', int wait = 9, String? read}) => {
  'lines': [a, b],
  'at': at,
  if (wait > 0) 'wait': wait,
  'read': ?read,
};

final sealed = theirs('Volta logo.', 'Eu ia escrever uma coisa bonita, mas você está de olho fechado e rindo. Já é bonito assim.');
final read = [
  theirs('Da próxima vez quem lava a louça é você, e eu escolho a música.', 'Você riu primeiro. Eu vi.', at: '2026-09-12T22:00:00', wait: 0, read: '2026-12-30T23:00:00'),
  theirs('Sinto sua falta até quando você está aqui.', 'Obrigada por ficar.', at: '2026-03-02T22:00:00', wait: 0, read: '2026-06-13T23:00:00'),
  theirs('Oi.', 'Oi, você.', at: '2025-12-24T22:00:00', wait: 0, read: '2026-02-01T23:00:00'),
];

const tablet = Size(800, 1280);

void main() {
  tearDown(() => LetterArt.seal = LetterArt.envelope = LetterArt.paper = LetterArt.pencil = null);

  Future<ShelfState> open(WidgetTester tester, Ledger l, {Size size = phone, double dpr = 3, EdgeInsets padding = EdgeInsets.zero}) async {
    await prepare(tester, physical: size, dpr: dpr, sharp: false);
    await show(tester, Shelf(key: UniqueKey(), l), padding: padding);
    await settle(tester, 700);
    await tester.tap(find.byType(DrawerFront));
    await settle(tester, 800);
    return tester.state<ShelfState>(find.byType(Shelf));
  }

  DrawerInside inside(WidgetTester tester) => tester.widget<DrawerInside>(find.byType(DrawerInside));
  Finder of(Theirs it) => find.bySemanticsLabel(switch (it) {
    Theirs.blank => CartaDeVoces.folha,
    Theirs.parcel => RegExp('^Brasa e Cinza'),
    Theirs.bundle => RegExp(r'^(Uma|\d+) cartas? de vocês'),
  });

  /// What each state of a pair has in the drawer.
  final states = <(String, Map<String, Object?>?, List<Map<String, Object?>>, List<Theirs>)>[
    ('blank', null, const [], const [Theirs.blank]),
    ('blank and read', null, read, const [Theirs.blank, Theirs.bundle]),
    ('sealed', sealed, const [], const [Theirs.parcel]),
    ('sealed and read', sealed, read, const [Theirs.parcel, Theirs.bundle]),
  ];

  testWidgets('each of theirs can be reached, and is nowhere in the way', (tester) async {
    for (final (size, dpr, padding) in const [(phone, 3.0, EdgeInsets.zero), (short, 3.375, EdgeInsets.zero), (tablet, 1.0, EdgeInsets.zero), (short, 3.375, EdgeInsets.only(top: 24, bottom: 16))]) {
      for (var n = 1; n <= 7; n++) {
        for (final (name, own, kept, there) in states) {
          await open(tester, drawer(n, after: 1, own: own, kept: kept), size: size, dpr: dpr, padding: padding);
          final why = '$name, $n open, on $size $padding', it = inside(tester), box = tester.getRect(find.byType(DrawerInside)), k = box.width / it.size.width, plan = DrawerPlan(it.size, n, it.ours);
          bool hits(Offset at, Theirs what) {
            final target = tester.renderObject(of(what));
            return tester.hitTestOnBinding(box.topLeft + at * k).path.any((e) => e.target == target);
          }

          for (final what in Theirs.values) {
            expect(of(what), there.contains(what) ? findsOneWidget : findsNothing, reason: why);
          }
          for (final what in there) {
            // The largest square of it that is not under anything.
            const step = 11.0;
            final r = tester.getRect(of(what)), from = (r.topLeft - box.topLeft) / k, cols = (r.width / k / step).floor(), rows = (r.height / k / step).floor();
            var most = 0, before = List.filled(cols + 1, 0);
            for (var y = 0; y < rows; y++) {
              final now = List.filled(cols + 1, 0);
              for (var x = 0; x < cols; x++) {
                if (hits(from + Offset(x + .5, y + .5) * step, what)) most = math.max(most, now[x + 1] = 1 + math.min(now[x], math.min(before[x], before[x + 1])));
              }
              before = now;
            }
            expect(most * step, greaterThanOrEqualTo(88), reason: '${what.name}: $why');
          }
          // The seal of the next one and its address stay clear.
          if (plan.next case final wax?) {
            for (final at in [
              for (var a = 0.0; a < math.pi * 2; a += .3) wax.center + Offset.fromDirection(a, 78 * wax.width / DrawerPlan.envelope.width),
              for (var x = -.3; x <= .3; x += .1) Offset(wax.center.dx + wax.width * x, wax.top + wax.height * .853),
            ]) {
              expect([for (final what in there) if (hits(at, what)) what], isEmpty, reason: '$why, at $at');
            }
          }
          // And everything lies in the drawer.
          for (final (spot, of) in [if (it.ours!.blank) (plan.blank!, LetterSheet.size), if (it.ours!.sealed != null) (plan.parcel!, DrawerPlan.envelope), if (it.ours!.kept.isNotEmpty) (plan.bundle!, DrawerPlan.envelope)]) {
            final c = math.cos(spot.turn).abs(), s = math.sin(spot.turn).abs(), half = Offset(of.width * c + of.height * s, of.width * s + of.height * c) * (spot.scale / 2);
            expect(spot.at.dx - half.dx, greaterThan(DrawerPlan.wall - 20), reason: why);
            expect(spot.at.dx + half.dx, lessThan(it.size.width - DrawerPlan.wall + 20), reason: why);
            expect(spot.at.dy + half.dy, lessThan(it.size.height + 6), reason: why);
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('of whoever has no page, and of whoever has only just come, the drawer is as it was', (tester) async {
    const size = Size(1000, 1440);
    for (var n = 0; n <= 7; n++) {
      await open(tester, drawer(n, after: 1, pairs: 0));
      expect(inside(tester).ours, isNull);
      for (final what in Theirs.values) {
        expect(of(what), findsNothing);
      }
      final it = DrawerPlan(size, n);
      expect([it.blank, it.pencil, it.parcel, it.bundle], everyElement(isNull));
      if (n > 0) expect(it.letters.last.scale, DrawerPlan(size, n, null).letters.last.scale);
    }
    // Two people with a page, and nobody has opened a letter here.
    await open(tester, drawer(0, after: 1));
    expect(of(Theirs.blank), findsNothing);
  });

  testWidgets('what the front of it says', (tester) async {
    Finder says(String line) => find.bySemanticsLabel('${Rotulo.gaveta}. $line');
    for (final (l, line) in [
      (drawer(7), CartaDeVoces.rodape),
      (drawer(7, kept: read), CartaDeVoces.rodape),
      (drawer(7, own: sealed), Rotulo.gavetaCompleta),
      (drawer(7, pairs: 0), Rotulo.gavetaCompleta),
      (drawer(5), CartaDeVoces.temPapel(4)),
      (drawer(5, kept: read), Rotulo.faltamPartidas(4)),
      (drawer(5, own: sealed), Rotulo.faltamPartidas(4)),
    ]) {
      await open(tester, l);
      expect(says(line), findsOneWidget, reason: line);
    }
    final cues = <UiCue>[];
    UiSounds.onCue = (c, _) => cues.add(c);
    addTearDown(() => UiSounds.onCue = null);
    for (final (n, wait) in const [(3, 9), (7, 1), (7, 0)]) {
      final shelf = await open(tester, drawer(n, after: 1, own: theirs('Oi.', 'Oi, você.', wait: wait))), usual = inside(tester).opened == 7 ? Rotulo.gavetaCompleta : Rotulo.faltamPartidas(1);
      cues.clear();
      await tester.tap(of(Theirs.parcel));
      await settle(tester, 400);
      expect(says(CartaDeVoces.falta(wait)), findsOneWidget);
      expect(cues, contains(UiCue.blocked));
      // It does not open, and nobody hears what is in it.
      expect(find.byType(OwnWriter), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Oi')), findsNothing);
      expect(shelf.widget.ledger.recent.first.own, isNotNull);
      await settle(tester, 3600);
      expect(says(CartaDeVoces.falta(wait)), findsNothing);
      if (n == 7) expect(says(usual), findsOneWidget);
    }
  });

  testWidgets('for whoever comes for the paper it opens on its own, at the page of those two', (tester) async {
    await prepare(tester, sharp: false);
    final l = drawer(6, after: 1, own: sealed);
    await show(tester, Shelf(l));
    final screen = tester.state<ShelfState>(find.byType(Shelf)).screen.currentState!;
    // The other pair of this ledger: theirs is not the page on top.
    screen.turnTo(const ['jú', 'Zé']);
    await settle(tester, 900);
    expect(find.bySemanticsLabel(CartaDeVoces.folha).hitTestable(), findsNothing);
    screen.pull();
    await settle(tester, 900);
    expect(inside(tester).ours!.names, ['Zé', 'Jú']);
    // Whoever has pulled it already does not see it shut in their face.
    screen.pull();
    await settle(tester, 900);
    // Half of the sheet lies under the letters.
    await tester.tapAt(tester.getCenter(of(Theirs.blank)) + const Offset(20, 40));
    await settle(tester, 700);
    expect(find.byType(OwnWriter), findsOneWidget);
  });

  testWidgets('it is the drawer of the page in front', (tester) async {
    // The other pair of this ledger has written nothing yet.
    await prepare(tester, sharp: false);
    await show(tester, Shelf(drawer(4, after: 1, own: sealed)));
    await settle(tester, 1200);
    await tester.dragFrom(const Offset(300, 400), const Offset(-240, 0));
    await settle(tester, 1100);
    await tester.tap(find.byType(DrawerFront));
    await settle(tester, 900);
    expect(inside(tester).ours!.names, ['Zé', 'Jú']);
    expect(of(Theirs.blank), findsOneWidget);
    expect(of(Theirs.parcel), findsNothing);
  });

  testWidgets('the drawer of a pair: previews', (tester) async {
    for (final (size, dpr, tag) in const [(phone, 3.0, ''), (short, 3.375, '_short'), (Size(800, 1280), 1.0, '_wide')]) {
      await prepare(tester, physical: size, dpr: dpr);
      await loadHero(tester);
      await loadLetters(tester);
      Future<void> shot(String name, Ledger l, [int more = 0]) async {
        await show(tester, Hero3(reading: true, child: Shelf(key: ValueKey(name), l)));
        await settle(tester, 1200);
        await tester.tap(find.byType(DrawerFront));
        await settle(tester, 1000 + more);
        await snap(tester, '$name$tag');
        expect(tester.takeException(), isNull);
      }

      for (final n in const [1, 2, 4, 6, 7]) {
        await shot('v10_blank_$n', drawer(n, after: 1), n == 7 ? 4200 : 0);
      }
      for (final n in const [1, 3, 6, 7]) {
        await shot('v10_sealed_$n', drawer(n, after: 1, own: sealed, kept: n == 1 ? const [] : read.take(n).toList()), n == 7 ? 4200 : 0);
      }
      await shot('v10_both_5', drawer(5, after: 1, kept: read, a: 'Wanderleia', b: 'Maximilian'));
      await shot('v10_both_7', drawer(7, after: 1, kept: read, a: 'Wanderleia', b: 'Maximilian'), 4200);
    }
  });
}
